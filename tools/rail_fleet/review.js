"use strict";

const $=id=>document.getElementById(id)
const report=JSON.parse($("evidence").textContent)
if(report.build) $("build").textContent="Studio measurements · Build "+report.build
const {engines,sets,matrix,line,checks,gallery,pictures}=report
const ids=Object.keys(engines)
const groups=Object.keys(report.families)
const photos=Object.keys(gallery)
let album=photos
const setIDs=Object.keys(sets)
const grid=$("main")
const safe=x=>String(x).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]))
const n=(x,d=0)=>x==null?"—":Number(x).toLocaleString("en-US",{minimumFractionDigits:d,maximumFractionDigits:d})
const time=t=>`${Math.floor(t/60)}m ${String(Math.floor(t%60)).padStart(2,"0")}s`
const tag=id=>id.slice(-3)
const category=e=>e.spec.replica?"Replica":e.spec.hp?"Diesel":"Steam"
const family=e=>report.families[e.kind]
const option=(value,label,selected)=>`<option value="${safe(value)}" ${value===selected?"selected":""}>${safe(label)}</option>`
const stat=(title,val,unit="",detail="")=>`<div><dt>${title}</dt><dd>${val}${unit?` <small>${unit}</small>`:""}</dd>${detail?`<span>${detail}</span>`:""}</div>`
const values=(rows)=>`<dl class="stats">${rows.map(r=>stat(...r)).join("")}</dl>`
const key=(text,style="")=>`<span class="key ${style}">${text}</span>`
const lead=(k,title,subtitle="")=>`<div class="sectionTitle"><div class="kicker">${k}</div><h1>${title}</h1>${subtitle?`<p>${subtitle}</p>`:""}</div>`
const table=(head,rows)=>`<div class="scroll" role="region" aria-label="${safe(head[0])}" tabindex="0"><table><thead><tr>${head.map(x=>`<th scope="col">${x}</th>`).join("")}</tr></thead><tbody>${rows.map(row=>`<tr>${row.map((x,i)=>i?`<td>${x}</td>`:`<th scope="row">${x}</th>`).join("")}</tr>`).join("")}</tbody></table></div>`
const jump=(target,text,num)=>`<button class="jump" data-go="${target}" ${num?`data-unit="${num}"`:""}>${safe(text)}<span aria-hidden="true">↗</span></button>`
const switcher=(key,opts,active)=>`<div class="switch">${Object.entries(opts).map(([v,title])=>`<button data-${key}="${v}" aria-pressed="${active===v}">${title}</button>`).join("")}</div>`
const shot=(image,detail=true)=>{
    const [kind,title,desc]=gallery[image]
    const display=engines[image]?jump("engine",title,image):safe(title)
    return `<figure><button class="photo" data-photo="${image}" aria-label="Enlarge ${safe(title)}"><img loading="lazy" alt="${safe(title)}"><span aria-hidden="true">⤢</span></button>${detail?`<figcaption><b>${display}</b> ${safe(desc)}</figcaption>`:!engines[id].photo&&ids.filter(k=>engines[k].kind===kind).length>1?`<figcaption>${safe(title)} · Class example</figcaption>`:""}</figure>`
}
let id="stock-094", page="engine", consist="stock-026", loadMode="loaded", leg="outbound", metric=3, probe=0
let search="", rosterMode="All", order="Number", photoIndex=0
const photoFor=kind=>photos.find(k=>gallery[k][0]===kind)
const unitOrder=groups.flatMap(g=>ids.filter(k=>engines[k].kind===g))
$("engine").innerHTML=groups.map(g=>`<optgroup label="${safe(report.families[g][0])}">${ids.filter(k=>engines[k].kind===g).map(k=>option(k,tag(k)+"   "+engines[k].name,id)).join("")}</optgroup>`).join("")

function eventView(e) {
    const q=e.event
    if (!q) return ""
    const helper=engines[q.helper]
    const movement=[["Push · service",q.push],["Pull · emergency",q.pull]]
    return `<h2>Seven coaches between the engines</h2>
      <p>${safe(helper.name)} pushed the replica at the head of the train, then pulled it back. The helper supplied the brakes and all the power. The whole train weighed ${n(q.lb)} lb, including ${n(e.spec.weight)} lb for the replica.</p>
      ${table(["Run","Time to 15 mph","Brake signal delay","Cylinder","Stop time","Distance"],movement.map(([label,r])=>[label,n(r.time,1)+" s",n(r.pipeDelay,1)+" s",r.cylinder+" psi",n(r.stop,1)+" s",n(r.feet,1)+" ft"]))}
      <p class="note">An accelerated run on the in-game track. The delay measures the first drop in brake pipe pressure at the replica. Both applications began near 15 mph.</p>`
}

