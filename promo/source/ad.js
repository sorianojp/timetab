const Q=new URLSearchParams(location.search), V=Q.get('f')!=='wide', W=V?1080:1920, H=V?1920:1080, TL=Q.get('v')==='explain'?window.TL:null, DUR=TL?TL.D:35;
// the version that explains: real time -> animation time, a smooth curve that never goes back
let RT=0;const warp=(()=>{if(!TL)return t=>t;const X=TL.A.map(p=>p[0]),Y=TL.A.map(p=>p[1]),n=X.length,h=[],d=[],m=[];for(let i=0;i<n-1;i++){h[i]=X[i+1]-X[i];d[i]=(Y[i+1]-Y[i])/h[i]}
 m[0]=d[0];m[n-1]=d[n-2];for(let i=1;i<n-1;i++){const a=2*h[i]+h[i-1],b=h[i]+2*h[i-1];m[i]=(a+b)/(a/d[i-1]+b/d[i])}
 return t=>{let i=0;while(i<n-2&&t>X[i+1])i++;const u=Math.min(1,(t-X[i])/h[i]),v=u*u,w=v*u;return(2*w-3*v+1)*Y[i]+(w-2*v+u)*h[i]*m[i]+(3*v-2*w)*Y[i+1]+(w-v)*h[i]*m[i+1]}})();
const $s=document.getElementById('stage'); $s.style.width=W+'px';$s.style.height=H+'px';
// ---- helpers
const cl=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)), P=(t,a,b)=>cl((t-a)/(b-a)), mix=(a,b,p)=>a+(b-a)*p;
const out=p=>1-Math.pow(1-p,4), inn=p=>p*p*p, io=p=>p<.5?4*p*p*p:1-Math.pow(-2*p+2,3)/2;
const spr=(t,a,f=1.9,d=5.5)=>{const x=t-a;return x<=0?0:1-Math.exp(-d*x)*Math.cos(2*Math.PI*f*x*.55)};
const pulse=(t,a,d)=>{const x=(t-a)/d;return x<0||x>1?0:Math.sin(Math.PI*x)};
const el=(par,cls,html='',st={})=>{const e=document.createElement('div');e.className=cls;e.innerHTML=html;Object.assign(e.style,st);par.appendChild(e);return e};
const px=o=>Object.fromEntries(Object.entries(o).map(([k,v])=>[k,typeof v==='number'&&k!=='opacity'&&k!=='zIndex'?v+'px':v]));
const tr=(e,x,y,s=1,r=0,o=1,ex='')=>{e.style.visibility=o<=.002?'hidden':'visible';e.style.opacity=o;e.style.transform=`translate(${x}px,${y}px) ${ex} rotate(${r}deg) scale(${s})`};
const G={
 laptop:'M6.5 5H17.5A1.5 1.5 0 0 1 19 6.5V15H5V6.5A1.5 1.5 0 0 1 6.5 5ZM2.5 18.5H21.5',
 calc:'M7 3.5H17A2 2 0 0 1 19 5.5V18.5A2 2 0 0 1 17 20.5H7A2 2 0 0 1 5 18.5V5.5A2 2 0 0 1 7 3.5ZM8.5 7.5H15.5M8.8 12h.01M12 12h.01M15.2 12h.01M8.8 16.2h.01M12 16.2h.01M15.2 16.2h.01',
 flask:'M9 3.5H15M10 3.5V9L4.8 17.6A2 2 0 0 0 6.5 20.5H17.5A2 2 0 0 0 19.2 17.6L14 9V3.5M7.2 14.5H16.8',
 pencil:'M4 20L5 15.5L15.8 4.7A2 2 0 0 1 18.6 4.7L19.3 5.4A2 2 0 0 1 19.3 8.2L8.5 19ZM14 6.5L17.5 10',
 ball:'M3.5 12A8.5 8.5 0 1 0 20.5 12A8.5 8.5 0 1 0 3.5 12M3.5 12H20.5M12 3.5V20.5M6 6C9 9 9 15 6 18M18 6C15 9 15 15 18 18',
 book:'M12 6.5C10 5 7 4.5 3.5 4.8V18C7 17.7 10 18.2 12 19.7C14 18.2 17 17.7 20.5 18V4.8C17 4.5 14 5 12 6.5ZM12 6.5V19.7',
 check:'M5 12.5L10 17.5L19 7',person:'M8 8A4 4 0 1 0 16 8A4 4 0 1 0 8 8M4.5 20A7.5 6.5 0 0 1 19.5 20',
 repeat:'M5 11V10A3 3 0 0 1 8 7H19M16 4L19 7L16 10M19 13V14A3 3 0 0 1 16 17H5M8 14L5 17L8 20',
 flag:'M6 21V4M6 5H18L15.5 9L18 13H6',widget:'M4 4H10.5V10.5H4ZM13.5 4H20V10.5H13.5ZM4 13.5H10.5V20H4ZM13.5 13.5H20V20H13.5Z',
 save:'M12 3.5V15M7.5 10.5L12 15L16.5 10.5M4.5 16V20H19.5V16',
 lock:'M7 10.5H17A2 2 0 0 1 19 12.5V18.5A2 2 0 0 1 17 20.5H7A2 2 0 0 1 5 18.5V12.5A2 2 0 0 1 7 10.5ZM8 10.5V7.5A4 4 0 0 1 16 7.5V10.5M12 14.5V16.5',
 moon:'M20 14.5A8.5 8.5 0 1 1 9.5 4A7.5 7.5 0 0 0 20 14.5Z',clock:'M3.5 12A8.5 8.5 0 1 0 20.5 12A8.5 8.5 0 1 0 3.5 12M12 7V12L15.5 14'};
