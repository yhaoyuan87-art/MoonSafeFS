// Local filesystem adapter. The MoonBit core decides the schedule; this host
// verifies file identity and applies each planned step without overwriting.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { plan_json, rules_json, audit_json } from '../_build/js/release/build/js/js.js';

const JOURNAL = '.moonsafefs-journal.json';
const LOCK = '.moonsafefs-lock';
const TMP = '.moonsafefs-journal.tmp';
const hash = (data) => crypto.createHash('sha256').update(data).digest('hex');
const exists = (p) => { try { fs.lstatSync(p); return true } catch(e) { if(e.code === 'ENOENT') return false; throw e } };
const safeRoot = (p) => { const root = fs.realpathSync(p); if(!fs.statSync(root).isDirectory()) throw Error('Root must be a directory'); return root; };
const basename = (n) => {
  if(typeof n !== 'string' || !n || n === '.' || n === '..' || /[\/\\\x00]/.test(n) || path.isAbsolute(n))
    throw Error('Unsafe relative name');
  return n;
};
const resolve = (root,n) => path.join(root,basename(n));
function fileIdentity(p, allowTwo = false) {
  const before = fs.lstatSync(p, { bigint:true });
  if(!before.isFile() || before.isSymbolicLink() || !(before.nlink === 1n || allowTwo && before.nlink === 2n))
    throw Error('Not a standalone regular file: ' + path.basename(p));
  const fd = fs.openSync(p,fs.constants.O_RDONLY | (fs.constants.O_NOFOLLOW || 0));
  try {
    const stat = fs.fstatSync(fd,{bigint:true});
    if(stat.ino !== before.ino || stat.dev !== before.dev) throw Error('File changed during open');
    const h=crypto.createHash('sha256'), buf=Buffer.alloc(1024*1024);
    for(let n; (n=fs.readSync(fd,buf,0,buf.length,null))>0;) h.update(buf.subarray(0,n));
    const after = fs.fstatSync(fd,{bigint:true});
    if(stat.size!==after.size || stat.mtimeNs!==after.mtimeNs || stat.ino!==after.ino) throw Error('File modified during scan');
    return {dev:String(stat.dev),ino:String(stat.ino),size:String(stat.size),sha256:h.digest('hex')};
  } finally { fs.closeSync(fd) }
}
function matches(p,id,allowTwo=false) {
  if(!exists(p)) return false;
  try { const actual=fileIdentity(p,allowTwo); return JSON.stringify(actual)===JSON.stringify(id); }
  catch { return false; }
}
const fingerprint = (root, requests) => Object.fromEntries(requests.filter(r=>r.from!==r.to).map(r=>[r.from,fileIdentity(resolve(root,r.from))]));
export function preview(root, renames) {
  root=safeRoot(root);
  if(!Array.isArray(renames)) throw Error('Expected array of {from,to} objects');
  const inventory=fs.readdirSync(root).filter(n=>n!==LOCK && n!==JOURNAL && n!==TMP);
  const request={inventory,renames};
  const plan=JSON.parse(plan_json(JSON.stringify(request)));
  return { request, plan };
}
export function previewRules(root, spec) {
  root=safeRoot(root);
  if(!spec || !Array.isArray(spec.selected) || !Array.isArray(spec.rules)) throw Error('Expected selected filenames and rules');
  const inventory=fs.readdirSync(root).filter(n=>n!==LOCK && n!==JOURNAL && n!==TMP);
  return JSON.parse(rules_json(JSON.stringify({inventory,selected:spec.selected,rules:spec.rules})));
}
export function applyRules(root, spec) {
  const result=previewRules(root,spec);
  if(!result.plan.valid)throw Error(JSON.stringify(result.plan.diagnostics));
  return apply(root,result.renames);
}
function syncDir(root) { try{ const fd=fs.openSync(root,'r'); try{fs.fsyncSync(fd)}finally{fs.closeSync(fd)} }catch(e){ if(!['EINVAL','ENOTSUP','EPERM','EISDIR','EBADF','EACCES'].includes(e.code))throw e } }
function persist(root,journal) {
  const dest=resolve(root,JOURNAL), tmp=resolve(root,TMP);
  if(exists(tmp)) throw Error('A journal temp file exists; inspect recovery state before continuing.');
  const fd=fs.openSync(tmp,'wx',0o600);
  try {fs.writeFileSync(fd,JSON.stringify(journal,null,2)+'\n'); fs.fsyncSync(fd)}finally{fs.closeSync(fd)}
  fs.renameSync(tmp,dest);
  syncDir(root);
}
function withLock(root,fn){
  const p=resolve(root,LOCK), fd=fs.openSync(p,'wx',0o600);
  try {fs.writeFileSync(fd,JSON.stringify({pid:process.pid,created:new Date().toISOString()}));fs.fsyncSync(fd);return fn()}
  finally {fs.closeSync(fd);fs.unlinkSync(p);syncDir(root)}
}
// Move within one directory via exclusive hard link. Unlike rename(), link()
// fails if the destination already exists. The intermediate two-name state is
// recoverable. Never unlink until the new name is verified as the same file.
function move(root,from,to,id,faultPoint=null) {
  const a=resolve(root,from),b=resolve(root,to);
  if(!matches(a,id) || exists(b)) throw Error('Precondition failed: '+from+' -> '+to);
  fs.linkSync(a,b);
  if(faultPoint==='after_link')throw Error('Injected interruption after exclusive link');
  if(!matches(a,id,true)||!matches(b,id,true)) throw Error('Identity changed after link; inspect before recovery');
  fs.unlinkSync(a);
  syncDir(root);
  if(faultPoint==='after_unlink')throw Error('Injected interruption after unlink');
  if(!matches(b,id)) throw Error('Destination identity not verified');
}
function bindSteps(request,plan,ids) {
  const identities=new Map(Object.entries(ids));
  return plan.steps.map(step=>{
    const id=identities.get(step.from);
    if(!id) throw Error('Unexpected plan source');
    identities.delete(step.from);identities.set(step.to,id);
    return {...step,id};
  });
}
export function apply(root,renames,{faultAfterLink=false,faultAt=null}={}) {
  root=safeRoot(root);
  return withLock(root,()=>{
    if(exists(resolve(root,JOURNAL))||exists(resolve(root,TMP)))throw Error('Existing journal; undo or archive it before another batch');
    const {request,plan}=preview(root,renames);
    if(!plan.valid)throw Error(JSON.stringify(plan.diagnostics));
    const ids=fingerprint(root,renames);
    const steps=bindSteps(request,plan,ids);
    const journal={v:1,root,request,plan,ids,steps,completed:0,pending:null,status:'running'};
    persist(root,journal);
    for(let i=0;i<steps.length;i++){
      const step=steps[i];
      journal.pending={direction:'forward',index:i};
      persist(root,journal);
      // Fault injection is accessible only through the host test API, not the CLI.
      const point=faultAt?.index===i?faultAt.point:(faultAfterLink&&i===0?'after_link':null);
      move(root,step.from,step.to,step.id,point);
      journal.completed=i+1;journal.pending=null;persist(root,journal);
    }
    journal.status='committed';persist(root,journal);return journal;
  });
}
function loadJournal(root){
  const p=resolve(root,JOURNAL);
  if(!fs.lstatSync(p).isFile())throw Error('Journal is not a regular file');
  const j=JSON.parse(fs.readFileSync(p,'utf8'));
  if(j.v!==1||j.root!==root||!Number.isInteger(j.completed)||!j.ids)throw Error('Invalid journal');
  const p2=JSON.parse(plan_json(JSON.stringify(j.request)));
  if(!p2.valid||JSON.stringify(p2)!==JSON.stringify(j.plan))throw Error('Journal plan does not match original request');
  const steps=bindSteps(j.request,p2,j.ids);
  if(JSON.stringify(steps)!==JSON.stringify(j.steps)||j.completed<0||j.completed>steps.length)throw Error('Journal steps do not match valid plan');
  return j;
}
// Preflight the entire verified prefix before reversing any completed step.
// An unrelated modified moving file must block rollback before other files move.
function preflightUndo(root,j) {
  const audit=JSON.parse(audit_json(JSON.stringify({request:j.request,candidate:j.plan,completed:j.completed})));
  if(!audit.ok)throw Error('Journal prefix audit failed: '+audit.diagnostic);
  for(const item of audit.identities){
    if(!Object.hasOwn(j.ids,item.original))continue;
    if(!matches(resolve(root,item.name),j.ids[item.original]))throw Error('Rollback preflight identity mismatch: '+item.name);
  }
}
export function status(root) {
  root=safeRoot(root);
  if(!exists(resolve(root,JOURNAL)))return {status:'no_journal',locked:exists(resolve(root,LOCK))};
  const j=loadJournal(root);
  const audit=JSON.parse(audit_json(JSON.stringify({request:j.request,candidate:j.plan,completed:j.completed})));
  return {status:j.status,completed:j.completed,total:j.steps.length,pending:j.pending,locked:exists(resolve(root,LOCK)),audit};
}
// Resolve a single write-ahead intent. In the two-name state, rollback the
// incomplete move by removing only the verified extra hard link.
function reconcile(root,j){
  if(!j.pending)return;
  const {direction,index}=j.pending, s=j.steps[index];
  if(!s || !['forward','reverse'].includes(direction))throw Error('Invalid pending operation');
  const forward=direction==='forward';
  if(index!==(forward?j.completed:j.completed-1))throw Error('Pending index inconsistent');
  const a=resolve(root,forward?s.from:s.to),b=resolve(root,forward?s.to:s.from);
  const A=exists(a),B=exists(b);
  if(A&&B&&matches(a,s.id,true)&&matches(b,s.id,true)){
    fs.unlinkSync(b);syncDir(root);
  }else if(!A&&B&&matches(b,s.id)){
    j.completed+=forward?1:-1;
  }else if(!(A&&!B&&matches(a,s.id))){
    throw Error('Ambiguous interrupted state; no changes made. Inspect journal and files.');
  }
  j.pending=null;persist(root,j);
}
export function undo(root,{faultAt=null}={}){
  root=safeRoot(root);
  return withLock(root,()=>{
    if(exists(resolve(root,TMP)))throw Error('Interrupted journal write; inspect temp journal before continuing');
    const j=loadJournal(root);
    reconcile(root,j);
    preflightUndo(root,j);
    while(j.completed>0){
      const i=j.completed-1,s=j.steps[i];
      j.pending={direction:'reverse',index:i};persist(root,j);
      move(root,s.to,s.from,s.id,faultAt?.index===i?faultAt.point:null);
      j.completed=i;j.pending=null;persist(root,j);
    }
    j.status='rolled_back';persist(root,j);return j;
  });
}
