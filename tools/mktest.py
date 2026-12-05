import sys,base64,io
SP=sys.argv[1]; P='C:/Users/PC/Desktop/Projets/TalkieD10/'
h=io.open(P+'editeur/index.html',encoding='utf-8').read()
b64=lambda f:base64.b64encode(open(f,'rb').read()).decode()
files={'BASE':P+'base.rdt','ANA':P+'anatout.rdt','NUM':P+'numtout.rdt','GEN':P+'general.rdt','TG2':SP+'/b-tg2.rdt','CON':SP+'/b-contact2.rdt',
       'AES':SP+'/b-aes.rdt','ARC':SP+'/b-arc4.rdt','EXT':SP+'/b-ext.rdt','ENC2':SP+'/b-enc2.rdt','ENC3':SP+'/b-enc3.rdt','BASIC':SP+'/b-basic.rdt','NUMT':P+'numtout.rdt','POW':SP+'/b-pow.rdt','Z1':SP+'/b-z1.rdt','Z2':SP+'/b-z2.rdt','CH33':SP+'/b-ch33.rdt','ZONE3':SP+'/b-zone3.rdt','DEL2':SP+'/b-del2.rdt','DELZ':SP+'/b-delz.rdt','SCAN':SP+'/b-scan.rdt','RIDNEW':SP+'/b-new-rid.rdt','RGLNEW':SP+'/b-new-rgl.rdt'}