const ico=(n,s,c='#2F6B3C',w=1.8)=>`<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"><path d="${G[n]}"/></svg>`;
// ---- headline: words rise out of a blur, one after another
function hl(par,html,o){const e=el(par,'hl','',px(o));html=html.replace(/\{(\w+):([^}]*)\}/g,(_,c,x)=>x.split(' ').map(w=>`{${c}:${w}}`).join(' '));const parts=html.split(/(\s+|<br>)/).filter(x=>x!=='');const ws=[];
 for(const p of parts){if(p==='<br>'){e.appendChild(document.createElement('br'));continue}if(/^\s+$/.test(p)){e.appendChild(document.createTextNode(' '));continue}
  const m=p.match(/^\{(\w+):(.*)\}(.*)$/);const s=document.createElement('span');s.className='w';s.innerHTML=m?`<span class="${m[1]}">${m[2]}</span>${m[3]}`:p;e.appendChild(s);ws.push(s)}
 return(t,a,b=99,st=.07)=>{const vis=t>=a&&t<b+.35;e.style.visibility=vis?'visible':'hidden';if(!vis)return;const q=inn(P(t,b,b+.3));
  ws.forEach((w,i)=>{const p=out(P(t,a+i*st,a+i*st+.55));w.style.opacity=p*(1-q);w.style.transform=`translateY(${(1-p)*.55-q*.35}em)`;const bl=(1-p)*14+q*10;w.style.filter=bl>.15?`blur(${bl}px)`:'none';})}}
// ---- buddy, the same drawing as lib/widgets/buddy.dart
function buddy(par,size){const e=el(par,'a','',px({width:size,height:size,left:0,top:0}));e.style.transformOrigin='50% 95%';
 const set=(happy=0,blink=0,lx=0,ly=0)=>{const eye=x=>happy?`<path d="M${x-6} 66a6 6 0 0 1 12 0" fill="none" stroke="#3A2016" stroke-width="3" stroke-linecap="round"/>`:
  `<g transform="translate(${x+lx} ${63.5+ly}) scale(1 ${1-.92*blink})"><circle r="6.4" fill="#3A2016"/><circle cx="2.2" cy="-2.5" r="2.1" fill="#fff"/></g>`;
  const k=`${happy}|${blink.toFixed(2)}|${lx.toFixed(1)}|${ly.toFixed(1)}`;if(e._k===k)return;e._k=k;
  e.innerHTML=`<svg width="${size}" height="${size}" viewBox="0 0 100 100" style="overflow:visible">${happy?`<g stroke="#2F6B3C" stroke-opacity=".55" stroke-width="3" stroke-linecap="round"><path d="M50 9V3M10 15L5 10M90 15L95 10"/></g>`:''}
  <clipPath id="bp${size}"><rect x="12" y="18" width="76" height="77" rx="19"/></clipPath><g clip-path="url(#bp${size})"><rect x="12" y="18" width="76" height="77" fill="#FBE9D3"/><rect x="12" y="18" width="76" height="21" fill="#CF7A4F"/><rect x="12" y="39" width="76" height="4" fill="#A9552F"/></g>
  <rect x="28" y="9" width="8" height="20" rx="4" fill="#A9552F"/><rect x="64" y="9" width="8" height="20" rx="4" fill="#A9552F"/>
  <circle cx="26" cy="75" r="5" fill="#F2A58A" fill-opacity=".53"/><circle cx="74" cy="75" r="5" fill="#F2A58A" fill-opacity=".53"/>${eye(37)}${eye(63)}
  <path d="M${happy?42.2:44.6} ${happy?76:75.6}Q50 ${happy?86.5:82} ${happy?57.8:55.4} ${happy?76:75.6}" fill="none" stroke="#3A2016" stroke-width="3" stroke-linecap="round"/></svg>`};
 set();return{e,set}}
