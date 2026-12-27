import fs from 'node:fs';
const source=fs.readFileSync(new URL('../demo/index.html',import.meta.url),'utf8');
const engine=fs.readFileSync(new URL('../_build/js/release/build/js/js.js',import.meta.url),'utf8');
const match=engine.match(/export\s*\{\s*([^}]+)\}\s*$/);
if(!match)throw Error('Expected MoonBit JS exports');
const bindings=Object.fromEntries(match[1].split(',').map(x=>{
  const m=x.trim().match(/^([\w$]+)\s+as\s+([\w$]+)$/);
  if(!m)throw Error('Unrecognized export declaration');
  return [m[2],m[1]];
}));
const required=['plan_json','rules_json','audit_json'];
for(const name of required)if(!bindings[name])throw Error('Missing '+name);
const standalone=engine.slice(0,match.index)+'\n'+required.map(name=>'const '+name+'='+bindings[name]+';').join('\n')+'\n';
const output=source.replace(/import\s+\{[^}]+\}\s+from\s+'\/engine.js';/,()=>standalone.replace(/<\/script/gi,'<\\/script'));
fs.writeFileSync(new URL('../demo/standalone.html',import.meta.url),output);
