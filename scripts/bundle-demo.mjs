import fs from 'node:fs';
const source=fs.readFileSync(new URL('../demo/index.html',import.meta.url),'utf8');
const engine=fs.readFileSync(new URL('../_build/js/release/build/js/js.js',import.meta.url),'utf8');
const match=engine.match(/export\s*\{\s*([\w$]+)\s+as\s+plan_json\s*\}\s*$/);
if(!match)throw Error('Expected MoonBit plan_json export');
const standalone=engine.slice(0,match.index)+'\nconst plan_json='+match[1]+';\n';
const output=source.replace("import {plan_json} from '/engine.js';",()=>standalone.replace(/<\/script/gi,'<\\/script'));
fs.writeFileSync(new URL('../demo/standalone.html',import.meta.url),output);