function towView(e) {
    const t=e.tow
    return `<div class="notice"><span class="kicker">Helper required</span><h2>Drive from ${safe(engines[t.helper].name)} or another powered Rail Drive engine.</h2><p>The replica rolls and works its brakes through the helper. After a cut, the cab and remote refuse power and the air whistle loses its supply.</p>${jump("engine","Open the tested helper",t.helper)}</div>
    <h2>Coupled driving test</h2>
    ${values([["Contact",n(t.contact,2),"mph"],["First run",n(t.speed,2),"mph"],["Return",n(t.returnSpeed,2),"mph"],["Pipe charged",n(t.air),"psi"]])}
    ${values([["Service",t.service,"psi"],["Emergency",t.dump,"psi"],["Tow limit",t.limit,"mph"],["Solo movement",t.cut.solo,"studs"]])}
    <p class="note">Measured in Play Solo. The sign gives the helper's direction. The helper was parked before the remote checks and uncoupling.</p>${eventView(e)}`
}

function overview(e) {
    const {spec:s,kind}=e
    const [title,gear,desc]=family(e)
    const photo=e.photo||photoFor(kind)
    const mode=s.replica?"Unpowered":s.hp?"Diesel-electric":"Steam"
    const name=e.name
    const hero=`<div class="hero ${photo?"":"plain"}">
        <div>${lead(`${mode} <i>·</i> ${safe(kind)} <i>·</i> ${tag(id)}`,safe(name),safe(desc))}
        <dl class="facts">
        ${s.replica?stat("Solo pull",0,"lbf"):stat("Rated starting pull",n(s.pull),"lbf")}
        ${s.replica?stat("Tow ceiling",s.limit,"mph"):s.hp?stat("Engine rating",s.hp,"hp"):stat("Working pressure",s.psi,"psi")}
        ${!s.replica?stat("Speed ceiling",s.reverse?`${s.limit} / ${s.reverse}`:s.limit,"mph"):stat("Weight",n(s.weight),"lb")}
        </dl></div>${photo?shot(photo,false):""}</div>`
    if (e.tow) return hero+towView(e)
    return hero+`<section><div class="split"><h2>Level track</h2>
       ${switcher("mode",{loaded:"Seven coaches",light:"Light engine"},loadMode)}</div>
       <div id="levels"></div></section>
       <section><h2>Engine settings</h2>
       ${values([["Working weight",n(s.weight),"lb",s.tank||s.hp?"Estimate or class rating":"Engine and tender"],
                 ["On drivers",n(s.drivers),"lb"],["Wheel diameter",s.inches,"in","Prototype"],["Modeled rail power",n(s.railHP),"hp","At the wheel rims"]])}
       ${s.hp?values([["Idle to rated",`${s.idleRPM}–${s.maxRPM}`,"rpm"],["Continuous pull",n(s.continuous),"lbf"],["Tank",s.tankGal,"US gal"],["Fuel model",`${s.idleGPH}–${s.ratedGPH}`,"gal/h"]]):
       values([["Valve motion",gear],["Water",n(s.gallons),"US gal"],["Coal",n(s.coal),"lb"],["Safety outlets",e.render.valves]])}
       <p class="note">Working weights include nominal supplies. Rail power, consumption and many speed ceilings are estimates. The ceiling is a vehicle setting. Track speed orders still apply. ${s.reverse?"The two speeds are forward and reverse.":""} ${e.kind==="Lady"?"All of Lady’s ratings are fictional.":""}</p>
       </section><div class="links">${jump("loads","Compare car sets")}${jump("line","See route readings")}${jump("motion","Inspect running gear")}</div>`
}
function speedPlot(a,b) {
    const points=r=>[[0,0],[30,r.at30],[60,r.at60],[120,r.at120],[180,r.top]]
    const max=Math.ceil(Math.max(10,...[a,b].flatMap(r=>points(r).map(p=>p[1])))/10)*10
    const x=t=>44+450*t/180, y=v=>186-v*(156/max)
    const series=(r,cl)=>`<g class="${cl}">
        <polyline fill="none" points="${points(r).map(([t,v])=>`${x(t)},${y(v)}`).join(" ")}"/>
        ${points(r).map(([t,v])=>`<circle cx="${x(t)}" cy="${y(v)}" r="4.5"><title>${t} s · ${n(v,1)} mph</title></circle>`).join("")}
        <text text-anchor="end" x="551" y="${y(r.top)+4+(Math.abs(a.top-b.top)/max<.1&&cl==="old"?16:0)}">${n(r.top,1)}</text></g>`
    return `<svg role="img" aria-label="Speed in mph, updated and previous, at 0, 30, 60, 120 and 180 seconds" viewBox="0 0 564 222">
       ${[0,.25,.5,.75,1].map(v=>`<path class="grid" d="M44 ${y(max*v)}H494"/><text text-anchor="end" x="33" y="${y(max*v)+4}">${n(max*v,(max*v)%1?1:0)}</text>`).join("")}
       ${points(a).map(([t])=>`<text text-anchor="middle" x="${x(t)}" y="209">${t} s</text>`).join("")}
       ${series(b,"old")}${series(a,"new")}</svg>`
}
function levelPanel(e) {
    const a=e.now[loadMode],b=e.old[loadMode]
    const first=b.t15?`${n(b.t15,1)} s`:"Not reached"
    const pair=(name,current,previous)=>[name,`<b>${current}</b>`,previous]
    const explain=b.drop?`The previous engine lost readiness at ${n(b.drop.t,1)} seconds, ${n(b.drop.mph,1)} mph and ${n(b.drop.psi)} psi. `:""
    $("levels").innerHTML=`<div class="duo">
      <div><div class="graphTitle"><b>Speed · mph</b><div>${key("Updated")}${key("Previous","old")}</div></div>
      ${speedPlot(a,b)}<p class="note">Samples at 0, 30, 60, 120 and 180 seconds of full power. ${explain}${loadMode==="loaded"?"Seven Half Hourly coaches add 602,000 lb in the revised model.":"The engine runs with its own tender, if fitted."}</p></div>
      <div>${table(["Measurement","Updated","Previous"],[
        pair("Time to 15 mph",`${n(a.t15,1)} s`,first),pair("Speed at 180 s",`${n(a.top,1)} mph`,`${n(b.top,1)} mph`),
        pair("Full service",`${n(a.service.feet,1)} ft`,`${n(b.service.feet,1)} ft`),pair("Emergency",`${n(a.dump.feet,1)} ft`,`${n(b.dump.feet,1)} ft`),
        pair("Main reservoir",`${a.air} psi`,`${b.air} psi`),
        ...(!e.spec.hp?[pair("Boiler at 180 s",`${a.finalPSI} psi`,`${b.finalPSI} psi`)]:[])])}
        <p class="note">Both braking tests start at 15 mph. Startup time and the time to release the brakes are separate from acceleration. The 180-second reading can be below the speed ceiling.</p>
      </div></div>`
}
function loads(e) {
    if(e.tow) return lead("Loads & brakes",safe(e.name))+towView(e)
    return `${lead("Loads & brakes",safe(e.name),"Select a passenger or freight set for a level start and two stops from 15 mph. These are simulated distances on dry rail.")}
    <label class="selectLine" for="cars">Car set <select id="cars">${setIDs.map(k=>option(k,`${tag(k)}   ${sets[k].name}`,consist)).join("")}</select></label>
    <div id="comp"></div>
    <section><div class="split"><h2>All 14 sets</h2><small>Stops in feet from 15 mph</small></div><div id="setTable"></div></section>`
}
function loadPanel(e) {
    const row=matrix[id][consist], set=sets[consist], recovery=checks.recovery[e.kind]
    const scale=1.13*Math.max(...Object.values(matrix[id]).map(v=>v.service))
    const bar=(label,val,sec,cl)=>`<div class="range ${cl}"><div>${label}<small>${n(sec,1)} s</small></div><div class="rail"><div style="width:${val*100/scale}%"><b>${n(val,1)} ft</b></div></div></div>`
    $("comp").innerHTML=`${values([["Cars",set.cars,"",`${set.axles} axles · ${set.trucks} trucks`],["Trailing load",n(set.weight),"lb"],["Total weight",n(row.weight),"lb"],["Time to 15 mph",n(row.t15,1),"s"]])}
    <section class="duo"><div><h2>Stopping distance</h2>${bar("Full service",row.service,row.serviceSec,"service")}${bar("Emergency",row.emergency,row.emergencySec,"dump")}
    <p class="note">The emergency stop took ${n(row.service-row.emergency,1)} fewer feet. These tests use the actual set length and wheel count. The engine page uses a fixed comparison load and a different startup sequence.</p></div>
    <div><h2>Air brakes</h2>${table(["Pressure, psi","Released","Service","Emergency"],[["Brake pipe","90","64","0"],["Engine cylinder","0","64","77 → 68"],["Car cylinders","0","64","77"]])}
    <p class="note">Full charge assumed. The engine's independent setting is ${checks[e.kind].independent} psi. The main reservoir cycles between ${recovery.cutIn} and ${recovery.full} psi.</p></div></section>`
    $("setTable").innerHTML=table(["Set","Cars","Load, lb","0–15 mph, s","Service","Emergency"],Object.entries(matrix[id]).sort().map(([k,v])=>[
        `<button class="rowLink" data-set="${k}" aria-pressed="${k===consist}">${tag(k)} &nbsp; ${safe(sets[k].name)}</button>`,
        sets[k].cars,n(sets[k].weight),n(v.t15,1),n(v.service,1),n(v.emergency,1)]))
}

