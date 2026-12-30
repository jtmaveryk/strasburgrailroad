// Offline gallery interaction tests. Read JPEG frame sizes from the captured files.
"use strict";
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const folder = path.resolve(__dirname, "../../performance/mesh/visuals");
const source = fs.readFileSync(path.join(folder, "index.html"), "utf8");
const ids = [...source.matchAll(/\bid="([^"]+)"/g)].map(m => m[1]);
const nodes = new Map();
function widget() {
    return {
        children: [], style: {setProperty(k,v){this[k] = v;}},
        setAttribute(k,v){this[k] = String(v);},
        addEventListener(k,fn){this[k] = fn;},
        replaceChildren(...kids){this.children = kids;},
    };
}
for (const id of ids) {
    assert(!nodes.has(id), "Duplicate " + id);
    nodes.set(id, widget());
}
const get = id => { assert(nodes.has(id), "Missing " + id); return nodes.get(id); };
const view = get("view");
view.options = [...source.matchAll(/<option value="([a-z0-9-]+)">([^<]+)<\/option>/g)]
    .map(([,value,textContent]) => ({value, textContent}));
const requests = [];
function Image(){
    const img = widget();
    Object.defineProperty(img, "src", {set(file){
        assert.match(file, /^[a-z0-9-]+-(before|after)\.jpg$/);
        const b = fs.readFileSync(path.join(folder,file));
        assert.equal(b.readUInt16BE(0), 0xffd8);
        for (let i = 2; i + 9 < b.length && b[i] === 255; ) {
            const marker = b[i+1], len = b.readUInt16BE(i+2);
            if (marker >= 192 && marker <= 195) {
                img.naturalHeight = b.readUInt16BE(i+5);
                img.naturalWidth = b.readUInt16BE(i+7);
                break;
            }
            assert(len >= 2 && marker !== 218);
            i += 2 + len;
        }
        assert(img.naturalWidth >= 700 && img.naturalHeight > 350, file);
        img.file = file;
        requests.push(img);
    }});
    return img;
}
const document = {documentElement:widget(), getElementById:get};
const js = source.match(/<script>([\s\S]*?)<\/script>/)[1];
vm.runInNewContext(js,{document,Image},{timeout:2000});
async function complete(i=0,missing=false){
    const [before, after] = requests.splice(i,2);
    assert.equal(before.naturalWidth, after.naturalWidth);
    assert.equal(before.naturalHeight, after.naturalHeight);
    after.onload();
    if(missing)before.onerror();else before.onload();
    await new Promise(resolve=>setImmediate(resolve));
}
function verify(i){
    assert.equal(get("stage")["aria-busy"],"false");
    assert.equal(get("warning").hidden,true);
    assert.equal(view.selectedIndex,i);
    assert.equal(get("subject").textContent,view.options[i].textContent);
    assert.deepEqual(get("layers").children.map(x=>x.file),
        ["before","after"].map(k=>view.options[i].value+"-"+k+".jpg"));
}
(async()=>{
    assert.equal(view.options.length,14);
    for (let i=0; i<view.options.length; i++) {
        await complete();
        verify(i);
        const slider=get("divider");
        slider.valueAsNumber=33;
        slider.input();
        assert.equal(get("comparison").style["--share"],"33%");
        get("converted").click();
        assert.equal(slider.value,0);
        get("original").click();
        assert.equal(slider.value,100);
        get("split").click();
        assert.equal(slider.value,33);
        get("next").click();
    }
    await complete();
    verify(0);
    get("prev").click();
    await complete();
    verify(view.options.length-1);
    view.selectedIndex=1;
    view.change();
    get("next").click();
    await complete(2);
    await complete();
    verify(2);
    get("prev").click();
    await complete(0,true);
    assert(get("divider").disabled && !get("warning").hidden);
    get("next").click();
    await complete();
    verify(2);
    assert(!get("divider").disabled && !requests.length);
    console.log("Checked all 14 gallery pairs, slider, wraparound, late and missing images in a simulated DOM.");
})().catch(error=>{console.error(error);process.exitCode=1;});