NL='String.fromCharCode(10)'
t='<script>\nconst F={'+','.join('%s:"%s"'%(k,b64(v)) for k,v in files.items())+'''};
const rd=s=>Uint8Array.from(atob(s),c=>c.charCodeAt(0)).buffer;
const same=(a,b)=>a.length===b.length&&a.every((v,i)=>v===b[i]);
const diffs=(a,b,lo=0,hi=1e9)=>{const o=[];for(let i=lo;i<Math.min(hi,Math.max(a.length,b.length));i++)if(a[i]!==b[i])o.push(i.toString(16)+':'+a[i]+'/'+b[i]);return o.length+' '+o.slice(0,12).join(' ')};
const U=k=>new Uint8Array(rd(F[k]));
let out=[];
try{
 let bad=[];
 for(const k in F){const d=parse(rd(F[k])),snap=d.u8.slice();d.chans.forEach(c=>writeChan(d,c));d.rids.forEach(r=>writeRid(d,r));d.zones.forEach(z=>writeZone(d,z));d.scans.forEach(x=>writeScan(d,x));d.glists.forEach(g=>writeGlist(d,g));
   d.aesKeys.forEach(x=>writeAesKey(d,x));d.arc4Keys.forEach(x=>writeArc4Key(d,x));d.basicKeys.forEach(x=>writeBasicKey(d,x));const d2=rebuildTgs(d);if(!(same(snap,d.u8)&&same(snap,d2.u8)&&d.encOk))bad.push(k+(d.encOk?'':'(encOk=false)'));}
 out.push('neutral rewrite on '+Object.keys(F).length+' files: '+(bad.length?'FAILED for '+bad:'all identical'));
 let d=parse(rd(F.BASE));d.tgs.push({id:9999,name:'ABCDEFGHIJKLMNOP',type:0,alert:1,flagsLow:0,tail:[0,0,0,0,0,0]});d=rebuildTgs(d);out.push('add talk group vs official: '+diffs(U('TG2'),d.u8));
 d=parse(rd(F.TG2));let c=d.chans[16];c.contact=1;c.name='Channel1';writeChan(d,c);out.push('set TX contact vs official: '+diffs(U('CON'),d.u8));
 d=parse(rd(F.BASE));let k=d.aesKeys[0];k.id=1;k.key='00112233445566778899AABBCCDDEEFF0F1E2D3C4B5A69788796A5B4C3D2E1F0';writeAesKey(d,k);out.push('set AES-256 key vs official: '+diffs(U('AES'),d.u8));
 d=parse(rd(F.AES));k=d.arc4Keys[0];k.key='0123456789';writeArc4Key(d,k);out.push('set ARC4 key vs official: '+diffs(U('ARC'),d.u8));
 d=parse(rd(F.ARC));d.u8[ENC_MODE]=1;out.push('set Extended mode vs official: '+diffs(U('EXT'),d.u8));
 d=parse(rd(F.ENC2));c=d.chans[16];c.encType=0;c.aes=3;c.name='Channel1';writeChan(d,c);out.push('channel 17 uses AES row 3 vs official (channel 17 bytes + header flag): '+diffs(U('ENC3'),d.u8,0,c.s+228));
d=parse(rd(F.BASE));d.basicKeys[1].key=0xA1B2;writeBasicKey(d,d.basicKeys[1]);out.push('set basic key 2 vs official: '+diffs(U('BASIC'),d.u8));
 out.push('numtout channel 17 basic key read as: '+parse(rd(F.NUMT)).chans[16].basicKey);

 d=parse(rd(F.BASE));c=d.chans[0];c.power=1;c.bw=1;c.name='Channel';writeChan(d,c);out.push('power + bandwidth vs official: '+diffs(U('POW'),d.u8));
 d=parse(rd(F.POW));zoneRemove(d,d.zones[0],2);out.push('remove channel from zone vs official (16 = official side effect on scan list 2): '+diffs(U('Z1'),d.u8));
 d=parse(rd(F.Z1));let z=d.zones[0];z.members.push(16);z.members.splice(1,0,z.members.shift());writeZone(d,z);out.push('add to zone + reorder vs official (1 = same side effect): '+diffs(U('Z2'),d.u8));
 d=parse(rd(F.BASE));let r=addChan(d,true);let o=U('CH33'),at=CH0+32*228;out.push('add channel: size '+r.d.u8.length+'/'+o.length+', number '+(r.k+1)+', outside new record: '+diffs(o,r.d.u8,0,at)+' | '+diffs(o.slice(at+228),r.d.u8.slice(at+228)));
 d=parse(rd(F.CH33));r=addZone(d);z=r.d.zones.find(x=>x.idx===r.idx);z.name='Zone 1';z.members=[1];writeZone(r.d,z);out.push('add zone vs official (16 = side effect): '+diffs(U('ZONE3'),r.d.u8));
 d=delChan(parse(rd(F.BASE)),1);out.push('delete channel 2 vs official: '+diffs(U('DEL2'),d.u8));
 d=delZone(parse(rd(F.DEL2)),1);out.push('delete zone 1 vs official: '+diffs(U('DELZ'),d.u8));

 d=parse(rd(F.BASE));let sc=d.scans[0];sc.name='MyScan';sc.members.push(16);sc.revert=2;sc.lookA=5;sc.lookB=50;sc.drop=1;sc.dwell=50;writeScan(d,sc);d.u8[sc.s+0x16]=3;d.u8[sc.s+0x17]=2;d.u8[sc.s+0x19]=4;
 out.push('edit scan list vs official (scan list bytes, priority set by hand): '+diffs(U('SCAN'),d.u8,sc.s,sc.s+228));
 out.push('settings read from base: '+SETTINGS.map(g=>g[1].map(i=>i[2][parse(rd(F.BASE)).u8[i[1]]]).join(',')).join(' | '));

 d=parse(rd(F.BASE));c=d.chans[17];c.rid=1;c.txAllow=1;c.rxOnly=1;writeChan(d,c);let u=d.u8,o0=parse(rd(F.BASE)).u8;out.push('radio ID / transmit-when / RX-only written at: '+[...u].map((v,i)=>v!==o0[i]&&i>=c.s&&i<c.s+0x5a?'+'+(i-c.s).toString(16)+'='+v:'').filter(Boolean).join(' ')+' (expected +1e=1 +36=1 +3a=1)');

 d=addGlist(parse(rd(F.BASE)));let gl=d.glists[1];out.push('add RX group list vs official: '+diffs(U('RGLNEW'),d.u8)+' (members beyond the first are written ff by the editor only when edited)');
 d=addRid(parse(rd(F.BASE)));let rr=d.rids[2];rr.id=4321;rr.name='Third';writeRid(d,rr);out.push('add radio ID: size '+d.u8.length+', count '+d.rids.length+', '+rr.id+' '+rr.name);
 r=addScan(parse(rd(F.BASE)));out.push('add scan list: size '+r.d.u8.length+' (official 43786 for one more list), lists '+r.d.scans.map(x=>x.idx+':'+x.name+':'+x.members.length).join(' '));
 d=parse(rd(F.BASE));sc=d.scans[0];sc.prio=3;sc.p1=2;sc.p2=4;writeScan(d,sc);out.push('scan priority bytes: '+[d.u8[sc.s+0x16],d.u8[sc.s+0x17],d.u8[sc.s+0x19]].join(',')+' (official 3,2,4)');
 out.push('pages: '+PAGES.map(g=>g[0]+'('+g[1].length+')').join(', '));
}catch(e){out.push('ERROR '+e.message+' '+e.stack)}
window.__open(rd(location.hash==='#enc'?F.NUMT:F.ENC3),location.hash==='#enc'?'numtout.rdt':'b-enc3.rdt');window.__view(location.hash.slice(1)||'chan');
if(location.hash==='#cmp'){window.__cmp(rd(F.BASE),'base.rdt');out.push('CSV: '+window.__csv().split(String.fromCharCode(13,10)).slice(0,2).join(' || '));}
if(location.hash==='#adv'){window.__view('set');[...document.querySelectorAll('nav button')].find(b=>b.textContent.includes('Advanced')).click();[...document.querySelectorAll('nav button')].find(b=>b.textContent.startsWith('Emergency')).click();}
if(location.hash==='#zone'){window.__view('chan');[...document.querySelectorAll('nav button')].find(b=>b.textContent.startsWith('ZONE1')).click();}
if(location.hash==='#dig'){window.__view('chan');[...document.querySelectorAll('nav button')].find(b=>b.textContent.startsWith('Digital')).click();}
const p=document.createElement('pre');p.style.cssText='color:#4ade80;white-space:pre-wrap;padding:8px 24px;margin:0;font-size:12px';p.textContent=out.join('''+NL+''');document.querySelector('main').prepend(p);
</script></body>'''
h=h.replace('<body>','<body><script>window.onerror=(m,s,l,c)=>{const e=document.createElement("pre");e.style.cssText="color:#f87171;padding:8px 24px;white-space:pre-wrap";e.textContent="JS ERROR: "+m+" line "+l+":"+c;document.body.append(e)}</script>',1)
io.open(SP+'/ui-test.html','w',encoding='utf-8').write(h[:h.rindex('</body>')]+t)
