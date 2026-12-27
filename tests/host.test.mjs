import {test} from 'node:test';
import assert from 'node:assert/strict';
import {mkdtempSync,writeFileSync,readFileSync,existsSync,symlinkSync,rmSync,readdirSync} from 'node:fs';
import {join} from 'node:path';
import {tmpdir} from 'node:os';
import {apply,preview,undo,previewRules,applyRules} from '../bin/host.mjs';
const withDir=(fn)=>{const p=mkdtempSync(join(tmpdir(),'moonsafefs-test-'));try{return fn(p)}finally{rmSync(p,{recursive:true,force:true})}};
const swap=[{from:'a.txt',to:'b.txt'},{from:'b.txt',to:'a.txt'}];
const prep=p=>{writeFileSync(join(p,'a.txt'),'AAA');writeFileSync(join(p,'b.txt'),'BBB')};
test('preview changes no files',()=>withDir(p=>{prep(p);assert.equal(preview(p,swap).plan.valid,true);assert.deepEqual(readdirSync(p).sort(),['a.txt','b.txt'])}));
test('swap preserves identity and undo restores bytes',()=>withDir(p=>{prep(p);assert.equal(apply(p,swap).status,'committed');assert.equal(readFileSync(join(p,'a.txt'),'utf8'),'BBB');assert.equal(readFileSync(join(p,'b.txt'),'utf8'),'AAA');assert.equal(undo(p).status,'rolled_back');assert.equal(readFileSync(join(p,'a.txt'),'utf8'),'AAA');assert.equal(readFileSync(join(p,'b.txt'),'utf8'),'BBB')}));
test('occupied names rejected without overwriting',()=>withDir(p=>{prep(p);assert.throws(()=>apply(p,[{from:'a.txt',to:'b.txt'}]));assert.equal(readFileSync(join(p,'b.txt'),'utf8'),'BBB')}));
test('traversal rejected',()=>withDir(p=>{prep(p);assert.equal(preview(p,[{from:'a.txt',to:'../x'}]).plan.valid,false)}));
test('changed destination stops undo',()=>withDir(p=>{prep(p);apply(p,swap);writeFileSync(join(p,'a.txt'),'modified');assert.throws(()=>undo(p));assert.equal(readFileSync(join(p,'a.txt'),'utf8'),'modified')}));
test('recover interruption between link and unlink',()=>withDir(p=>{prep(p);assert.throws(()=>apply(p,swap,{faultAfterLink:true}),/Injected/);assert.equal(existsSync(join(p,'.moonsafefs-stage-0')),true);assert.equal(undo(p).status,'rolled_back');assert.equal(readFileSync(join(p,'a.txt'),'utf8'),'AAA');assert.equal(readFileSync(join(p,'b.txt'),'utf8'),'BBB');assert.equal(existsSync(join(p,'.moonsafefs-stage-0')),false)}));
test('reject symbolic link source', {skip:process.platform==='win32'},()=>withDir(p=>{prep(p);symlinkSync(join(p,'a.txt'),join(p,'link.txt'));assert.throws(()=>apply(p,[{from:'link.txt',to:'new.txt'}]));assert.equal(readFileSync(join(p,'a.txt'),'utf8'),'AAA')}));
test('case-only rename uses staging',()=>withDir(p=>{writeFileSync(join(p,'Name.txt'),'data');apply(p,[{from:'Name.txt',to:'name.txt'}]);assert.equal(readFileSync(join(p,'name.txt'),'utf8'),'data');undo(p);assert.equal(readFileSync(join(p,'Name.txt'),'utf8'),'data')}));

test('rules integration previews without mutation, applies and undoes',()=>withDir(p=>{prep(p);const spec={selected:['a.txt','b.txt'],rules:[{mode:'prefix',value:'2026_',replacement:''}]};const result=previewRules(p,spec);assert.equal(result.plan.valid,true);assert.equal(existsSync(join(p,'2026_a.txt')),false);applyRules(p,spec);assert.equal(readFileSync(join(p,'2026_a.txt'),'utf8'),'AAA');undo(p);assert.equal(readFileSync(join(p,'a.txt'),'utf8'),'AAA')}));
