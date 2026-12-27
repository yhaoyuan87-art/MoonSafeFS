import http from 'node:http';
import fs from 'node:fs';
import {fileURLToPath} from 'node:url';
const files = {
  '/': [new URL('./index.html',import.meta.url),'text/html; charset=utf-8'],
  '/engine.js': [new URL('../_build/js/release/build/js/js.js',import.meta.url),'text/javascript; charset=utf-8']
};
http.createServer((req,res)=>{
  const file=files[req.url]; if(!file){res.writeHead(404).end('not found');return}
  try{const body=fs.readFileSync(fileURLToPath(file[0]));res.writeHead(200,{'content-type':file[1],'cache-control':'no-cache'}).end(body)}
  catch{res.writeHead(503).end('Build the MoonBit engine first: npm run build')}
}).listen(8791,'127.0.0.1',()=>console.log('Preview: http://127.0.0.1:8791'));
