import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { Account, hash, RpcProvider } from 'starknet';

const [mode, endpoint, input, output] = process.argv.slice(2);
const hex = (value) => `0x${BigInt(value).toString(16)}`;
const readJson = (path) => JSON.parse(readFileSync(path, 'utf8'));
const saveJson = (path, value) => {
  writeFileSync(path, `${JSON.stringify(value, null, 2)}\n`, {
    flag: 'wx', mode: 0o600,
  });
};

function requireCondition(condition, message) {
  if (!condition) throw new Error(message);
}

async function main() {
  requireCondition(mode === 'seed', 'Unknown fixture command');
  requireCondition(/^http:\/\/127\.0\.0\.1:\d+\/rpc$/.test(endpoint), 'Expected a loopback RPC URL');
  const provider = new RpcProvider({ nodeUrl: endpoint, rpcVersion: '0.10.2' });
  const rpcVersion = await provider.getSpecVersion();
  requireCondition(rpcVersion === '0.10.2', 'Expected Devnet RPC 0.10.2');
  const response = await fetch(endpoint, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'devnet_getPredeployedAccounts', params: [] }),
    signal: AbortSignal.timeout(5000),
  });
  requireCondition(response.ok, 'Devnet accounts request failed');
  const { result: accounts } = await response.json();
  requireCondition(accounts?.length === 2 && accounts[0].private_key, 'Expected two fixture accounts');
  const owner = hex(accounts[0].address);
  const account = new Account({ provider, address: owner, signer: accounts[0].private_key, cairoVersion: '1' });

  const manifest = readJson(join(input, 'manifest.json'));
  const helloName = '0x49276d2068657265';
  const supply = 10n ** 27n;
  const definitions = {
    counter: { salt: '0x1', args: [], names: ['get_current_count', 'increment'] },
    hello: { salt: '0x2', args: [helloName], names: ['get_name', 'sum'] },
    myToken: { salt: '0x3', args: [hex(supply), '0x0', owner], names: ['total_supply', 'balance_of'] },
    l2Receiver: { salt: '0x4', args: [], names: ['get_count'] },
  };
  const contracts = {};
  for (const [name, { salt, args, names }] of Object.entries(definitions)) {
    const { artifact, sierraSha256, casmSha256 } = manifest.contracts[name];
    const sierra = checkedArtifact(input, `${artifact}.contract_class.json`, sierraSha256);
    const casm = checkedArtifact(input, `${artifact}.compiled_contract_class.json`, casmSha256);
    const classHash = hex(hash.computeSierraContractClassHash(sierra));
    const compiledClassHash = hex(hash.computeCompiledClassHashBlake(casm));
    const declared = await account.declare(
      { contract: sierra, classHash, compiledClassHash }, { tip: 0n },
    );
    requireCondition(hex(declared.class_hash) === classHash, `${name} class hash mismatch`);
    await verifyReceipt(provider, declared.transaction_hash, `${name} declaration`);
    const transaction = await provider.getTransaction(declared.transaction_hash);
    requireCondition(hex(transaction.compiled_class_hash) === compiledClassHash, `${name} compiled class hash mismatch`);
    const deployed = await account.deployContract(
      { classHash, salt, unique: false, constructorCalldata: args }, { tip: 0n },
    );
    await verifyReceipt(provider, deployed.transaction_hash, `${name} deployment`);
    const address = hex(deployed.contract_address);
    const expected = hash.calculateContractAddressFromHash(salt, classHash, args, '0x0');
    requireCondition(address === hex(expected), `${name} deployed at an unexpected address`);
    const selectors = Object.fromEntries(names.map((entrypoint) => [
      entrypoint, hex(hash.getSelectorFromName(entrypoint)),
    ]));
    contracts[name] = { address, classHash, compiledClassHash, selectors };
    console.log(`${name}: ${address}`);
  }
  saveJson(output, { rpcVersion, sourceCommit: manifest.sourceCommit, owner, contracts });
}

function checkedArtifact(directory, name, expectedSha256) {
  const bytes = readFileSync(join(directory, name));
  const actualSha256 = createHash('sha256').update(bytes).digest('hex');
  requireCondition(actualSha256 === expectedSha256, `${name} failed its SHA-256 check`);
  return JSON.parse(bytes);
}

async function verifyReceipt(provider, transactionHash, label) {
  const receipt = await provider.getTransactionReceipt(transactionHash);
  requireCondition(receipt.execution_status === 'SUCCEEDED' && receipt.finality_status === 'ACCEPTED_ON_L2',
    `${label} was not accepted and successful`);
}

main().catch((error) => {
  // Report RPC codes without printing signed requests or raw peer errors.
  const code = error.baseError?.code ?? error.code;
  const message = Number.isInteger(code) ? `RPC ${code}` : 'deployment failed';
  console.error(`Contract fixture ${mode}: ${message}`);
  process.exitCode = 1;
});