// ---- phone with real screens
const imgs=[];
function phone(par){const e=el(par,'phone');const s=el(e,'screen');const L={};let cur;
 const sb=el(s,'sb',`<span>8:25</span><div class="cam"></div><svg width="44" height="16" viewBox="0 0 44 16" fill="currentColor"><path d="M0 14L14 1V14Z"/><rect x="21" y="2" width="20" height="12" rx="3.5" fill="none" stroke="currentColor" stroke-width="1.8"/><rect x="23.5" y="4.5" width="12" height="7" rx="1.5"/><rect x="42" y="5.5" width="2" height="5" rx="1"/></svg>`);const gb=el(s,'gb');
 return{e,s,sb,add(n){const i=new Image();i.src='screens/'+n+'.png';i.style.visibility='hidden';s.insertBefore(i,sb);L[n]=i;imgs.push(i);return i},
  show(n){if(cur===n)return;for(const k in L)L[k].style.visibility=k===n?'visible':'hidden';cur=n},img:n=>L[n],
  bar(time,c='#171C17'){sb.children[0].textContent=time;sb.style.color=c;gb.style.background=c},
  place(cx,cy,k,ry=0,rx=0,rz=0,o=1){tr(e,cx-212,cy-442,1,0,o,`perspective(1700px) scale(${k}) rotateZ(${rz}deg) rotateY(${ry}deg) rotateX(${rx}deg)`)}}}
const slice=(par,img,iw,ih,x,y,w,h,o={})=>{const i=new Image();i.src='screens/'+img+'.png';imgs.push(i);return el(par,'sl','',Object.assign(px({left:x,top:y,width:w,height:h}),{backgroundImage:`url(screens/${img}.png)`,backgroundSize:`${iw}px ${ih}px`,backgroundPosition:`${-x}px ${-y}px`},px(o)))};
function dot(par){const e=el(par,'dot');return(t,x,y,tap)=>{const o=Math.min(P(t,tap-.45,tap-.2),1-P(t,tap+.22,tap+.45));const s=1.25-.4*pulse(t,tap-.12,.34);e.style.left=x+'px';e.style.top=y+'px';e.style.opacity=o;e.style.visibility=o<.01?'hidden':'visible';e.style.transform=`scale(${s})`}}
// ---- layout
const HL=V?{left:70,top:190,width:940,textAlign:'center',fontSize:98}:{left:130,top:380,width:820,textAlign:'left',fontSize:104};
const PX=V?540:1370, PY=V?1190:555, PK=V?1.52:1.12;
const scenes=[];const scene=(a,b,bg,ox,oy,fn)=>{const e=el($s,'scene','',{background:bg});const d=fn(e);scenes.push({a,b,e,d,ox,oy})};
const R=Math.hypot(W,H);

