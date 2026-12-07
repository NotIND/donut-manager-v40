'use strict';
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const {networkCodes}=require('./diagnostics');
const transientCodes=new Set(['EAI_AGAIN','ECONNRESET','ECONNREFUSED','ETIMEDOUT','EPIPE','ENETUNREACH','EHOSTUNREACH','UND_ERR_CONNECT_TIMEOUT','UND_ERR_HEADERS_TIMEOUT','UND_ERR_BODY_TIMEOUT','UND_ERR_SOCKET']);
// Never classify a server kick, explicit access denial, certificate failure or sign-in rejection as transient.
function transient(error){
 const message=String(error?.message||'');
 if(/\b(?:401|403)\b|unauthori[sz]ed|forbidden|denied|banned|illegal activity|not allowed|whitelist|certificate|invalid credentials|expired.token/i.test(message))return false;
 const codes=networkCodes(error);
 if(codes.some(x=>/CERT|SIGNATURE|SSL|SELF_SIGNED/.test(x)))return false;
 return codes.some(x=>transientCodes.has(x))||/^(?:connect timed out|keepalive timeout\b)/i.test(message);
}
function checksum(error){return /^Checksum mismatch\b/i.test(String(error?.message||''));}
// A retired client can still receive a late native callback. Keep EventEmitter's
// ordinary behavior for active clients, but do not throw for a retired client's
// error after the library removes its listeners during close().
function protectRetiredClient(client,isRetired){
 const emit=client.emit;
 if(typeof emit!=='function')return;
 client.emit=function(event,...args){
  if(event==='error'&&isRetired()&&this.listenerCount('error')===0)return false;
  return emit.call(this,event,...args);
 };
}
function fingerprint(account,target){return crypto.createHash('sha256').update(JSON.stringify([account.id,account.edition,account.vpnSlot,account.email,target.host,target.port,target.version])).digest('hex');}
// Only the worker writes its private retry journal. No auth or command contents.
class RecoveryLedger {
 constructor(dir){this.file=path.join(dir,'recoverable-sessions.json');}
 read(){try{const obj=JSON.parse(fs.readFileSync(this.file,'utf8'));return obj&&typeof obj==='object'&&!Array.isArray(obj)?obj:{};}catch(e){if(e.code==='ENOENT')return {};throw Error('Cannot read retry journal; manual intervention required.');}}
 write(obj){const tmp=this.file+'.'+crypto.randomUUID()+'.tmp';try{fs.writeFileSync(tmp,JSON.stringify(obj)+'\n',{mode:0o600,flag:'wx'});fs.renameSync(tmp,this.file);}finally{try{fs.unlinkSync(tmp);}catch{}}}
 set(account,target,attempt){const obj=this.read();obj[account.id]={fingerprint:fingerprint(account,target),attempt};this.write(obj);}
 clear(id){const obj=this.read();if(Object.hasOwn(obj,id)){delete obj[id];this.write(obj);}}
 pending(){return this.read();}
 matches(record,account,target){return record?.fingerprint===fingerprint(account,target)&&Number.isSafeInteger(record.attempt)&&record.attempt>=0;}
}
module.exports={transient,checksum,protectRetiredClient,RecoveryLedger};
