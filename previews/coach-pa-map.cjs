const fs=require('fs'),{chromium}=require('playwright'),sharp=require('sharp');
const dir='audio/Strasburg Narration/',file=dir+'Strasburg PA route';
const data=fs.readFileSync('src/CoachPAScript.luau','utf8');
const clips=Array.from(data.matchAll(/key="(\d\d[a-z])".*?seconds=([\d.]+), text="(.*?)"/g),([m,id,s,script])=>({id,s:+s,script}));
const source=fs.readFileSync(dir+'Cue sheet.csv','utf8').trim().split(/\r?\n/).slice(1).map(r=>r.split(',').slice(2,4).map(v=>v.slice(0,5)));
const rows=[
['Welcome aboard','Start at the East Strasburg platform before departure.'],
['Working railroad','As the yard tracks fan out, introduce freight and the rescue.'],
['Locomotive shop','Point out the shop on the right as it comes into view.'],
['Eight generations','Beyond the shops, near Paradise Lane and the Red Caboose.'],
['Raising steam','Use the open stretch before Esbenshade Road.'],
['Ghost of Old No. 6','Beyond Groff’s, allow 47 seconds before the crossing whistle.'],
['The echo','After the whistle fades at Black Horse Road, start the joke.'],
['Marie Ferree','Cue at the cemetery gates just beyond the crossing.'],
['The interchange','Start on the long curve before joining the Amtrak alignment.'],
['Abraham Lincoln','Alongside the main line, use the slow approach to Paradise.'],
['Paradise stop','Announce arrival, the runaround and the brake test.'],
['Amish farms','After leaving Paradise, start as fields return on the curve.'],
['Community life','Continue from Black Horse Road toward Groff’s Grove.'],
['The Garden Spot','After Groff’s, use the broad view toward Esbenshade.'],
['Dairy farms','Near Esbenshade, wait for a moo or use a pasture in view.'],
['Preserving farmland','Use the fields approaching the Red Caboose and Paradise Lane.'],
['Farewell','As the station returns to view, finish before unloading.']
];
const cues=[
['At the platform, before the departure whistle.','Continue the welcome as departure approaches.','Close the greeting before the yard commentary.'],
['Start as the first yard tracks spread apart.','Let the freight description finish. Stay with the yard.','Continue directly from the threat of abandonment.','Finish the rescue story before pointing out the shop.'],
['Time “running right” for the passengers’ view of the shop.','Finish while the shop is still alongside or receding.'],
['Clear the shops, near the Red Caboose Motel.','Continue into the open stretch beyond Paradise Lane.'],
['Use the fields between Paradise Lane and Esbenshade.','Finish the preparation story before the next whistle.'],
['Past Groff’s, start about 47 seconds before the whistle.','As the valley opens to the right, introduce the old line.','Keep the story moving as Black Horse Road approaches.','With about 15 seconds left before the whistle, name the crossing.','Finish “listen closely” and leave the PA silent for the whistle.'],
['Wait for the last whistle note and its echo to fade.','Give the first question a beat, then deliver the pay joke.','Finish the punchline before the cemetery story.'],
['Use the gates just past Black Horse Road, or the crossing exit.','Continue the settlers’ story as the cemetery falls behind.','Finish with the name Paradise before the main-line curve.'],
['Begin before the sharp left toward the Keystone Corridor.','As the tracks draw together, explain the earlier route.','Cue the hotel story when the white buildings come into view.','Point out the interchange track on the running right.'],
['Begin once alongside the main line at Leaman Place.','Introduce the crowd and lead straight into the quotation.','Play Lincoln’s reply immediately after “said.”','Set up Mary Todd Lincoln’s appearance.','Deliver the short quotation immediately after “quipped.”','Close the story as the train slows for Paradise.'],
['Announce Paradise once the coaches have stopped.','Explain the runaround before the locomotive changes ends.','Wait for the engine to recouple and the brake test to begin.','Follow the brake-test explanation, then let the crew finish.'],
['Once clear of the stop, use the first open view of farms.','Continue on the curve away from the main line.','As farmland fills the view, introduce Pennsylvania Dutch Country.','Use the open fields approaching Black Horse Road.'],
['Continue after 12d as the train heads toward Groff’s.','Use the first farmhouses in view after the crossing.','Finish the community story as the grove approaches.'],
['Beyond the grove, wait for a broad view toward Esbenshade.','Keep the farmland in view as you describe the acreage.','Finish the Garden Spot explanation before the livestock cue.'],
['After a cow sound, or beside the first suitable pasture.','Follow with the farm production figures.','Ask the question, then give riders a moment to guess.','Give the answer before moving on to preservation.'],
['Use the remaining fields before Paradise Lane.','Continue as the Red Caboose Motel draws closer.','Wrap up the farmland story before the yard fills the view.'],
['Once the East Strasburg platform is visible, allow nine seconds.']
];
const pine='#123e36',red='#a53625',blue='#005d6c',gold='#895600',paper='#fffaf0',ink='#193932';
const pad=i=>('0'+i).slice(-2),clock=s=>Math.floor(Math.round(s)/60)+':'+pad(Math.round(s)%60);
const zone=i=>i<11?red:i==11?gold:blue;
const groups=rows.map(([title,when],k)=>{let i=k+1,list=clips.filter(c=>c.id.startsWith(pad(i)));
if(list.length!==cues[k].length)throw Error(i);
return {i,title,when,list,color:zone(i),length:clock(list.reduce((s,c)=>s+c.s,0)),keys:list[0].id+(list.length==1?'':'–'+list.at(-1).id.slice(-1)),time:source[k].join('–')}});
console.log(clips.length,clock(clips.reduce((n,c)=>n+c.s,0)));
const label=(x,y,s,size=19,col=ink,anc='middle',font='Arial',bold=700)=>'<text x="'+x+'" y="'+y+'" font-family="'+font+'" text-anchor="'+anc+'" font-size="'+size+'" fill="'+col+'" font-weight="'+bold+'">'+s+'</text>';
const path=(d,c,w=2,attr='')=>'<path d="'+d+'" fill="none" stroke="'+c+'" stroke-width="'+w+'" '+attr+'/>';
const dot=(x,y,r,c)=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+c+'"/>';
const rect=(x,y,w,h,c)=>'<rect x="'+x+'" y="'+y+'" width="'+w+'" height="'+h+'" fill="'+c+'"/>';

