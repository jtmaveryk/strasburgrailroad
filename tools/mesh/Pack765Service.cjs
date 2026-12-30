const path=require('node:path'),fs=require('node:fs'),{chromium}=require('playwright'),{pathToFileURL}=require("node:url")
const edition=process.argv[2]||"service"
if(!["service","bell","flanks","cabpanels","layout","casing"].includes(edition))throw Error("Unknown 765 comparison")
const dir=path.resolve(__dirname,"../../previews/765-"+edition)
const files=fs.readdirSync(dir).filter(n=>n.endsWith('.jpg'))
const photos=Object.fromEntries(files.map(n=>[n.slice(0,-4),'data:image/jpeg;base64,'+fs.readFileSync(path.join(dir,n)).toString("base64")]))
const out=path.join(dir,'../NKP765-'+edition+'.html')
fs.writeFileSync(out,fs.readFileSync(path.join(dir,'index.html'),'utf8').replace('const photos={}',()=> 'const photos='+JSON.stringify(photos)))
async function measure([first,second]){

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
    return {anchors,aligned,nearby,mode,delta:Math.round(100*diff*5/(w*(h-58)))/100};
}

;(async()=>{
 const browser=await chromium.launch({headless:true,channel:'chrome'})
 try{
  const page=await browser.newPage()
  page.on('pageerror',e=>{console.log(e);process.exitCode=1})
  await page.goto(pathToFileURL(out).href)
  const buttons=page.locator('nav button')
  for(let i=0;i<await buttons.count();i++){
   await buttons.nth(i).click()
   const id=await page.evaluate(async()=>{await Promise.all([...document.images].map(im=>im.decode()));return location.hash.slice(1)})
   const result=await page.evaluate(measure,[photos[id+'Before'],photos[id+'After']])
   console.log(id,result.mode,result.aligned,result.anchors,result.delta)
   if(result.mode!=='0,0')process.exitCode=1
  }
  await page.setViewportSize({width:375,height:800})
  await page.locator('#split').focus()
  await page.keyboard.press("ArrowRight")
  if(!await page.evaluate(()=>document.body.scrollWidth===375&&document.querySelector('figure').style.getPropertyValue('--x')==='51%')) throw Error('mobile slider')
 } finally {await browser.close()}
})()