// 1. Paper: the problem, then the buddy
const ROWS=[['CS 201','Data Structures','MW','8:00-9:30 AM','CL 3','#C9D7F6'],['MATH 102','Calculus','MWF','10:00-11:30 AM','Rm 204','#BFEFEA'],['PHYS 101','Physics Lab','W','1:00-4:00 PM','Lab 2','#C4F0D6'],['LIT 105','Literature','TTh','9:00-10:30 AM','Rm 110','#FBE5B4'],['IT 101','Intro to Computing','TTh','1:00-2:30 PM','Rm 301','#FAD3C4'],['PE 1','Physical Education','F','2:00-4:00 PM','Gym','#F8CDD0']];
const paperHTML=`<h3>REGISTRATION FORM</h3><div class="s">First Semester</div><div class="inf"><span>Name: Alex</span><span>Units: 18</span><span>Section: 2A</span></div><div class="row h"><b>CODE</b><b>SUBJECT</b><b>DAY</b><b>TIME</b><b>ROOM</b></div>`+ROWS.map(r=>`<div class="row"><i style="background:${r[5]}"></i>${r.slice(0,5).map(x=>`<b>${x}</b>`).join('')}</div>`).join('')+`<div class="s" style="margin-top:36px;text-align:left">Keep this copy for your records.</div>`;
scene(0,6.6,'linear-gradient(160deg,#FBEBDD,#F6F1E4 55%,#E7EFE0)',0,0,s=>{
 const h1=hl(s,'Your class<br>{c:schedule.}',HL),h2=hl(s,V?'Quick! Where’s your<br>{c:next class?}':'Quick!<br>Where’s your<br>{c:next class?}',{...HL,...(V?{fontSize:88}:{top:330})}),h3=hl(s,'Let me<br>{g:read that.}',HL);
 const pk=V?.98:.86,pw=el(s,'paper',paperHTML);pw.style.left='0';pw.style.top='0';const rows=[...pw.querySelectorAll('.row:not(.h) i')];
 const lens=el(s,'a',`<svg width="300" height="300" viewBox="0 0 100 100" fill="none" stroke="#C2622F" stroke-linecap="round"><circle cx="42" cy="42" r="30" stroke-width="5" fill="#fff" fill-opacity=".22"/><path d="M64 64L88 88" stroke-width="9"/></svg>`,{left:0,top:0});
 const b=buddy(s,V?520:430);
 const cx=V?540:1360,cy=V?1130:560;
 return t=>{h1(t,.25,1.75);h2(t,2,3.9,.06);h3(t,4.35);
  const p=out(P(t,0,.5)),land=pulse(t,.32,.35);const z=io(P(t,1.9,2.6))*(1-io(P(t,3.85,4.4)));const wob=z*Math.sin(t*7)*.5;
  const down=io(P(t,3.9,4.5));
  const fl=TL?1:0; // while the voice explains, the paper keeps floating
  tr(pw,cx-430,cy-505+(1-p)*-H*.9+(V?70:0)*down-down*(V?0:60)+fl*10*Math.sin(RT*1.6),pk*(1.0+.05*land+.09*z+fl*.012*Math.min(RT,3.3))*(1-.12*down),mix(-13,-3.5,p)+wob+down*2.5+fl*1.3*Math.sin(RT*1.2),1);
  const o=Math.min(P(t,2.1,2.35),1-P(t,3.7,3.9));const pts=[[-250,60],[170,-20],[-130,260],[210,170],[-20,-60]];const f=cl((t-2.15)/.36,0,3.999),i=Math.floor(f),q=io(cl((f-i)*1.35));
  const lx=mix(pts[i][0],pts[i+1][0],q),ly=mix(pts[i][1],pts[i+1][1],q);tr(lens,cx+lx*.95-126,cy+ly-126,1,Math.sin(t*9)*5,o);
  const by=spr(t,4,2.1,6);const bl=pulse(t,4.95,.16);b.set(t>5.45?1:0,bl,t<5.45?Math.sin((t-4.4)*5)*1.6:0,t<5.45?-1.5:0);
  tr(b.e,cx-(V?260:215)+(V?0:-330),(V?1450:700)+(1-by)*700,1+.05*pulse(t,5.42,.3),3*Math.sin(t*5.2),t>3.95?1:0);
  rows.forEach((r,i)=>{const q=out(P(t,4.7+i*.15,4.95+i*.15));r.style.opacity=q;r.style.transform=`scaleX(${q})`;r.style.transformOrigin='0 50%'})}});