const panorama='data:image/png;base64,'+fs.readFileSync(dir+'Strasburg PA panorama.png').toString('base64');
const styles=`
@page{size:1536px 1988px;margin:0}
*{box-sizing:border-box}
body{margin:0;font-family:Arial;color:${ink};background:${paper}}
.page{width:1536px;height:1988px;position:relative;break-after:page;overflow:hidden;background:${paper}}
.page:last-child{break-after:auto}
.photo{width:100%;height:1024px;display:block}
.banner{font:700 20px 'Arial';letter-spacing:1.6px;color:#fff8df;background:${pine};height:64px;display:flex;align-items:center;justify-content:space-between;padding:0 46px}
.banner em{font:22px Georgia;letter-spacing:0px}
.cols{display:grid;grid-template-columns:1fr 1fr;column-gap:56px;padding:24px 46px 0}
.h{display:flex;justify-content:space-between;align-items:center;font:700 31px Georgia;padding:0 0 12px;color:var(--c);border-bottom:3px solid}
.h span{font:700 16px Arial;letter-spacing:1.7px}
.line{height:76px;display:grid;grid-template-columns:90px 1fr 58px;align-items:center;border-bottom:1px solid #c8c6b4;gap:7px}
.key{color:var(--c);font:bold 24px Arial;font-variant-numeric:tabular-nums}
.line b{font:700 23px Georgia;display:block;margin-bottom:3px}
.line p{margin:0;font:20px/1.12 'Calibri'}
time{font:bold 21px Arial;color:var(--c);text-align:right}
.box{margin-top:20px;background:#ede9d9;border-left:7px solid ${gold};padding:17px 22px 17px}
.box h3{font:bold 24px Georgia;color:${pine};margin:0 0 9px}
.box p{margin:7px 0;font:22px/1.17 'Calibri'}
.foot{position:absolute;left:46px;right:46px;bottom:20px;font:18px Arial;display:flex;justify-content:space-between;gap:20px;color:#435a51}
.foot b{letter-spacing:1px}
a{color:inherit}
.hd{display:flex;align-items:center;justify-content:space-between;margin:30px 48px 4px}
h1{margin:0;font:bold 48px Georgia;color:${pine}}
.hd span{font:22px Georgia;color:#576652}
.map{margin:8px 46px 0;background:#f2efdf;display:block;border:1px solid #d4d3bf}
.detail{margin:0 46px}
.rule{display:grid;grid-template-columns:100px 117px 496px auto;align-items:center}
.leg{font:bold 17px Arial;letter-spacing:1.8px;color:#556458;height:50px}
.strip{display:flex;align-items:center;justify-content:space-between;background:var(--c);color:#fff9e5;height:46px;padding:0 17px;font:700 24px Georgia}
.strip span{font:21px Arial}
.row{font:23px/1.08 Calibri;border-bottom:1px solid #d0cebb;padding:0 0 0 12px}
.row b{font:bold 22px Arial;color:var(--c)}
.row i{font:italic 21px Georgia;color:#3c5147}
.row .num{font:20px Arial}
.note{margin:23px 46px 0;border-left:6px solid ${gold};background:#efe9d6;font:24px/1.25 Calibri;padding:16px 20px}
.note strong{color:${gold}}
`;
function section(gr){return `<div class="line" style="--c:${gr.color}"><div class="key">${gr.keys}</div><div><b>${gr.title}</b><p>${gr.when}</p></div><time>${gr.length}</time></div>`}
function footer(n,body){return '<div class="foot"><span>'+body+'</span><b>COACH PA &nbsp; / &nbsp; 0'+n+'</b></div>'}
const first=`<div class="page"><img class="photo" src="${panorama}"><div class="banner">STRASBURG RAIL ROAD &nbsp; / &nbsp; COACH PA <em>Play each group in letter order. Times show clip totals before pauses.</em> 56 CLIPS &nbsp; · &nbsp; 17 GROUPS</div>
<div class="cols"><div><div class="h" style="--c:${red}">East Strasburg → Paradise<span>OUTBOUND</span></div>${groups.slice(0,10).map(section).join('')}</div>
<div><div class="h" style="--c:${blue}">Paradise → East Strasburg<span>STOP &amp; RETURN</span></div>${groups.slice(10).map(section).join('')}
<div class="box"><h3>Where to leave space</h3>
<p><b>06e → 07a</b> &nbsp; Leave the PA quiet for the whistle and echo at Carpenter’s Crossing on Black Horse Road.</p>
<p><b>11b → 11c</b> &nbsp; Wait for the engine to change ends. Start the brake test explanation when the crew begins the test.</p>
<p><b>15c → 15d</b> &nbsp; Give passengers a moment to guess.</p></div></div></div>
${footer(1,'Illustrated route, not to scale. Locations are approximate, especially on the return. Use the view from the coaches to time each cue.')}</div>`;
// Track traced from Rail Drive rail positions. Distances are compressed vertically.
function diagram(start,end){
const d='M79 309 L746 309 Q766 309 782 307 L993 254 Q1022 248 1058 248 L1133 248 Q1229 248 1253 245 L1377 218 Q1445 202 1445 173 L1445 158 Q1441 116 1277 47';
let out=path(d,'#fffaf0',23)+path(d,'#40594b',12)+path(d,'#fffbed',5,'stroke-dasharray="10 5"');
const ret=start===12;
for(let [x,y] of [[362,309],[780,307],[1041,248],[1242,246]]) out+=path('M'+(x-5)+' '+(y-18)+'l10 36','#786e57',4);
for(let [x,y,txt] of [[138,362,'East Strasburg'],[360,362,'Paradise Lane'],[780,362,'Esbenshade Rd'],[1008,307,'Cherry Hill Rd'],[1069,207,'Groff’s'],[1245,307,'Black Horse Rd'],[1443,308,'Long curve'],[1110,52,'Paradise']]) out+=label(x,y,txt,22);
out+=path('M1183 45H1269','#746743',2)+dot(1277,47,10,pine)+dot(79,309,10,pine);
let marks=[[79,309,40,224],[125,309,119,224],[175,309,198,224],[363,309,378,224],[669,309,669,224],[1142,248,1142,158],[1247,246,1232,158],[1294,236,1310,172],[1445,177,1386,137],[1360,87,1318,32],[1277,47,1228,104],[1419,129,1460,69],[1236,246,1216,165],[960,262,959,174],[779,307,772,224],[462,309,455,224],[91,309,91,224]];
for(let i=start;i<=end;i++){let [x,y,a,b]=marks[i-1],c=zone(i);out+=path('M'+x+' '+y+' L'+a+' '+b,c,3)+dot(x,y,7,c)+dot(a,b,26,c)+label(a,b+8,pad(i),23,'white')}
out+=path("M1443 276L1443 222L1426 205","#786e57",2); let tips=start==1?['01–03   •   Platform, yard and shops','04–05   •   Red Caboose to open farmland','06   •   Finish before the crossing whistle']:start==7?['07–08   •   Listen for the echo, then look for the gates','09–10   •   Long curve and the main line','11   •   Stop at Paradise for the runaround']:['12–13   •   Leave Paradise and pass the farms','14–16   •   Use the open views beyond Groff’s','17   •   Thank riders at the station approach'];
out+=label(32,45,ret?'RETURN     ←     TOWARD EAST STRASBURG':'OUTBOUND     →     TOWARD PARADISE',20,ret?blue:red,'start');
tips.forEach((s,j)=>out+=label(32,84+j*35,s,23,ink,'start','Calibri',500));
return '<svg class="map" width="1444" height="384" viewBox="0 0 1538 384">'+out+'</svg>'}
const detailPages=[
[1,6,'Departure and the ghost story','Whistle cue','The five parts of 06 take 46.6 seconds together. Allow extra time between clicks. Finish 06e before the whistle for Black Horse Road.'],
[7,11,'Carpenter’s Crossing to Paradise','At Leaman Place','The panel calls it “Lemon Place.” Use the sharp left curve, the parallel tracks and the interchange as your landmarks. Keep 10b–10c and 10d–10e together.'],
[12,17,'The return to East Strasburg','Flexible timing','The recording cuts between scenes. Use farms, pastures and the station approach as guides. If there is no cow sound in the game, use a visible pasture for 15a.']
];
function page([start,end,name,call,desc],j){
const sections=groups.slice(start-1,end);
const height=Math.floor((1152-sections.length*46)/sections.reduce((s,g)=>s+g.list.length,0));
return `<div class="page"><div class="banner">STRASBURG RAIL ROAD &nbsp; / &nbsp; COACH PA <em>Rail Drive &nbsp; · &nbsp; ${j===2?'Return trip':'Outbound trip'}</em> GROUPS ${pad(start)}–${pad(end)}</div>
<div class="hd"><h1>${name}</h1><span>Numbers match the PA panel groups</span></div>
${diagram(start,end)}
<div class="detail"><div class="rule leg"><span>CLIP</span><span>LENGTH</span><span>OPENING WORDS</span><span>WHEN TO PRESS PLAY</span></div>
${sections.map(gr=>`<div style="--c:${gr.color}"><div class="strip">${pad(gr.i)} &nbsp; ${gr.title} <span>Source &nbsp; ${gr.time} &nbsp; &nbsp; / &nbsp; &nbsp; PA &nbsp; ${gr.length}</span></div>${gr.list.map((c,k)=>{
let t=c.script.split(' ').slice(0,7).join(' ');while(t.length>38)t=t.slice(0,t.lastIndexOf(' '));if(t!==c.script)t=t.replace(/[,.;]$/,'')+'…';
return `<div class="rule row" style="height:${height}px"><b>${c.id}</b><span class="num">${c.s.toFixed(1)} s</span><i>${t}</i><span>${cues[gr.i-1][k]}</span></div>`}).join('')}</div>`).join('')}</div>
<div class="note"><strong>${call}</strong> &nbsp; ${desc}</div>
${footer(j+2,j===2?'Landmarks &nbsp; <a href="https://mail.hawkinsrails.net/preservation/src/src_line.html">HawkinsRails route guide</a> &nbsp; / &nbsp; <a href="https://briansolomon.com/trackingthelight/views-from-carpenters-cemetery/">Carpenters Cemetery</a> &nbsp; · &nbsp; Audio from your cue sheet and CoachPAScript.':'Source = position in the edited download.mp3, rounded down to seconds. &nbsp; PA = combined clip length, excluding pauses. All locations approximate.')}</div>`}
;(async()=>{
const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
try{
const p=await browser.newPage({viewport:{width:1536,height:1988}});
await p.setContent('<!doctype html><html lang="en"><meta charset="utf-8"><title>Strasburg Rail Road | Coach PA guide</title><style>'+styles+'</style>'+first+detailPages.map(page).join('')+'</html>');
await p.evaluate(()=>document.fonts.ready);
console.log(await p.evaluate(()=>[...document.querySelectorAll('.page')].map(el=>[el.querySelector('.note,.box').getBoundingClientRect().bottom-el.getBoundingClientRect().top,...[...el.querySelectorAll('.row,.line,.row span,.row i,.line p')].filter(e=>e.scrollHeight>e.clientHeight+1||e.scrollWidth>e.clientWidth+1).map(e=>e.textContent.slice(0,24))])));
await p.screenshot({path:file+'.png'});
await p.pdf({path:file+'.pdf',preferCSSPageSize:true,printBackground:true,tagged:true});
for(let i=0;i<4;i++)await sharp(await p.locator('.page').nth(i).screenshot()).resize(820).png().toFile('previews/pa-review'+i+'.png');
}finally{await browser.close()}
})()

