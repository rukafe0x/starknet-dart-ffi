import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { ec, hash, transaction } from 'starknet';

const [endpoint, scratch, cli, ...cliArgs] = process.argv.slice(2);
const url = new URL(endpoint);
assert.equal(url.protocol, 'http:');
assert.equal(url.hostname, '127.0.0.1', 'The fixture uses a dedicated local Devnet');
assert.ok(cli);

async function rpc(method, params) {
  const response = await fetch(url, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ jsonrpc: '2.0', id: 1, method, params }),
    signal: AbortSignal.timeout(5000),
  });
  const envelope = await response.json();
  assert.equal(envelope.id, 1);
  if (envelope.error) throw new Error(`${method} returned RPC ${envelope.error.code}`);
  return envelope.result;
}

const version = '0x3';
const hex = (value) => `0x${BigInt(value).toString(16)}`;
const bounds = (max_amount) => ({ max_amount, max_price_per_unit: 10n ** 12n });
const normalBounds = {
  l1_gas: bounds(10_000n),
  l1_data_gas: bounds(10_000n),
  l2_gas: bounds(50_000_000n),
};
const wireBounds = (values) => Object.fromEntries(
  Object.entries(values).map(([key, item]) => [key, Object.fromEntries(
    Object.entries(item).map(([field, value]) => [field, hex(value)]),
  )]),
);
assert.equal(await rpc('starknet_specVersion', []), '0.10.2');
const chainId = await rpc('starknet_chainId', []);
const [account, recipient] = await rpc('devnet_getPredeployedAccounts', []);
assert.ok(account?.private_key && recipient?.address, 'Expected isolated development accounts');

function common(nonce, resourceBounds = normalBounds) {
  return {
    hashFields: {
      version, chainId, nonce, resourceBounds, tip: 0n, paymasterData: [],
      accountDeploymentData: [], nonceDataAvailabilityMode: 0, feeDataAvailabilityMode: 0,
    },
    wire: {
      version, nonce, resource_bounds: wireBounds(resourceBounds), tip: '0x0',
      paymaster_data: [], nonce_data_availability_mode: 'L1', fee_data_availability_mode: 'L1',
    },
  };
}

const signature = (txHash) => {
  const { r, s } = ec.starkCurve.sign(txHash, account.private_key);
  return [hex(r), hex(s)];
};
const nonce = () => rpc('starknet_getNonce', { block_id: 'latest', contract_address: account.address });

function invoke(n, resourceBounds) {
  // Devnet 0.12's built-in STRK contract and default Cairo 1 account.
  const calldata = transaction.getExecuteCalldata([{
    contractAddress: '0x4718f5a0fc34cc1af16a1cdee98ffb20c31f5cd61d6ab07201858f4287c938d',
    entrypoint: 'transfer',
    calldata: [recipient.address, '0x1', '0x0'],
  }], '1').map(hex);
  const { wire, hashFields } = common(n, resourceBounds);
  const txHash = hash.calculateInvokeTransactionHash({
    ...hashFields, senderAddress: account.address, compiledCalldata: calldata,
  });
  return [txHash, {
    ...wire, type: 'INVOKE', sender_address: account.address, calldata,
    signature: signature(txHash), account_deployment_data: [],
  }];
}

const casmHash = '0x586026f886dd7ee74f6b32b12c9678f0bc090260c881a41d192103a17c110e8';
const artifact = JSON.parse(readFileSync(join(scratch, 'class.sierra'), 'utf8'));
const classHash = hash.computeSierraContractClassHash(artifact);
function declare(n, compiledClassHash = casmHash) {
  const { wire, hashFields } = common(n, {
    l1_gas: bounds(1_000_000n),
    l1_data_gas: bounds(1_000_000n),
    l2_gas: bounds(500_000_000n),
  });
  const txHash = hash.calculateDeclareTransactionHash({
    ...hashFields, senderAddress: account.address, classHash, compiledClassHash,
  });
  return [txHash, {
    ...wire, type: 'DECLARE', sender_address: account.address,
    account_deployment_data: [], signature: signature(txHash), compiled_class_hash: compiledClassHash,
    contract_class: {
      contract_class_version: artifact.contract_class_version,
      sierra_program: artifact.sierra_program,
      entry_points_by_type: artifact.entry_points_by_type,
      abi: JSON.stringify(artifact.abi),
    },
  }];
}

function deploy(deployedClassHash, salt) {
  const constructorCalldata = [account.public_key];
  const address = hash.calculateContractAddressFromHash(salt, deployedClassHash, constructorCalldata, '0x0');
  const { wire, hashFields } = common('0x0');
  const txHash = hash.calculateDeployAccountTransactionHash({
    ...hashFields, contractAddress: address, classHash: deployedClassHash,
    compiledConstructorCalldata: constructorCalldata, salt,
  });
  return [txHash, {
    ...wire, type: 'DEPLOY_ACCOUNT', class_hash: deployedClassHash,
    contract_address_salt: salt, constructor_calldata: constructorCalldata, signature: signature(txHash),
  }, address];
}