// 2. One photo, every class
scene(6,11.6,'linear-gradient(165deg,#DDEBD9,#EDF4E9)',V?540:1360,V?1130:560,s=>{
 const h1=hl(s,'Take one<br>{g:photo.}',HL),h2=hl(s,'{g:11} classes.<br>{g:Done.}',HL);
 const ph=phone(s);['reading','found'].forEach(n=>ph.add(n));const S=ph.s;
 const cam=el(S,'a','',{inset:'0',background:'#1b1a17',zIndex:5});
 const mini=el(cam,'paper',paperHTML,{left:'-230px',top:'-115px',boxShadow:'0 20px 60px rgba(0,0,0,.5)'});
 el(cam,'a','',{left:0,right:0,bottom:0,height:'150px',background:'#0c0c0b'});el(cam,'a','',{left:0,right:0,top:0,height:'70px',background:'#0c0c0b'});
 const shut=el(cam,'a','<div style="position:absolute;inset:7px;border-radius:50%;background:#fff"></div>',{left:'162px',top:'748px',width:'76px',height:'76px',borderRadius:'50%',border:'4px solid #fff'});
 const flash=el(S,'a','',{inset:'0',background:'#fff',zIndex:20});
 const list=el(S,'a','',{left:0,top:'104px',width:'400px',height:'666px',overflow:'hidden',background:'#F3F6F1',zIndex:4});
 const inner=el(list,'a','',{left:0,top:'-104px',width:'400px',height:'1500px'});
 const tip=slice(inner,'found_long',400,1500,16,104,368,108);el(inner,'a','',{left:'16px',top:'220px',width:'368px',height:'979px',background:'#fff',borderRadius:'20px'});
 const tiles=[...Array(11)].map((_,i)=>slice(inner,'found_long',400,1500,16,220+89*i,368,89,{borderRadius:20}));
 slice(inner,'found_long',400,1500,16,1206,368,190);
 const d1=dot(S),d2=dot(S);
 return t=>{h1(t,6.35,8.15);h2(t,8.45);
  const p=out(P(t,6,6.7));const z=io(P(t,8.2,8.8));
  ph.place(PX,PY+(1-p)*900,PK*(1-.02*pulse(t,7.2,.3)),mix(V?-10:-16,V?6:-9,io(P(t,6.2,10.8))),4*(1-z),mix(2,-1.2,z));
  const c=t<7.35;cam.style.visibility=c?'visible':'hidden';for(const k of cam.children)k.style.visibility='inherit';
  mini.style.transform=`scale(${.41+.012*Math.sin(t*2)}) rotate(${mix(-5,0,out(P(t,6.3,7)))}deg)`;shut.style.transform=`scale(${1-.16*pulse(t,7.1,.25)})`;
  const f=t<7.24?0:1-P(t,7.3,7.6);flash.style.opacity=f;flash.style.visibility=f>0?'visible':'hidden';
  const fnd=t>=8.2;ph.show(fnd?'found':'reading');ph.bar('7:32',c?'#fff':'#171C17');list.style.visibility=fnd?'visible':'hidden';
  const tp=out(P(t,8.2,8.6));tr(tip,0,(1-tp)*30,1,0,fnd?tp:0);
  tiles.forEach((e,i)=>{const q=out(P(t,8.4+i*.09,8.8+i*.09));tr(e,0,(1-q)*40,1,0,fnd?q:0)});
  inner.style.transform=`translateY(${-430*io(P(t,9,10.1))}px)`;
  d1(t,200,786,7.2);d2(t,200,804,10.75)}});

// 3. Now and next: a whole morning in three seconds
const hm=m=>{const x=470+m*5,h=Math.floor(x/60);return h+':'+String(Math.floor(x%60)).padStart(2,'0')};
scene(11,16.1,'linear-gradient(165deg,#D5E1FA,#EAF0FC)',PX,V?1745:950,s=>{
 const h1=hl(s,'See what’s<br>on {g:now…}',HL),h2=hl(s,'…and what’s<br>{g:next.}',HL);
 const ph=phone(s);const N=i=>'lapse_'+String(i).padStart(2,'0');for(let i=0;i<=24;i++)ph.add(N(i));
 const pop=el(s,'pop','',{left:0,top:0,width:'368px',borderRadius:'20px'});const ps=[];for(let i=0;i<=24;i++){ps.push(slice(pop,N(i),400,860,16,224,368,216,{left:0,top:0}))}
 const chip=el(s,'chip',`${ico('clock',V?52:42)}<span></span>`,{left:0,top:0,padding:V?'20px 34px':'16px 28px',fontSize:V?'50px':'40px',width:V?'330px':'270px',color:'#2F6B3C'});
 return t=>{const u=P(t,11.7,15);const m=t<11.7?0:u*24, i=Math.min(24,Math.floor(m+1e-6));h1(t,11.35,14.05);h2(t,14.35);
  const p=out(P(t,11,11.7));ph.place(PX,PY+(1-p)*800,PK,mix(V?9:-14,V?-6:-6,io(P(t,11.2,15.5))),2,mix(-2,1,p));ph.show(N(i));ph.bar(hm(i));
  const q=spr(t,11.75,1.7,5.5);const now=i>=2&&i<20;pop.style.height=(now?216:194)+'px';ps.forEach((e,k)=>e.style.visibility=k===i&&q>0?'visible':'hidden');
  const k=V?2.3:1.72;const jump=pulse(t,14.42,.4)*.05;
  tr(pop,(V?540:PX-60)-184,(V?1050:470)-108+(1-q)*40,mix(PK,k,cl(q,0,1.2))+jump,mix(0,V?-2:-2.5,q),q>0?cl(q*3):0);
  const c=out(P(t,12,12.4));chip.children[1].textContent=hm(i)+' AM';
  tr(chip,V?375:PX+110,(V?1360:745)+(1-c)*50,1,V?2:3,c)}});

