import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { hash } from 'starknet';
import { bounds, fixtureSigner, hex } from './signer.mjs';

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

assert.equal(await rpc('starknet_specVersion', []), '0.10.2');
const chainId = await rpc('starknet_chainId', []);
const [account, recipient] = await rpc('devnet_getPredeployedAccounts', []);
assert.ok(account?.private_key && recipient?.address, 'Expected isolated development accounts');

const signer = fixtureSigner(chainId, account);
const { common, signature, deploy } = signer;
const nonce = () => rpc('starknet_getNonce', { block_id: 'latest', contract_address: account.address });

// Devnet 0.12's built-in STRK contract and default Cairo 1 account.
const transfer = [{
  contractAddress: '0x4718f5a0fc34cc1af16a1cdee98ffb20c31f5cd61d6ab07201858f4287c938d',
  entrypoint: 'transfer',
  calldata: [recipient.address, '0x1', '0x0'],
}];
const invoke = (n, resourceBounds) => signer.invoke(transfer, n, resourceBounds);
const artifact = JSON.parse(readFileSync(join(scratch, 'class.sierra'), 'utf8'));
const classHash = hash.computeSierraContractClassHash(artifact);
const declare = (n, compiledClassHash) => signer.declare(artifact, n, compiledClassHash);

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