const ft=56/(12*6.4)
function dutyPanel(e) {
    const row=report.duty[e.kind], empty=report.depletion[e.kind]
    const contents=e.spec.hp?
      [["Fuel used",n(row.use.fuel,1),"US gal"],["Idle burn",n(row.idle.fuel,1),"US gal","In 10 minutes"]]:
      [["Water used",n(row.use.water),"US gal"],["Coal burned",n(row.use.coal),"lb"]]
    const valuesHere=[...contents,["Main air minimum",row.minAir,"psi"],["Top speed",n(row.top,1),"mph"]]
    const tests=empty?`<h3>Starting with 1% of one supply</h3>
        ${table(["Empty supply","Traction cutoff","Speed then","Recovery after refill"],["water","coal"].map((key,i)=>{
            const v=empty[key]
            return [i?"Coal":"Water",n(v.cut,1)+" s",n(v.speed,1)+" mph",v.recovery+" s"]
        }))}
        <p class="note">These are separate full-power tests. The engine still has water in the boiler and a fire on the grate after the tank or bunker runs dry. Timing starts at power application. Recovery starts after a braked stop and refill.</p>`:""
    return `<section><h2>45-minute consumption test</h2>
        <p>A separate simulation used the ${safe(family(e)[0])} profile with a warm start, seven coaches and two 4½-mile legs. It followed the grade pattern of the model route, with a four-minute stop and the remaining time at rest. This is a class estimate.</p>
        ${values(valuesHere)}
        ${e.spec.hp?"":`<p class="note">Includes the change in water glass and firebed. During the run the glass stayed at or above ${row.lowestGlass}% and boiler pressure stayed at or above ${row.lowestBoiler} psi.</p>`}
        ${tests}</section>`
}