// 4. The whole week
scene(15.5,19.6,'linear-gradient(165deg,#E6DAF8,#F4EEFC)',V?540:PX,V?1050:470,s=>{
 const h1=hl(s,V?'Your whole {g:week,}<br>in color.':'Your whole<br>{g:week,}<br>in color.',{...HL,...(V?{fontSize:94}:{top:330})});
 const ph=phone(s),S=ph.s;ph.add('week');ph.show('week');
 const g=el(S,'a','',{left:'16px',top:'108px',width:'384px',height:'664px',overflow:'hidden',background:'#F3F6F1',borderTopLeftRadius:'20px'});
 const mv=el(g,'a','',{left:'69.5px',top:0,width:'314.5px',height:'664px',overflow:'hidden'});const m2=slice(mv,'week_all',1150,860,85.5,108,750,664,{left:0,top:0});
 slice(g,'week_all',1150,860,16,108,69.5,664,{left:0,top:0});el(g,'a','',{left:0,right:0,bottom:0,height:'50px',background:'linear-gradient(#F3F6F100,#F3F6F1)'});
 el(S,'a','',{left:0,top:'770px',width:'400px',height:'90px',background:'#F3F6F1'});slice(S,'week',400,860,16,769,368,68,{borderRadius:34});
 const d=el(S,'dot');
 const all=el(s,'pop','',{left:0,top:0,width:'819px',height:'657px',borderRadius:'22px'});slice(all,'week_all',1150,860,16,108,819,657,{left:0,top:0});el(all,'a','',{left:0,right:0,bottom:0,height:'60px',background:'linear-gradient(#fff0,#fff)'});
 return t=>{h1(t,15.85);const p=out(P(t,15.5,16.2));const back=io(P(t,17.3,17.9));
  ph.place(PX,PY+(1-p)*800+back*(V?60:0),PK*(1-.06*back),mix(V?-8:-14,V?4:-8,io(P(t,15.7,19))),2,0);ph.bar('8:25');
  const x=io(P(t,16.35,17.15));m2.style.transform=`translateX(${-435*x}px)`;
  const o=Math.min(P(t,16.1,16.3),1-P(t,17.15,17.35));d.style.opacity=o;d.style.visibility=o>0.01?'visible':'hidden';d.style.left=mix(330,90,x)+'px';d.style.top='560px';
  const q=spr(t,17.35,1.6,5.2);tr(all,(V?540:PX-55)-409.5,(V?1130:560)-328,mix(.45,V?1.19:1.17,q),mix(6,V?-3:-3,q),q>0?cl(q*3):0,'')}});

// 5. The alarm
scene(19,24.1,'radial-gradient(circle at 50% 60%,#25583A,#12301F 70%)',V?540:PX-70,V?1130:560,s=>{
 const h1=hl(s,'Never miss<br>{lg:a class.}',{...HL,color:'#F3F8F1'}),h2=hl(s,'Rings until<br>{lg:you stop it.}',{...HL,color:'#F3F8F1'});
 const rs=[0,1,2,3].map(()=>el(s,'ring','',{left:0,top:0,width:'600px',height:'600px'}));
 const ph=phone(s);ph.add('alarm');ph.add('lapse_24');const d=dot(ph.s);ph.e.style.boxShadow='0 0 0 1.5px #4a554c inset,0 40px 90px -10px rgba(0,0,0,.6)';
 return t=>{h1(t,19.35,20.95);h2(t,21.2);const p=out(P(t,19,19.6));const on=t>19.5&&t<22.75,r0=TL?RT-TL.R0:t-19.5;
  const bz=(r0%1)<.62;const sh=on&&bz?1:0;const x=sh*Math.sin((r0+19.5)*88)*7,r=sh*Math.sin((r0+19.5)*74)*1.5;
  ph.place(PX+x,PY+(1-p)*800,PK*(1-.03*pulse(t,22.62,.3)),V?-4:-9,2,r);ph.show(t<23?'alarm':'lapse_24');ph.bar('9:50');
  rs.forEach((e,i)=>{const last=TL?(i<2?Math.floor((Math.floor(r0)-i)/2)*2+i:-1):i;const q=P(r0,last,last+1.3);const o=t<22.8&&t>19.5&&last>=0&&i<3&&q>0?(1-q)*.75:0;tr(e,PX-300,PY-300,mix(.7,V?2.6:2.1,out(q)),0,o)});
  d(t,200,746,22.7)}});