let count = 0;
function submit(tx) {
  const file = join(scratch, `prepared-${++count}.json`);
  writeFileSync(file, JSON.stringify(tx), { mode: 0o600 });
  return invokeCli('--submit', file);
}

function invokeCli(operation, input) {
  const result = spawnSync(cli, [...cliArgs, operation, input, endpoint], {
    encoding: 'utf8', timeout: 90_000,
  });
  assert.ifError(result.error);
  return result;
}

async function confirmed(label, txHash, tx) {
  const response = submit(tx);
  assert.equal(response.status, 0, `${label}: ${response.stderr}`);
  assert.ok(response.stdout.includes(`Submitted ${hex(txHash)}\n`), `${label}: returned hash mismatch`);
  await rpc('devnet_createBlock', {});
  const inspected = invokeCli('--inspect', hex(txHash));
  assert.equal(inspected.status, 0, `${label} inspection: ${inspected.stderr}`);
  assert.match(inspected.stdout, /^Status TransactionStatusAcceptedOnL2$/m);
  assert.match(inspected.stdout, /^Receipt [A-Za-z][A-Za-z0-9]+$/m);
  const params = { transaction_hash: txHash };
  const [status, receipt, recorded] = await Promise.all([
    rpc('starknet_getTransactionStatus', params),
    rpc('starknet_getTransactionReceipt', params),
    rpc('starknet_getTransactionByHash', params),
  ]);
  assert.equal(status.finality_status, 'ACCEPTED_ON_L2');
  assert.equal(receipt.execution_status, 'SUCCEEDED');
  assert.equal(hex(receipt.transaction_hash), hex(txHash));
  assert.equal(recorded.type, tx.type);
  console.log(`${label}: matching hash and typed status and receipt after mining`);
}

function rejected(label, tx, codes) {
  const result = submit(tx);
  assert.equal(result.status, 1, `${label}: ${result.stdout} ${result.stderr}`);
  assert.match(result.stderr, /Submission rejected/);
  const code = Number(/, (-?\d+)\)/.exec(result.stderr)?.[1]);
  assert.ok(codes.includes(code), `${label}: unexpected code ${code}`);
  console.log(`${label}: RPC ${code}`);
}

const [invokeHash, invokeTx] = invoke(await nonce());
const badSig = { ...invokeTx, signature: ['0x0', '0x0'] };
rejected('invalid signature', badSig, [55]);
const [, lowFee] = invoke(await nonce(), {
  l1_gas: bounds(0n), l1_data_gas: bounds(0n), l2_gas: bounds(1n),
});
rejected('insufficient resource bounds', lowFee, [53, 65]);
const query = '0x100000000000000000000000000000003';
assert.equal(submit({ ...invokeTx, version: query }).status, 64, 'Fixture CLI rejects a query version');
await confirmed('invoke', invokeHash, invokeTx);
rejected('duplicate invoke', invokeTx, [52, 59]);
const [, wrongNonce] = invoke('0x0');
// Different calldata gives the stale-nonce attempt its own hash.
const changedCalldata = [...wrongNonce.calldata];
changedCalldata[changedCalldata.length - 2] = '0x2';
const staleHash = hash.calculateInvokeTransactionHash({
  ...common('0x0').hashFields, senderAddress: account.address, compiledCalldata: changedCalldata,
});
rejected('invalid nonce', {
  ...wrongNonce, calldata: changedCalldata, signature: signature(staleHash),
}, [52]);

const [, wrongClass] = declare(await nonce(), '0x1');
rejected('compiled class hash mismatch', wrongClass, [60]);
const [declareHash, declareTx] = declare(await nonce());
await confirmed('declare', declareHash, declareTx);
const declared = await rpc('starknet_getClass', { block_id: 'latest', class_hash: classHash });
assert.equal(declared.sierra_program.length, artifact.sierra_program.length);
rejected('already declared class', declare(await nonce())[1], [51]);

const accountClass = await rpc('starknet_getClassHashAt', { block_id: 'latest', contract_address: account.address });
rejected('deploy with insufficient balance', deploy(accountClass, '0x124')[1], [54]);
const [deployHash, deployTx, address] = deploy(accountClass, '0x123');
await rpc('devnet_mint', { address, amount: 100000000000000000000, unit: 'FRI' });
await rpc('devnet_createBlock', {});
await confirmed('deploy account', deployHash, deployTx);
assert.equal(hex(await rpc('starknet_getClassHashAt', { block_id: 'latest', contract_address: address })), hex(accountClass));
