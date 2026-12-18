// Private development keys arrive on stdin only. No network or filesystem I/O.
import { hash } from 'starknet';
import { fixtureSigner, hex } from './signer.mjs';

let input = '';
process.stdin.setEncoding('utf8');
for await (const chunk of process.stdin) input += chunk;

function sign({ chainId, sender, counter, nonce, artifact, declarer, declareNonce, accountClass }) {
  const signer = fixtureSigner(chainId, sender);
  const [invokeHash, invoke] = signer.invoke([
    { contractAddress: counter, entrypoint: 'increment', calldata: [] },
  ], nonce);
  const query = fixtureSigner(chainId, sender, true);
  const [queryInvoke] = query.invoke([
    { contractAddress: counter, entrypoint: 'increment', calldata: [] },
  ], nonce);
  const result = {
    storageKey: hash.getSelectorFromName('_count'),
    invoke: { queryHash: hex(queryInvoke), hash: hex(invokeHash), valid: invoke, invalid: { ...invoke, signature: ['0x0', '0x0'] } },
  };
  if (!artifact) return result;
  const other = fixtureSigner(chainId, declarer);
  const [declareHash, declare] = other.declare(artifact, declareNonce);
  const [, invalidDeclare] = other.declare(artifact, declareNonce, '0x1');
  const classHash = hex(hash.computeSierraContractClassHash(artifact));
  const [queryDeclare] = fixtureSigner(chainId, declarer, true).declare(artifact, declareNonce);
  const [queryDeploy] = query.deploy(accountClass, '0x123');
  const [deployHash, deploy, address] = signer.deploy(accountClass, '0x123');
  const [, invalidDeploy] = signer.deploy(accountClass, '0x124');
  return {
    ...result,
    declare: { queryHash: hex(queryDeclare), hash: hex(declareHash), valid: declare, invalid: invalidDeclare, classHash },
    deploy: { queryHash: hex(queryDeploy), hash: hex(deployHash), valid: deploy, invalid: invalidDeploy, address: hex(address), accountClass },
  };
}

process.stdout.write(JSON.stringify(sign(JSON.parse(input))));