// 6. The group chat
scene(23.5,28.1,'linear-gradient(165deg,#FCE9B8,#FDF5DF)',PX,V?1650:760,s=>{
 const h1=hl(s,'Share it with<br>your {g:classmates.}',{...HL,...(V?{top:150,fontSize:94}:{fontSize:98,width:860})});
 const ph=phone(s);ph.add('share');ph.show('share');const d=dot(ph.s);
 const fs=V?44:34,mk=(txt,me)=>el(s,'bub',txt,{left:0,top:0,padding:V?'26px 38px':'20px 30px',fontSize:fs+'px',borderRadius:me?'40px 40px 10px 40px':'40px 40px 40px 10px',background:me?'#2F6B3C':'#fff',color:me?'#fff':'#171C17',whiteSpace:'nowrap'});
 const b1=mk('What’s our schedule again?');
 const pos=el(s,'pop','',{left:0,top:0,width:'368px',height:V?'780px':'640px',borderRadius:'22px',transformOrigin:'50% 0'});slice(pos,'share_long',400,1760,16,106,368,1097,{left:0,top:0});el(pos,'a','',{left:0,right:0,bottom:0,height:'70px',background:'linear-gradient(#F3F6F100,#F3F6F1)'});
 const b2=mk('Thanks, Alex!'),b3=mk('Same Calculus class!');
 return t=>{h1(t,23.85);ph.bar('9:52');const p=out(P(t,23.5,24.1)),q=io(P(t,24.95,25.5));
  ph.place(PX,PY+(1-p)*800+q*H*1.05,PK,V?6:-9,2,q*-8);d(t,200,804,24.75);
  const pq=spr(t,24.95,1.5,5.5),k=V?1.3:1.0;tr(pos,(V?640:PX+140)-184,mix(V?700:210,V?560:(H-640)/2+20,pq),mix(PK*.96,k,pq),mix(0,2,pq),t>24.9?1:0);
  const s1=spr(t,25.35,2,7),s2=spr(t,26.1,2,7),s3=spr(t,26.7,2,7);const L=V?70:PX-420;
  b1.style.transformOrigin='0 100%';b2.style.transformOrigin='0 100%';b3.style.transformOrigin='0 100%';
  tr(b1,L,V?440:110,s1,-1.5,s1>0?1:0);tr(b2,V?70:PX-420,V?1420:760,s2,1,s2>0?1:0);tr(b3,V?110:PX-380,V?1545:850,s3,-1,s3>0?1:0)}});

// 7. The rest, and dark mode
scene(27.5,31.1,'#EAF3E7',V?540:PX,V?1100:560,s=>{
 const O=V?{...HL,top:150,fontSize:92}:{...HL,top:200,fontSize:96};const h1=hl(s,'No account. <br>{g:No ads.}',O);
 const dk=el(s,'a','',{inset:'0',background:'radial-gradient(circle at 50% 65%,#1C2A20,#0C100D 75%)'});
 const h2=hl(s,'No account. <br>{lg:No ads.}',{...O,color:'#F3F8F1'});
 const ph=phone(s);ph.add('today');const di=ph.add('today_dark');ph.show('today');
 const C=[['lock','Stays on your phone'],['repeat','Week A / Week B'],['flag','Term dates & holidays'],['widget','Home screen widget'],['save','Backup & restore'],['moon','Dark mode']];
 const cs=C.map(([i,x])=>el(s,'chip',ico(i,V?40:34)+`<span>${x}</span>`,{left:0,top:0,padding:V?'20px 30px':'17px 26px',fontSize:V?'36px':'30px'}));
 const pos=V?[[60,430],[600,430],[60,545],[560,545],[90,660],[620,660]]:[[130,470],[560,470],[130,565],[575,565],[130,660],[520,660]];
 return t=>{const w=io(P(t,29.5,30.1));const r=w*R;h1(t,27.8,99);const f=w>0;h2(t,27.8,99);const cx=V?540:PX,cy=V?1290:560;
  dk.style.visibility=f?'visible':'hidden';dk.style.clipPath=`circle(${r}px at ${cx}px ${cy}px)`;
  const h2e=s.querySelectorAll('.hl');h2e[1].style.clipPath=`circle(${r}px at ${cx-O.left}px ${cy-O.top}px)`;if(!f)h2e[1].style.visibility='hidden';
  const p=out(P(t,27.5,28.2));ph.place(cx,(V?1400:PY)+(1-p)*800,V?1.3:PK,mix(V?-9:-14,V?7:-8,io(P(t,27.7,31))),2,0);
  di.style.visibility=f?'visible':'hidden';di.style.clipPath=`circle(${w*980}px at 200px 430px)`;ph.bar('8:25',w>.5?'#fff':'#171C17');ph.e.style.boxShadow=w>.5?'0 0 0 1.5px #4a554c inset,0 40px 90px -10px rgba(0,0,0,.7)':'';
  cs.forEach((e,i)=>{const q=spr(t,28.05+i*.2,2,7);tr(e,pos[i][0],pos[i][1]+(1-q)*40+Math.sin(t*2+i)*4,mix(.6,1,q),(i%2?1:-1)*1.2,q>0?cl(q*2):0);const n=w>.55;e.style.background=n?'#20262180':'#fff';if(n)e.style.background='#222B24';e.style.color=n?'#EAF3E7':'#171C17';e.querySelector('path').setAttribute('stroke',n?'#9BD3A2':'#2F6B3C')})}});