function route(e) {
    const title=lead("Main line · Half Hourly coaches",safe(e.name),"The engine pulled seven coaches in reverse and pushed them back to East Strasburg. A simulated driver aimed for 15 mph on an accelerated clock.")
    if (e.tow) return lead("Route test",safe(e.name))+towView(e)
    if (!line[id]) return title+`<p>Route data unavailable in this preview.</p>`
    const r=line[id][leg]
    const metrics={3:"Speed · mph",4:"Grade · %",6:"Main air · psi",7:e.spec.hp?"Engine · rpm":"Boiler · psi",8:"Rim force · lbf",9:"Cylinder · psi",11:"Power · steps",1:"Elevation · ft"}
    const pressures=e.spec.hp?["Fuel at stop",n(r.fuel,1),"US gal"]:["Boiler range",r.minimumBoiler+"–"+r.maximumBoiler,"psi"]
    return `${title}<div class="split toolbar">${switcher("leg",{outbound:"Outbound",home:"Return"},leg)}
       <output id="cursorValue" for="metric milepost"></output>
       <label for="metric">Reading <select id="metric">${Object.entries(metrics).map(([k,v])=>option(k,v,String(metric))).join("")}</select></label></div>
       <div class="profile">
          <div><div id="plot"></div><input type="range" id="milepost" aria-label="Trace sample" min="0" max="${r.trace.length-1}" value="${Math.min(probe,r.trace.length-1)}"></div>
          <div class="map"><div class="kicker">Track plan</div><div id="plan"></div><div id="location"></div></div>
       </div>
       <div id="sample"></div>
       <p class="note">Follow a reading by pointing at the chart or moving the slider. Samples are approximately 250 studs apart. The final service stop can extend past the last sample.</p>
       <section><h2>Complete ${leg==="home"?"return":"outbound"} run</h2>
       ${values([["Length",n(r.studs*ft/5280,2),"mi"],["Elapsed",time(r.time)],["Peak speed",n(r.top,1),"mph"],["Final stop",n(r.stopFeet,1),"ft",`From ${n(r.approach,1)} mph`]])}
       ${values([["Grade",n(r.min,1)+" to "+n(r.max,1),"%"],["Main air",r.minimumAir+"–"+r.maximumAir,"psi"],pressures,
            e.spec.hp?["Fuel used",n((leg==="home"?line[id].outbound.fuel:e.spec.tankGal)-r.fuel,1),"US gal","Rounded tank change"]:["Water at stop",n(r.water),"US gal",`${n(r.coal)} lb coal remaining`]])}
       <p class="note">The speed target is a driver input. Obstacles, load and grades affect the speed attained. Grade and air pressure come from the simulation. Profile height uses the model's rail scale.</p>
       </section>${dutyPanel(e)}${jump("motion","See the coupler measurements")}`
}
function lineChart(e) {
    if (!line[id]) return
    const trace=line[id][leg].trace
    const data=trace.map(p=>p[metric]*(metric===1?ft:1))
    const unit=({3:"mph",4:"%",6:"psi",7:e.spec.hp?"rpm":"psi",8:"lbf",9:"psi",1:"ft",11:"steps"})[metric]
    const high=Math.max(...data),low=Math.min(...data)
    const step=([.25,.5,1,2,5,10,20,25,50,100,200,500,1000,2000,5000,10000,20000].find(s=>s>=Math.max(.1,high-low)/5)??25000)
    const bottom=Math.floor(low/step)*step
    const top=Math.max(bottom+step,Math.ceil(high/step)*step)
    const width=710, distance=trace.at(-1)[10]
    const x=i=>67+width*trace[i][10]/distance
    const y=v=>215-185*(v-bottom)/(top-bottom)
    const path=data.map((v,i)=>`${x(i).toFixed(1)},${y(v).toFixed(1)}`).join(" ")
    const short=v=>Math.abs(v)>=1000?n(v/1000,v%1000?1:0)+"k":n(v,step<1&&v%1?2:0)
    let ticks=""
    for(let t=bottom;t<=top+step/10;t+=step)
        ticks+=`<path class="grid" d="M67 ${y(t)}H777"/><text x="58" y="${y(t)+4}" text-anchor="end">${short(t)}</text>`
    for(let mile=0;mile<=distance*ft/5280;mile+=.5)
        ticks+=`<text x="${67+width*mile*5280/(distance*ft)}" y="242" text-anchor="middle">${n(mile,1)}</text>`
    $("plot").innerHTML=`<svg id="trace" role="img" aria-label="Profile in ${unit} over distance in miles" viewBox="0 0 800 258">
       <defs><linearGradient id="fade" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#318472" stop-opacity=".23"/><stop offset="1" stop-color="#318472" stop-opacity=".03"/></linearGradient></defs>
       <text x="67" y="15" font-weight="700">${unit}</text>${ticks}
       <polygon points="67,215 ${path} 777,215" fill="url(#fade)"/>
       <polyline fill="none" stroke="var(--green)" stroke-width="2.8" points="${path}"/>
       <path id="cross" d="M0 27V215" stroke="var(--red)" stroke-dasharray="4 3" stroke-width="1.8"/>
       <circle id="reading" r="6" fill="var(--red)" stroke="white" stroke-width="2.3"/>
       <text x="777" y="15" text-anchor="end">Miles</text></svg>`
    const px=p=>18-p[0]/18000*304, py=p=>18+p[2]/9000*152
    const plan=trace.map(p=>`${px(p).toFixed(1)},${py(p).toFixed(1)}`).join(" ")
    $("plan").innerHTML=`<svg viewBox="0 0 340 185" role="img" aria-label="Track plan from simulation coordinates">
      <polyline points="${plan}" fill="none" stroke="#9a9887" stroke-width="8" stroke-linejoin="round"/>
      <polyline points="${plan}" fill="none" stroke="white" stroke-width="3" stroke-dasharray="2 6"/>
      <circle cx="18" cy="18" r="5" fill="var(--ink)"/><circle cx="313" cy="165" r="5" fill="var(--ink)"/>
      <text x="12" y="45">East Strasburg</text><text x="312" y="123" text-anchor="end">Paradise</text>
      <circle id="loc" r="8" stroke="white" stroke-width="2" fill="var(--red)"/></svg>`
    function sample(i) {
        probe=Math.min(Math.max(i,0),trace.length-1)
        $("milepost").value=probe
        const p=trace[probe]
        $("reading").setAttribute("cx",x(probe))
        $("reading").setAttribute("cy",y(data[probe]))
        $("cross").setAttribute("transform",`translate(${x(probe)} 0)`)
        $("loc").setAttribute("cx",px(p))
        $("loc").setAttribute("cy",py(p))
        $("location").innerHTML=`<b>${n(p[10]*ft/5280,2)} mi</b> <span>${time(p[5])} elapsed</span>`
        $("sample").innerHTML=values([["Speed",n(p[3],1),"mph"],["Grade",n(p[4],1),"%"],[e.spec.hp?"Engine":"Boiler",n(p[7]),e.spec.hp?"rpm":"psi"],["Main air",p[6],"psi"],["Rim pull",n(p[8]),"lbf"],["Cylinder",p[9],"psi"]])
        const label=`${n(p[10]*ft/5280,2)} miles · ${n(data[probe],metric===4?1:2)} ${unit}`
        $("milepost").setAttribute("aria-valuetext",label)
        $("plot").title=label
        $("cursorValue").value=n(data[probe],[3,4,1].includes(metric)?1:0)+" "+unit
    }
    $("milepost").oninput=ev=>sample(+ev.target.value)
    $("trace").onpointermove=$("trace").onpointerdown=ev=>{
        const bounds=ev.currentTarget.getBoundingClientRect()
        const target=((ev.clientX-bounds.left)*800/bounds.width-67)/width*distance
        const near=trace.reduce((j,p,i)=>Math.abs(p[10]-target)<Math.abs(trace[j][10]-target)?i:j,0)
        if(near!==probe) sample(near)
    }
    sample(probe)
}

