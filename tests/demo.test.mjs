import {test} from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';
import {plan_json,rules_json,audit_json} from '../_build/js/release/build/js/js.js';
test('browser UI script uses real MoonBit outputs for rules, conflict, identity and step controls',()=>{
 const elements=new Map();
 const element=()=>({value:'',textContent:'',children:[],disabled:false,append(...x){this.children.push(...x)},replaceChildren(){this.children=[];this.textContent=''}});
 const get=id=>{if(!elements.has(id))elements.set(id,element());return elements.get(id)};
 const html=fs.readFileSync(new URL('../demo/index.html',import.meta.url),'utf8');
 const script=html.match(/<script type="module">([\s\S]*?)<\/script>/)[1].replace(/import\s+\{[^}]+\}\s+from\s+'\/engine.js';/,'');
 vm.runInNewContext(script,{document:{getElementById:get,createElement:element},plan_json,rules_json,audit_json,JSON,Map});
 assert.equal(get('count').textContent,4);get('next').onclick();assert.match(get('progress').textContent,/^1 \/ 4/);
 get('conflict').onclick();assert.match(get('status').textContent,/无效/);assert.equal(get('next').disabled,true);
 get('rules').onclick();assert.equal(get('count').textContent,6);assert.match(get('status').textContent,/安全计划/);
 for(let i=0;i<6;i++)get('next').onclick();
 assert.ok(get('state').children.some(e=>e.textContent.includes('review_Lecture_1.PDF')&&e.textContent.includes('原文件 Lecture 1.PDF')));
 get('reset').onclick();assert.match(get('progress').textContent,/^0 \/ 6/);
});