// 8. End card
scene(30.5,99,'radial-gradient(circle at 50% 40%,#EFF6EC,#D3E6CE)',V?540:PX,V?1290:560,s=>{
 const I=[['laptop','#DAE3F6','#26396B'],['calc','#D9F5F2','#17544F'],['flask','#D8F5E3','#1F6B3F'],['pencil','#FAEDD6','#6B4E10'],['ball','#FBDADA','#7A2626'],['book','#E8DCF8','#4B2C7A']];
 const at=V?[[130,330],[830,270],[80,820],[880,790],[120,1590],[800,1610]]:[[180,170],[1610,150],[90,560],[1700,540],[330,860],[1470,850]];
 const is=I.map(([n,b,c],i)=>el(s,'ic',ico(n,78,c,1.7),{left:0,top:0,width:'150px',height:'150px',background:b}));
 const B=V?460:360,b=buddy(s,B);
 const nm=hl(s,'TimeTab',{left:0,top:V?1010:560,width:W,textAlign:'center',fontSize:V?190:150}),tg=hl(s,'Always know your {g:next class.}',{left:0,top:V?1240:738,width:W,textAlign:'center',fontSize:V?60:54,fontWeight:600});
 const cta=el(s,'a','On Google Play',{left:0,top:0,width:V?'470px':'400px',height:V?'118px':'100px',borderRadius:'60px',background:'#2F6B3C',color:'#fff',fontWeight:'600',fontSize:V?'50px':'42px',display:'flex',alignItems:'center',justifyContent:'center',boxShadow:'0 20px 40px -12px rgba(47,107,60,.55)'});
 return t=>{const q=spr(t,30.85,1.9,5);b.set(t>31.4?1:0,pulse(t,31.28,.14));const hop=Math.abs(Math.sin((t-31.5)*Math.PI))*(t>31.5&&t<33.5?26:0);
  tr(b.e,W/2-B/2,(V?500:170)+(1-q)*300-hop,mix(.3,1,q),4*Math.sin((t-31)*Math.PI)*(1-P(t,33,33.6)),q>0?cl(q*2):0);
  nm(t,31.25);tg(t,31.7,99,.08);const c=spr(t,32.3,1.8,6);tr(cta,W/2-(V?235:200),V?1390:850,mix(.5,1,c)+.03*pulse(t,33.5,.4),0,c>0?cl(c*2):0);
  is.forEach((e,i)=>{const k=spr(t,31+i*.09,1.7,5.5);const [x,y]=at[i];tr(e,mix(W/2-75,x,k),mix(V?730:340,y,k)+Math.sin(t*1.6+i*1.3)*12,mix(.2,V?1.05:.85,k),Math.sin(t*1.3+i)*8,k>0?cl(k*2):0)})}});

window.draw=T=>{RT=T;const t=warp(T);for(const c of scenes){const on=t>=c.a&&t<c.b;c.e.style.display=on?'block':'none';if(!on)continue;
 const r=io(P(t,c.a,c.a+.6));c.e.style.clipPath=c.a>0&&r<1?`circle(${r*R}px at ${c.ox}px ${c.oy}px)`:'none';c.d(t)}};
window.ready=(async()=>{await Promise.all(['400','500','600','700'].map(w=>document.fonts.load(w+' 40px GS','Aé')));await document.fonts.ready;
 await Promise.all(imgs.map(i=>i.decode().catch(()=>{throw new Error('image '+i.src)})));for(const c of scenes)c.e.style.display='block';draw(0);return DUR})();
if(Q.get('t'))ready.then(()=>draw(+Q.get('t')));