function motion(e) {
    const {gear:g,spec:s,render:r,road}=e
    const travel=report.valves[e.kind==="E2"||e.kind==="E2a"?"Atlantic":e.kind]
    const trip=line[id]
    const galleryRows=photos.filter(k=>!engines[k] && gallery[k][0]===e.kind)
    const examples=galleryRows.length?`<div class="photos compact">${galleryRows.map(k=>shot(k)).join("")}</div>`:""
    const label=s.hp?"Diesel-electric":s.replica?"Unpowered replica":"Steam"
    const setup=lead("Running gear · "+label,safe(e.name),safe(family(e)[2]))
    const gearData=values([[s.hp?"Driven axles":s.replica?"Rolling axles":"Driving axles",g.drivers],["Other axles",g.idlers],["Secondary links",g.links],["Visible motors",`${r.visible} / ${r.motors}`]])
    let parts=`<section><h2>What moved</h2>${table(["Studio check","Recorded result"],[
        ["Valve gear or prime mover",family(e)[1]],
        ...(g.pins?[["Pin and guide checks",`${g.pins} pairs × ${g.settings} settings × 361 angles`],
            ["Largest joint error",`${n(g.worst,5)} stud`]]:[]),
        ["Largest rendered pose error",`${n(r.worst,6)} stud`],
        ["Live acceleration and stops",road?`${n(road.fwd,2)} mph forward · ${n(Math.abs(road.reverse),2)} mph reverse`:"Helper operation"],
        ...(road?.cadence && road.backwards?[
            ["Exhaust beats per turn",`${n(road.cadence.beatsPerTurn,2)} forward · ${n(road.backwards.beatsPerTurn,2)} reverse`],
            ["Clip starts under power",`${road.cadence.onsets} forward · ${road.backwards.onsets} reverse`]]:[]),
        ["Emitter directions",n(r.emitterChecks)+" checked"],
        ["Exhaust / safety / drains",`${r.stacks} / ${r.valves} / ${r.drains}`],
        ...(r.cordSpans?[["Bell cord travel",n(r.cordTravel,2)+" stud"]]:[]),
        ...(r.swing?[["Bell and clapper movement",n(r.swing*180/Math.PI,1)+"° and "+n(r.strike*180/Math.PI,1)+"°"]]:[]),
        ["Loaded audio players",`${r.audio} of ${r.audio+r.missingAudio.length}`],
    ])}
       <p class="note">A motor here is a render joint used to place a moving part. Maximum joint error measures remaining separation at a pin or guide after allowing the designed sliding travel. ${s.psi?"For exhaust timing the client counted starts of the recorded clips and measured the angle of a visible driver between the first and last beats.":s.hp?"The diesel wheelsets have no external rods.":"The helper supplied the traction."}</p></section>`
    const wheels=road||e.tow
    if(wheels?.rollForward && wheels?.rollReverse) {
        const samples=[wheels.rollForward,wheels.rollReverse]
        const runs=samples.map((v,i)=>{
            const firstDriver=v.wheels.find(w=>w[0]==="D")
            const worst=Math.max(...v.wheels.map(w=>Math.abs(w[3]/v.studs-1)))
            return [i?"Reverse":"Forward",n(v.studs,2),n(firstDriver[3],2),n(v.wheels.length),n(100*worst,3)+"%"]
        })
        parts+=`<section><h2>Wheel travel on straight track</h2>${table(["Run","Body, studs","Sample axle, studs","Axles","Worst difference"],runs)}
         <p class="note">The client followed each visible wheel for just over three driver turns${s.replica?" under tow":""}. Tire travel comes from its measured change in angle and its modeled radius. The last column shows the largest difference from body travel across all the axles.</p></section>`
    }
    if(travel) {
        parts+=`<section><h2>Valve travel · ${safe(family(e)[1])}</h2>`+
           table(["Position","Side 1, in","Side 2, in","Side 1 phase","Side 2 phase"],["forward","middle","reverse"].map((p,i)=>{
               const pair=travel[p]
               return [["Full forward","Mid gear","Full reverse"][i],...pair.map(x=>n(x.strokeIn,3)),...pair.map(x=>n(x.phaseDeg,1)+"°")]
           }))+`<p class="note">Measured travel is the end-to-end movement of the modeled valve over a full turn. The phase is relative to its own driver. Mid gear can still have motion from the crosshead or eccentrics.</p></section>`
    }
    if (travel && road?.backwards && road.cadence.stemIn?.length===2) {
        const observed=[road.cadence,road.backwards]
        parts+=`<section><h2>Running valve check</h2>${table(["Driving test","Side 1, in","Side 2, in","Driver turns"],
            observed.map((v,i)=>[i?"Reverse":"Forward",n(v.stemIn[0],3),n(v.stemIn[1],3),n(v.turns,2)]))}
        <p class="note">In a separate drive the client measured both visible stems with full cutoff and light power. A camera frame can fall just before or after the end of a stroke.</p></section>`
    }
    if (s.hp) {
        const c=checks[e.kind], m=checks.motors[s.fieldUp?"ge":"sw"]
        parts+=`<section><h2>Power at 15 mph</h2><p>Each input was held while the simulated governor settled. The force readout rounds to 25 lbf.</p>
        ${table(["Power step","Engine rpm","Rim pull, lbf"],c.rpm.map((rpm,i)=>[i+1,n(rpm),n(c.notches[i])]))}
        <p class="note">A separate constant-current simulation reached the protective limit after ${n(m.at)} seconds at maximum starting effort. This time is estimated. The controller then held ${n(m.limit)} lbf until the motors cooled.</p></section>`
    }
    if (trip) {
        parts+=`<section><h2>Coupled on curves</h2>
         ${values([["Connections checked",n(trip.readings*7)],["Peak shank angle",n(trip.maxYaw,2),"°"],["Shank travel",n(trip.maxStroke,3),"stud"],["Jaw error",n(Math.max(...trip.couplers.map(c=>c.jaw)),4),"stud"]])}
         <p class="note">The route test measured all seven connections twice per simulated second. The client checked the visible jaws at two curves. Both link references were present in ${trip.couplers.filter(c=>!c.oneSided).length} of 2 readings. Shank travel is measured along the coupling axis.</p></section>`
    }
    return setup+gearData+examples+parts
}
function roster() {
    return lead("Fleet register","All equipment","Search by number, livery, board label or class. Opening a car set uses the selected powered engine, or the tested helper for a replica.")+
        `<div class="split toolbar"><input type="search" id="search" placeholder="Find a train or set" aria-label="Filter roster" value="${safe(search)}">
           <label>Show <select id="filter">${["All","Steam","Diesel","Replica","Cars"].map(x=>option(x,x,rosterMode)).join("")}</select></label>
           <label>Sort <select id="order">${["Number","Name","Weight","Speed ceiling","Time to 15 mph","Service stop"].map(x=>option(x,x,order)).join("")}</select></label>
           <div class="note" id="resultCount" aria-live="polite"></div>
        </div><div id="equipment"></div>
        <p class="note">The first column shows the internal stock ID. Acceleration and full-service stopping results use the seven-coach benchmark. The speed ceiling uses the forward setting. Set weights are estimates for the whole set.</p>`
}
function list() {
    const rows=[...ids,...setIDs].map(k=>{
        const e=engines[k], s=e?.spec, v=e?.now.loaded
        const label=e??sets[k]
        const cls=e?category(e):"Cars"
        const text=[k,cls,label.button,label.template,label.name,e?.kind,...(e?family(e).slice(0,2):[])].join(" ").toLowerCase()
        return {k,cls,text,name:label.name,weight:e?s.weight:sets[k].weight,limit:s?.limit,t:v?.t15,stop:v?.service.feet,
            type:e?e.kind:`${sets[k].cars} cars`}
    }).filter(r=>(rosterMode==="All"||r.cls===rosterMode)&&search.trim().toLowerCase().split(/\s+/).every(word=>r.text.includes(word)))
    const field={"Weight":"weight","Speed ceiling":"limit","Time to 15 mph":"t","Service stop":"stop"}[order]
    rows.sort((a,b)=>{
        if(order==="Name") return a.name.localeCompare(b.name)
        if(field) {
            const comp=(b[field]??-1)-(a[field]??-1)
            if(comp) return comp
        }
        return a.k.localeCompare(b.k)
    })
    $("resultCount").textContent=`${rows.length} of ${ids.length+setIDs.length} entries`
    $("equipment").innerHTML=rows.length?table(["Stock","Board entry","Class / set","Weight, lb","Ceiling, mph","0–15 mph, s","Service, ft"],rows.map(r=>[
        tag(r.k),`<button data-choose="${r.k}" class="rowLink">${safe(r.name)}</button>`,safe(r.type),n(r.weight),n(r.limit),n(r.t,1),n(r.stop,1)])):`<p class="notice">No matching entries. Try a different number or class.</p>`
}
function studio() {
    const group=(label,items)=>items.length?`<h2>${safe(label)}</h2><div class="photos">${items.map(k=>shot(k)).join("")}</div>`:""
    const e=engines[id]
    const selected=photos.filter(k=>k!==e.photo && !engines[k] && gallery[k][0]===e.kind)
    if(e.photo) selected.unshift(e.photo)
    const remaining=photos.filter(k=>!selected.includes(k))
    return lead("Studio views","Locomotives and rolling stock","Open a view for the full image. Use the arrow keys to move through the collection. Select an underlined name to see the driving results.")+
        group(family(e)[0],selected)+group("Other details",remaining.filter(k=>!engines[k]))+
        group("Other locomotives",unitOrder.filter(k=>remaining.includes(k)))
}
function lightbox(k) {
    photoIndex=album.indexOf(k)
    $("full").src=pictures[k]
    $("full").alt=gallery[k][1]
    $("caption").textContent=gallery[k][1]+" · "+gallery[k][2]
    if(!$("lightbox").open) $("lightbox").showModal()
}
function browse(step) {lightbox(album[(photoIndex+album.length+step)%album.length])}
$("backImage").onclick=()=>browse(-1)
$("nextImage").onclick=()=>browse(1)
$("lightbox").querySelector(".close").onclick=()=>$("lightbox").close()
$("lightbox").onkeydown=ev=>{
    if(ev.key==="ArrowLeft"||ev.key==="ArrowRight") {
        ev.preventDefault()
        browse(ev.key==="ArrowLeft"?-1:1)
    }
}

