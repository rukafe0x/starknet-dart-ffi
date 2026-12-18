import 'devnet/devnet_config.dart';
import 'devnet/fixture_signer.dart';

Future<void> main() async {
  final fixture = await FixtureSigner.prepare();
  print(
    await runTool(
      'node',
      [
        '--input-type=module',
        '-e',
        r"""
 import {hash} from 'starknet';
 const felt='0x'+'01'.repeat(32);
 for(const [name,fn] of [['poseidon',hash.computePoseidonHash],['pedersen',hash.computePedersenHash]]){
   for(const size of [1,16,256,4096]){
     const samples=[];
     for(let i=-3;i<20;i++){
       const start=process.hrtime.bigint();
       for(let j=0;j<size;j++)fn(felt,felt);
       if(i>=0)samples.push(Number(process.hrtime.bigint()-start)/1000);
     }
     samples.sort((a,b)=>a-b);
     console.log('Starknet.js', name+'/'+size, 'median='+samples[9]+'us','p95='+samples[18]+'us');
   }
 }
 """,
      ],
      cwd: fixture.directory,
      timeout: const Duration(minutes: 10),
    ),
  );
}
