// node render.mjs still <tall|wide> t1,t2,...  |  node render.mjs video <tall|wide> <fps> <workers>
import {spawn} from 'node:child_process';import http from 'node:http';import fs from 'node:fs';import path from 'node:path';
const dir=path.resolve(import.meta.dirname),[mode,fmt,a,b]=process.argv.slice(2);const [W,H]=fmt==='wide'?[1920,1080]:[1080,1920];
const mt={'.html':'text/html','.js':'text/javascript','.png':'image/png','.ttf':'font/ttf'};
const srv=http.createServer((q,r)=>{const u=decodeURIComponent(q.url.split('?')[0]);const f=/^\/fonts\/[\w-]+\.ttf$/.test(u)?path.join(dir,'../../assets',u):path.join(dir,u);if(!fs.existsSync(f)){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':mt[path.extname(f)]||'','cache-control':'max-age=999'});fs.createReadStream(f).pipe(r)}).listen(0,'127.0.0.1');
await new Promise(r=>srv.on('listening',r));const port=srv.address().port;
const chrome='C:/Program Files/Google/Chrome/Application/chrome.exe';
async function open(id){const ud=path.join(dir,'prof'+id);const p=spawn(chrome,['--headless=new','--remote-debugging-port=0','--user-data-dir='+ud,'--hide-scrollbars','--no-first-run','--disable-gpu','--force-device-scale-factor=1',`--window-size=${W},${H}`,'about:blank'],{stdio:['ignore','ignore','pipe']});
 const url=await new Promise((ok,no)=>{let s='';p.stderr.on('data',d=>{s+=d;const m=s.match(/ws:\/\/[^\s]+/);if(m)ok(m[0])});p.on('exit',()=>no(new Error('chrome '+s)))});
 const list=await(await fetch(`http://127.0.0.1:${new URL(url).port}/json`)).json();const ws=new WebSocket(list.find(x=>x.type==='page').webSocketDebuggerUrl);await new Promise(r=>ws.onopen=r);
 let n=0;const w=new Map();ws.onmessage=e=>{const m=JSON.parse(e.data);if(m.id){const f=w.get(m.id);w.delete(m.id);m.error?f[1](new Error(JSON.stringify(m.error))):f[0](m.result)}};
 const send=(method,params={})=>new Promise((ok,no)=>{w.set(++n,[ok,no]);ws.send(JSON.stringify({id:n,method,params}))});
 const ev=async x=>{const r=await send('Runtime.evaluate',{expression:x,awaitPromise:true,returnByValue:true});if(r.exceptionDetails)throw new Error(JSON.stringify(r.exceptionDetails));return r.result.value};
 await send('Emulation.setDeviceMetricsOverride',{width:W,height:H,deviceScaleFactor:1,mobile:false});await send('Page.enable');await send('Page.navigate',{url:`http://127.0.0.1:${port}/index.html?f=${fmt}&v=${process.argv.includes('explain')?'explain':''}`});
 for(;;){if(await ev('typeof window.ready==="object"&&document.readyState==="complete"'))break;await new Promise(r=>setTimeout(r,50))}const dur=await ev('window.ready');
 return{dur,async shot(t,q=96){await ev(`draw(${t})`);return Buffer.from((await send('Page.captureScreenshot',{format:'jpeg',quality:q,optimizeForSpeed:true})).data,'base64')},async close(){await send('Browser.close').catch(()=>{});await new Promise(r=>p.on('exit',r));fs.rmSync(ud,{recursive:true,force:true,maxRetries:5,retryDelay:200})}}}
if(mode==='still'){const c=await open('s'+fmt);fs.mkdirSync(dir+'/st',{recursive:true});for(const t of a.split(','))fs.writeFileSync(`${dir}/st/${fmt}_${t}.jpg`,await c.shot(+t,88));await c.close()}
else{const fps=+a,N=+b;const cs=await Promise.all([...Array(N).keys()].map(i=>open(fmt+i)));const F=Math.round(cs[0].dur*fps),[F0,F1]=process.env.FRAMES?process.env.FRAMES.split(',').map(Number):[0,F],nm=fmt+(process.env.FRAMES?'p':'');fs.mkdirSync(dir+'/seg',{recursive:true});const t0=Date.now();
 await Promise.all(cs.map(async(c,i)=>{const s=Math.round(F0+(F1-F0)*i/N),e=Math.round(F0+(F1-F0)*(i+1)/N);const ff=spawn('ffmpeg',['-v','error','-y','-f','image2pipe','-c:v','mjpeg','-r',''+fps,'-i','-','-c:v','libx264','-preset','veryfast','-crf','10','-threads','2','-pix_fmt','yuv420p','-vf','scale=out_color_matrix=bt709:out_range=tv','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709',`${dir}/seg/${nm}_${i}.mp4`],{stdio:['pipe','inherit','inherit']});
  for(let f=s;f<e;f++){const j=await c.shot(f/fps);if(!ff.stdin.write(j))await new Promise(r=>ff.stdin.once('drain',r))}ff.stdin.end();await new Promise(r=>ff.on('close',r));await c.close()}));
 fs.writeFileSync(`${dir}/seg/${nm}.txt`,cs.map((_,i)=>`file '${nm}_${i}.mp4'`).join('\n'));console.log(F1-F0,'frames',(Date.now()-t0)/1000,'s')}
srv.close();
