/**
 * Take store screenshots of the web build in every size and language.
 * Usage: serve build/web on :8080, then: node screenshots.js [all|01_map|...] [en,ar,fr]
 * Output: tools/store/out/<size>/<lang>/<shot>.png. Needs Playwright + Chromium.
 */
async function labels(p) {
  return p.evaluate(() => [...document.querySelectorAll('flt-semantics')].map(e => {
    const r = e.getBoundingClientRect();
    const t = (e.getAttribute('aria-label')||'') + ' ' + (e.innerText||'').trim();
    return {t: t.trim().replace(/\s+/g,' ').slice(0,80), role: e.getAttribute('role')||'', x:Math.round(r.x+r.width/2), y:Math.round(r.y+r.height/2), w:Math.round(r.width), h:Math.round(r.height)};
  }).filter(o => o.t || o.role));
}
async function click(p, re, opts={}) {
  const ls = await labels(p);
  const m = ls.filter(o => (typeof re==='string' ? o.t.includes(re) : re.test(o.t)) && (!opts.role || o.role===opts.role) && o.w>0);
  if (!m.length) throw new Error('no match '+re);
  m.sort((a,b)=>a.w*a.h-b.w*b.h);
  const o = m[opts.idx||0];
  await p.mouse.click(o.x,o.y); await p.waitForTimeout(opts.wait??1200);
  return o;
}
const {chromium}=require('playwright');
const L={en:{radio:null,add:/Add a child/,save:'Save',band:/4–6/,isl:{letters:'Alphabet Meadow',numbers:'Number Beach',music:'Music Studio',art:'Art Corner',noor:'Noor Garden',zoo:'Discovery Zoo'}},
 ar:{radio:'العربية',add:/أضف طفلًا/,save:'حفظ',band:/4–6|٤–٦|4-6/,isl:{letters:'حديقة الحروف',numbers:'شاطئ الأرقام',music:'استوديو الموسيقى',art:'ركن الرسم',noor:'حديقة النور',zoo:'حديقة الاكتشاف'}},
 fr:{radio:'Français',add:/Ajouter un enfant/,save:'Enregistrer',band:/4–6|4 à 6/,isl:{letters:'Le coin des lettres',numbers:'La plage des nombres',music:'Le studio de musique',art:'Le coin des artistes',noor:'Le jardin de Noor',zoo:'Le zoo des découvertes'}}};
const SHOTS=[['01_map',null,0],['02_letters','letters',0],['03_trace','letters',2],['04_numbers','numbers',0],['05_music','music',0],['06_art','art',1],['07_zoo','zoo',0],['08_noor','noor',0]];
const SIZES={play_phone:[960,540],play_tablet:[1280,800],ios_iphone69:[1434,660],ios_ipad13:[1366,1024]};
const only=process.argv[2]; const langs=(process.argv[3]||'en,ar,fr').split(',');
(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});
for(const lang of langs){const c=L[lang];
for(const [name,isl,gi] of SHOTS){ if(only&&only!=='all'&&!name.startsWith(only))continue;
 const ctx=await b.newContext({viewport:{width:1280,height:800},deviceScaleFactor:2}); const p=await ctx.newPage();
 try{
 await p.goto('http://localhost:8080/'); await p.waitForTimeout(5000);
 await p.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click()); await p.waitForTimeout(800);
 if(c.radio) await click(p,c.radio,{role:'radio'});
 await click(p,c.add,{role:'button'});
 await p.mouse.click(640,106); await p.keyboard.type(lang==='ar'?'ياكو':'Yako');
 await click(p,c.band,{role:'radio'});
 await click(p,c.save,{role:'button',wait:4000});
 if(isl){ const want=c.isl[isl];
   for(let i=0;i<8;i++){const ls=(await labels(p)).filter(o=>o.t===want&&o.role==='button'); if(ls.length&&ls[0].x>320&&ls[0].x<1250)break;
     const dir=(ls.length&&ls[0].x<320)?-1:1; await p.mouse.move(800,450); await p.mouse.wheel(dir*400,0); await p.waitForTimeout(700);}
   await click(p,want,{role:'button',wait:2500});
   let g=(await labels(p)).filter(o=>o.role==='button'&&o.w>=120&&o.w<400&&o.t);
   g.sort((a,b)=>(a.y-b.y)||(lang==='ar'?b.x-a.x:a.x-b.x));
   const t=g[gi]; console.log(lang,name,t&&t.t); await p.mouse.click(t.x,t.y); await p.waitForTimeout(4000);
   if(name==='06_art'){ for(const [x,y] of [[500,350],[560,420],[620,350],[700,450]]){await p.mouse.click(x,y); await p.waitForTimeout(500);} }
 }
 for(const [s,[w,h]] of Object.entries(SIZES)){ await p.setViewportSize({width:w,height:h}); await p.waitForTimeout(1500);
   require('fs').mkdirSync(`${__dirname}/out/${s}/${lang}`,{recursive:true}); await p.screenshot({path:`${__dirname}/out/${s}/${lang}/${name}.png`}); }
 }catch(e){console.log('ERR',lang,name,e.message);}
 await ctx.close();}}
await b.close();})();
