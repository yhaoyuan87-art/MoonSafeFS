import {test} from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import {join} from 'node:path';
import {tmpdir} from 'node:os';
import {spawnSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
const cli=fileURLToPath(new URL('../bin/moonsafefs.mjs',import.meta.url));
const call=(...args)=>spawnSync(process.execPath,[cli,...args],{encoding:'utf8'});
test('CLI refuses implicit writes, supports explicit dry-run, apply, status and undo',()=>{
 const root=fs.mkdtempSync(join(tmpdir(),'moonsafefs-cli-'));
 try{
  fs.writeFileSync(join(root,'a.txt'),'AAA');fs.writeFileSync(join(root,'b.txt'),'BBB');
  const mapping=fileURLToPath(new URL('../examples/swap.json',import.meta.url));
  assert.equal(call('plan',root,mapping).status,0);
  assert.equal(call('apply',root,mapping).status,1);
  assert.equal(fs.readFileSync(join(root,'a.txt'),'utf8'),'AAA');
  assert.equal(call('apply',root,mapping,'--yes').status,0);
  const status=JSON.parse(call('status',root).stdout);
  assert.equal(status.completed,4);assert.equal(status.status,'committed');
  assert.equal(call('undo',root,'--yes').status,0);
  assert.equal(fs.readFileSync(join(root,'a.txt'),'utf8'),'AAA');
 }finally{fs.rmSync(root,{recursive:true,force:true})}
});
test('CLI rule preview applies explicit selection, preserves extensions and error exits',()=>{
 const root=fs.mkdtempSync(join(tmpdir(),'moonsafefs-cli-rules-'));
 try{
  fs.writeFileSync(join(root,'Lecture 1.pdf'),'A');fs.writeFileSync(join(root,'Lecture 2.pdf'),'B');
  const spec=fileURLToPath(new URL('../examples/review-prefix.json',import.meta.url));
  const result=call('rules',root,spec);
  assert.equal(result.status,0);assert.equal(JSON.parse(result.stdout).renames[0].to,'review_Lecture_1.pdf');
  assert.equal(call('apply-rules',root,spec,'--yes').status,0);
  assert.equal(fs.readFileSync(join(root,'review_Lecture_2.pdf'),'utf8'),'B');
  assert.equal(call('rules',root,spec).status,2);
  assert.equal(call('undo',root,'--yes').status,0);
 }finally{fs.rmSync(root,{recursive:true,force:true})}
});