const pages={engine:overview,loads,line:route,motion,roster,gallery:studio}
function draw() {
    const e=engines[id]
    const brand=family(e)[0]
    $("engine").value=id
    $("crumb").textContent=`Stock ${tag(id)}   /   ${category(e)}   /   ${brand}`
    document.title=`${e.name} · Rail Drive fleet review`
    for(const el of document.querySelectorAll("nav button")) {
        if(el.dataset.page===page) el.setAttribute("aria-current","page")
        else el.removeAttribute("aria-current")
    }
    grid.innerHTML=pages[page](e)
    // Use the same data URI for thumbnails and the large image. Keep
    // image bytes out of the HTML parser when switching engines.
    const visible=[...grid.querySelectorAll("[data-photo]")]
    const active=visible.map(button=>button.dataset.photo)
    album=active.concat(photos.filter(key=>!active.includes(key)))
    for(const button of visible) button.querySelector("img").src=pictures[button.dataset.photo]
    if($("levels")) levelPanel(e)
    if($("comp")) loadPanel(e)
    if($("plot")) lineChart(e)
    if($("equipment")) list()
}
function go(target=page,k=id,scroll=true) {
    id=k
    page=target
    history.replaceState(null,"",`#${tag(k)}/${target}/${tag(consist)}`)
    draw()
    if(scroll) window.scrollTo({top:0,behavior:"instant"})
}
function select(k) {
    go(page==="roster"?"engine":page,k)
}
function step(delta) {
    const i=unitOrder.indexOf(id)
    select(unitOrder[(i+delta+unitOrder.length)%unitOrder.length])
}
$("prev").onclick=()=>step(-1)
$("next").onclick=()=>step(1)
$("engine").onchange=ev=>select(ev.target.value)
document.querySelector("nav").onclick=ev=>{
    if(ev.target.dataset.page) go(ev.target.dataset.page)
}
grid.addEventListener("click",ev=>{
    const hit=ev.target.closest("button")
    if(!hit) return
    const d=hit.dataset
    if(d.go) go(d.go,d.unit||id)
    if(d.photo) lightbox(d.photo)
    if(d.choose) {
        if(sets[d.choose]) {
            consist=d.choose
            go("loads",engines[id].tow?.helper||id)
        } else go("engine",d.choose)
    }
    if(d.mode) {
        loadMode=d.mode
        for(const el of grid.querySelectorAll("[data-mode]")) el.setAttribute("aria-pressed",el.dataset.mode===loadMode)
        levelPanel(engines[id])
    }
    if(d.leg) {
        leg=d.leg
        draw()
        grid.querySelector(`[data-leg="${leg}"]`).focus({preventScroll:true})
    }
    if(d.set) {
        consist=d.set
        go("loads")
    }
})
grid.addEventListener("change",ev=>{
    const t=ev.target
    if(t.id==="cars") {
        consist=t.value
        history.replaceState(null,"",`#${tag(id)}/${page}/${tag(consist)}`)
        loadPanel(engines[id])
    }
    if(t.id==="metric") {
        metric=+t.value
        lineChart(engines[id])
    }
    if(t.id==="order") {order=t.value; list()}
    if(t.id==="filter") {rosterMode=t.value; list()}
})
grid.addEventListener("input",ev=>{
    if(ev.target.id==="search") {search=ev.target.value; list()}
})
function readHash() {
    const [num,section,car]=location.hash.slice(1).split("/")
    if(Object.hasOwn(engines,"stock-"+num)) id="stock-"+num
    if(Object.hasOwn(pages,section)) page=section
    if(Object.hasOwn(sets,"stock-"+car)) consist="stock-"+car
    draw()
}
window.addEventListener("hashchange",readHash)
readHash()
