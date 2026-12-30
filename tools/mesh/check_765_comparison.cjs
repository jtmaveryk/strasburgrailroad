// Exercise the local viewer without using an open browser profile.
// Requires the Playwright package and an installed Chromium browser.
const fs=require("node:fs");
const path=require("node:path");
const {pathToFileURL}=require("node:url");
const {chromium}=require("playwright");
const assert=require("node:assert/strict");
(async()=>{
 const dest=path.resolve(process.argv[2]);
 const local=path.resolve(__dirname,"../../previews/765-detail/index.html");
 const offline=path.resolve(__dirname,"../../previews/NKP765-detail.html");
 const dry=process.argv.includes("--layout");
 const browser=await chromium.launch({headless:true,channel:"chrome"});
 try{
  const layouts=[[1520,961],[1048,790],[768,1064],[375,814],[320,702]];
  for(const [i,[width,height]] of layouts.entries()){
   const page=await browser.newPage({viewport:{width,height},deviceScaleFactor:1,hasTouch:width<500,acceptDownloads:true});
   page.setDefaultTimeout(5200);
   const failures=[];
   page.on("pageerror",err=>failures.push(String(err)));
   page.on("request",r=>{if(!r.url().match(/^(data:|file:|blob:)/))failures.push(r.url().slice(0,160))});
   let doc=i%2 ? local : offline;
   if(dry) {
    const stub=fs.readFileSync(path.join(dest,"pre_hero.jpg")).toString("base64");
    const next=fs.readFileSync(path.join(dest,"d_hero.jpg")).toString("base64");
    const scaffold=fs.readFileSync(local,"utf8").replace("const data=null;",'const slides=["data:image/jpeg;base64,'+stub+'","data:image/jpeg;base64,'+next+'"];const data=new Proxy({},{get:(a,k)=>slides[Number(k.endsWith("-after"))]});');
    doc=path.join(dest,"layout.html");fs.writeFileSync(doc,scaffold);
   }
   const url=pathToFileURL(doc).href;
   const wait=async()=>{
    await page.waitForSelector('#frame[aria-busy="false"] img',{timeout:12000});
    assert.equal(await page.locator("#message").isVisible(),false);
    const aligned=await page.evaluate(()=>{
     const a=document.querySelector("#frame>img"), b=document.querySelector("#left>img");
     const r=a.getBoundingClientRect(),s=b.getBoundingClientRect();
     return [r.width-s.width,r.height-s.height,r.top-s.top,r.left-s.left,a.naturalWidth,b.naturalHeight]
    });
    assert.deepEqual(aligned,[0,0,0,0,1296,764]);
   };
   await page.goto(url,{waitUntil:"load"});
   await wait();
   const count=await page.locator("#list button").count();
   assert(count>40);
   await page.screenshot({path:path.join(dest,"check-"+width+".png"),fullPage:true});
   const overflow=await page.evaluate(()=>document.documentElement.scrollWidth-innerWidth);
   assert(overflow<=1,"Overflow at "+width+" = "+overflow);
   await page.click("#revised");
   assert.equal(await page.inputValue("#divider"),"0");
   await page.click("#original");assert.equal(await page.inputValue("#divider"),"100");
   await page.click("#split");assert.equal(await page.inputValue("#divider"),"50");
   await page.click("#zoom");await wait();
   const stage=await page.locator("#stage").boundingBox();
   await page.mouse.move(stage.x+stage.width/2,stage.y+stage.height*.5);
   await page.mouse.down();
   await page.mouse.move(stage.x+stage.width*.325,stage.y+stage.height*.57,{steps:5});
   await page.mouse.up();
   let p=Number(await page.inputValue("#divider"));
   assert(Math.abs(p-32.5)<.6, "Drag "+p);
   await page.keyboard.press("ArrowRight");assert(Math.abs(Number(await page.inputValue("#divider"))-p-1)<.11);
   const saved=await page.inputValue("#divider");
   const x=stage.x+stage.width*.51, y=stage.y+stage.height*.53;
   await page.keyboard.down("Shift");
   await page.mouse.move(x,y);
   await page.mouse.down();
   await page.mouse.move(x+stage.width*.14,y-stage.height*.09,{steps:6});
   await page.mouse.up();
   await page.keyboard.up("Shift");
   await wait();
   assert.equal(await page.inputValue("#divider"),saved);
   const focus=await page.locator("#stage").evaluate(el=>el.style.getPropertyValue("--focus").split(" ").map(parseFloat));
   assert(focus[0]>35 && focus[0]<37 && focus[1]>57 && focus[1]<61, "Pan "+focus);
   await page.click("#next");await wait();
   await page.click("#prev");await wait();
   await page.selectOption("#filter",{label:await page.locator("#filter option").last().textContent()});
   await wait();
   if(await page.isVisible("#pick")) await page.selectOption("#pick","reservoir"); else await page.click("#view-reservoir");
   await wait();
   await page.click("#raw");await wait();
   if(!dry){
    for(const [link,label] of [["#getOld","before"],["#getNew","after"]]){
     const original=path.join(path.dirname(local),"reservoir-"+label+".jpg");
     if(doc===local){
      const [viewer]=await Promise.all([page.context().waitForEvent("page"),page.click(link)]);
      await viewer.waitForLoadState();
      assert.equal(viewer.url(),pathToFileURL(original).href);
      assert.equal(await viewer.locator("img").evaluate(img=>img.naturalWidth),1296);
      await viewer.close();
      await page.bringToFront();
      assert(page.url().endsWith("#reservoir"));
     }else{
      const [dl]=await Promise.all([page.waitForEvent("download"),page.click(link)]);
      assert.equal(dl.suggestedFilename(),"765-reservoir-"+label+".jpg");
      const jpg=await dl.path();
      assert(fs.readFileSync(jpg).equals(fs.readFileSync(original)));
     }
    }
   }
   assert.deepEqual(failures,[]);
   await page.click("#info summary");
   assert(await page.isVisible("#info a[href='#fireplace']"));
   await page.click("#info a[href='#fireplace']");await wait();
   assert.equal(await page.inputValue("#pick"),"fireplace");
   assert.equal(await page.inputValue("#filter"),"");
   assert(page.url().endsWith("#fireplace"));
   await page.keyboard.press("BracketRight");await wait();
   assert.equal(await page.inputValue("#pick"),"firingview");
   if(width<500){
    await page.tap("#split");
    const box=await page.locator("#stage").boundingBox();
    const cx=box.x+box.width*.5, cy=box.y+box.height*.45;
    await page.touchscreen.tap(cx,cy);
    await page.touchscreen.tap(cx,cy);
    assert.equal(await page.textContent("#zoom"),"2×");
    const session=await page.context().newCDPSession(page);
    const touch=(type,x,y)=>session.send("Input.dispatchTouchEvent",{type,touchPoints:type==="touchEnd"?[]:[{x,y}]});
    const start=Number(await page.inputValue("#divider"));
    const from=box.x+box.width*start/100;
    await touch("touchStart",from,cy);
    await touch("touchMove",(from+cx+box.width*.17)*.5,cy);
    await touch("touchMove",cx+box.width*.17,cy);
    await page.waitForFunction(()=>Math.abs(document.querySelector("#divider").valueAsNumber-67)<.25);
    await touch("touchEnd");
    await session.detach();
    assert(Math.abs(Number(await page.inputValue("#divider"))-67)<.25);
    await wait();
   }
   if(i===0){
    await page.click("#full");
    await page.waitForFunction(()=>document.fullscreenElement===document.getElementById("viewer"));
    await wait();
    await page.click("#full");
    await page.waitForFunction(()=>!document.fullscreenElement);
   }
   if(i==0&&!dry){
    const n=await page.evaluate(async()=>{
     let verified=0;
     for(const {id} of photos){
      for(const label of ["before","after"]){
       const im=await loadImage(id,label,id);
       if(im.naturalWidth===1296 && im.naturalHeight===764) verified++;
      }
     }
     return verified;
    });
    assert.equal(n,2*count);
   }
   assert.deepEqual(failures,[]);
   console.log(width+"px "+count+" pairs. Overflow "+overflow+", drag "+p+"%"+(width<500?", touch passed":""));
   await page.close();
  }
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
