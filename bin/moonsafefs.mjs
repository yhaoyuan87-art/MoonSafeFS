#!/usr/bin/env node
import fs from 'node:fs';
import {preview,apply,undo,previewRules,applyRules,status} from './host.mjs';
const [cmd,root,request,...args]=process.argv.slice(2);
const usage='Usage:\n  node bin/moonsafefs.mjs plan ROOT RENAMES.json\n  node bin/moonsafefs.mjs apply ROOT RENAMES.json --yes\n  node bin/moonsafefs.mjs undo ROOT --yes\n  node bin/moonsafefs.mjs rules ROOT RULES.json\n  node bin/moonsafefs.mjs apply-rules ROOT RULES.json --yes\n  node bin/moonsafefs.mjs status ROOT';
try{
  if(cmd==='plan'&&root&&request){
    const result=preview(root,JSON.parse(fs.readFileSync(request,'utf8')));
    console.log(JSON.stringify(result,null,2));if(!result.plan.valid)process.exitCode=2;
  }else if(cmd==='rules'&&root&&request){
    const result=previewRules(root,JSON.parse(fs.readFileSync(request,'utf8')));
    console.log(JSON.stringify(result,null,2));if(!result.plan.valid)process.exitCode=2;
  }else if(cmd==='apply-rules'&&root&&request&&args.includes('--yes')){
    console.log(JSON.stringify(applyRules(root,JSON.parse(fs.readFileSync(request,'utf8'))),null,2));
  }else if(cmd==='apply'&&root&&request&&args.includes('--yes')){
    console.log(JSON.stringify(apply(root,JSON.parse(fs.readFileSync(request,'utf8'))),null,2));
  }else if(cmd==='status'&&root){
    console.log(JSON.stringify(status(root),null,2));
  }else if(cmd==='undo'&&root&&request==='--yes'){
    console.log(JSON.stringify(undo(root),null,2));
  }else{console.log(usage);process.exitCode=1}
}catch(err){console.error('MoonSafeFS: '+err.message);process.exitCode=1}
