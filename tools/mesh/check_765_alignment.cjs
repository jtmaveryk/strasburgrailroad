// Read-only check for same-camera Studio captures. Run with node, Playwright and Chrome.
// With no args, measures the original JPGs in previews/765-detail. Also accepts
// PATH PREFIX NAME... to compare pre_NAME.jpg and PREFIXNAME.jpg while staging.
const fs = require("node:fs");
const path = require("node:path");
const assert = require("node:assert/strict");
const { chromium } = require("playwright");
const base = path.resolve(__dirname, "../../previews/765-detail");
const folder = process.argv[2] || base;
const {views,fov} = JSON.parse(fs.readFileSync(path.join(base, "cameras.json")));
const names = process.argv.length > 4 ? process.argv.slice(4) : Object.keys(views);
const jpg = (id,after) => {
    const file = process.argv[2] ? (after ? process.argv[3] : "pre_")+id : id+(after ? "-after":"-before");
    return "data:image/jpeg;base64,"+fs.readFileSync(path.join(folder, file+".jpg")).toString("base64");
};
async function measure([first,second,camera,fov]){
    function measureBackhead(a,b,w,h,camera,fov){
        // The backhead fills the frame and was translated towards the pilot.
        // Project the measured front planes of its moving parts in the open pose.
        const {rotation,eye,lookAt}=camera;
        const sin=Math.sin(rotation),cos=Math.cos(rotation);
        const sub=(v,q)=>v.map((x,i)=>x-q[i]);
        const dot=(v,q)=>v.reduce((s,x,i)=>s+x*q[i],0);
        const norm=v=>v.map(x=>x/Math.hypot(...v));
        const cross=(v,q)=>[v[1]*q[2]-v[2]*q[1],v[2]*q[0]-v[0]*q[2],v[0]*q[1]-v[1]*q[0]];
        const dir=norm(sub(lookAt,eye)),right=norm(cross(dir,[0,1,0])),up=cross(right,dir);
        const f=h/2/Math.tan(fov*Math.PI/360);
        function project(x,y,z) {
            const d=sub([(75-x)*cos+z*sin,550+y,z*cos-(75-x)*sin],eye);
            const k=f/dot(d,dir);
            return [w/2+k*dot(d,right),h/2-k*dot(d,up)];
        }
        const landmarks=[[84.868,82.173,15.143,-.459,.152]];
        for(const side of [-1,1]){
            landmarks.push([83.902,81.207,13.729,1.149*side,.104],
                [83.902,81.207,14.040,.942*side,.104],
                [83.791,81.096,13.650,1.812*side,.084],
                [83.791,81.096,14.597,1.183*side,.084]);
        }
        function sample(frame,[u,v]){
            if(u<.5||u>=w-.5||v<.5||v>=h-.5)return NaN;
            const i=Math.floor(u-.5),j=Math.floor(v-.5),x=u-.5-i,y=v-.5-j;
            const p=i+j*w;
            return (1-y)*((1-x)*frame[p]+x*frame[p+1])+y*((1-x)*frame[p+w]+x*frame[p+w+1]);
        }
        // The first face is the lighter lever pin. All eight other faces are dark bolts.
        const contrast = landmarks.map(([x1,x2,y,z,r],i)=>{
            function fit(frame,x) {
                const at=(y0,z0)=>sample(frame,project(x,y0,z0));
                const inner=[],outer=[];
                for(let ang=0;ang<6.28;ang+=.24){
                    for (const frac of [.0,.3,.55,1.35,1.60,1.82]){
                        const y0=y+r*frac*Math.sin(ang),z0=z+r*frac*Math.cos(ang);
                        (frac<1?inner:outer).push(at(y0,z0));
                    }
                }
                const median=v=>{
                    const q=v.filter(Number.isFinite).sort((a,b)=>a-b);
                    return q[Math.floor(q.length/2)];
                };
                return Math.round((i===0?1:-1)*(median(inner)-median(outer)));
            }
            return [fit(a,x1),fit(b,x2)];
        });
        const hits=contrast.filter(([a,b])=>a>=9 && b>=9).length;
        return {shiftStuds:2.695,expected:landmarks.length,hits,contrast};
    }

    const w=1296,h=764;
    const ctx=document.createElement("canvas").getContext("2d",{willReadFrequently:true});
    ctx.canvas.width=w; ctx.canvas.height=h;
    async function read(src){
        const pic=new Image();
        pic.src=src; await pic.decode();
        if(pic.naturalWidth!==w||pic.naturalHeight!==h)throw Error("Capture dimensions changed");
        ctx.drawImage(pic,0,0);
        const rgba=ctx.getImageData(0,0,w,h).data;
        const luma=new Uint8Array(w*h);
        for(let i=0;i<luma.length;i++){
            luma[i]=(rgba[4*i]*3+rgba[4*i+1]*6+rgba[4*i+2])*.1;
        }
        return luma;
    }
    const a=await read(first),b=await read(second);
    let diff=0,anchors=0,aligned=0,nearby=0;
    const votes={};
    const offsets=[];
    const radius=4;
    for(let dy=-radius;dy<=radius;dy++)for(let dx=-radius;dx<=radius;dx++)offsets.push(dx+w*dy);
    const norm=new Float64Array(offsets.length);
    const patch=[];
    for(let dy=-6;dy<=6;dy+=2)for(let dx=-6;dx<=6;dx+=2)patch.push(dx+w*dy);
    for(let j=0;j<w*(h-58);j+=5)diff+=Math.abs(a[j]-b[j]);
    // Skip the Studio overlay and uniform patches. Match local structure despite changes in albedo.
    for(let y=17;y<h-74;y+=22)for(let x=17;x<w-17;x+=22){
        const i=x+y*w;
        let s=0,q=0;
        for(const d of patch){const u=a[i+d]; s+=u; q+=u*u}
        const n=patch.length;
        const spread=q-s*s/n;
        if(spread<n*56)continue;
        let win=0,best=-1;
        for(let j=0;j<offsets.length;j++){
            const p=i+offsets[j];
            let t=0,v=0,xy=0;
            for(const d of patch){
                const z=b[p+d];
                t+=z;v+=z*z;xy+=a[i+d]*z;
            }
            const spread2=v-t*t/n;
            const score=spread2<n*39||Math.abs(s-t)>n*41 ? 0 :
                (xy-s*t/n)/Math.sqrt(spread*spread2);
            norm[j]=score;
            if(score>best){best=score;win=j}
        }
        if(best<.943)continue;
        const y0=Math.round(offsets[win]/w),x0=offsets[win]-y0*w;
        let runner=-1;
        for(let j=0;j<offsets.length;j++){
            const dy=Math.round(offsets[j]/w),dx=offsets[j]-dy*w;
            if(Math.max(Math.abs(x0-dx),Math.abs(y0-dy))>1)
                runner=Math.max(runner,norm[j]);
        }
        if(best-runner<.045)continue;
        anchors++;
        if(!x0&&!y0)aligned++;
        if(Math.abs(x0)<=1&&Math.abs(y0)<=1)nearby++;
        const id=x0+","+y0;
        votes[id]=(votes[id]||0)+1;
    }
    const mode=Object.keys(votes).sort((x,y)=>votes[y]-votes[x])[0]||"none";
    const moving=camera ? measureBackhead(a,b,w,h,camera,fov) : undefined;
    return {anchors,aligned,nearby,mode,moving,delta:Math.round(100*diff*5/(w*(h-58)))/100};
}
(async()=>{
 const browser=await chromium.launch({headless:true,channel:"chrome"});
 try{
    const tab=await browser.newPage();
    const results={};
    for(const id of names){
        assert(/^[a-z0-9]+$/.test(id));
        const tight=id==="firingview"||id==="firingpan";
        const stats=await tab.evaluate(measure,[jpg(id,false),jpg(id,true),tight?views[id]:null,fov]);
        const {anchors,mode,nearby,delta}=stats;
        results[id]=stats;
        if(tight){
            const {hits,expected}=stats.moving;
            console.log(id+": "+hits+" of "+expected+" projected landmarks in both frames");
            // At most one upper bolt may be hidden by the open lever.
            assert(hits>=expected-1,id+" projection failed");
        }else if(mode!=="0,0"||anchors<8||nearby<anchors*.7||delta<.42) console.log("Inspect",id,stats);
    }
    const rows=Object.values(results);
    const sum=k=>rows.reduce((a,r)=>a+r[k],0);
    console.log(rows.length+" pairs. "+rows.filter(r=>r.mode==="0,0").length+" centered. "+sum("aligned")+" of "+sum("anchors")+" distinctive patches exactly aligned, "+sum("nearby")+" within one pixel.");
    if(!process.argv[2])fs.writeFileSync(path.join(base,"alignment.json"),JSON.stringify(results,null,2)+"\n");
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
