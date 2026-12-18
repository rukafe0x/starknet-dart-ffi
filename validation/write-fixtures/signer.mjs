import { readFileSync } from 'node:fs';
import { ec, hash, transaction } from 'starknet';

export const hex = (value) => `0x${BigInt(value).toString(16)}`;
export const bounds = (max_amount) => ({ max_amount, max_price_per_unit: 10n ** 12n });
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

// Compiled class hash for the pinned Devnet cairo_1_test.sierra fixture.
export const fixtureCompiledClassHash = JSON.parse(
  readFileSync(new URL('./manifest.json', import.meta.url), 'utf8'),
).compiledClassHash;

export function fixtureSigner(chainId, account, query = false) {
  function common(nonce, resourceBounds = normalBounds) {
    const version = query ? '0x100000000000000000000000000000003' : '0x3';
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

  function signature(txHash) {
    const { r, s } = ec.starkCurve.sign(txHash, account.private_key);
    return [hex(r), hex(s)];
  }

  function invoke(calls, nonce, resourceBounds) {
    const calldata = transaction.getExecuteCalldata(calls, '1').map(hex);
    const { wire, hashFields } = common(nonce, resourceBounds);
    const txHash = hash.calculateInvokeTransactionHash({
      ...hashFields, senderAddress: account.address, compiledCalldata: calldata,
    });
    return [txHash, {
      ...wire, type: 'INVOKE', sender_address: account.address, calldata,
      signature: signature(txHash), account_deployment_data: [],
    }];
  }

  function declare(artifact, nonce, compiledClassHash = fixtureCompiledClassHash) {
    const classHash = hash.computeSierraContractClassHash(artifact);
    const { wire, hashFields } = common(nonce, {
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
      contract_address_salt: salt, constructor_calldata: constructorCalldata,
      signature: signature(txHash),
    }, address];
  }

  return { common, signature, invoke, declare, deploy };
}
