// Run with Node and a directory of raw pre_ID.jpg and post_ID.jpg Studio captures.
// Never resample, crop or recompress a pair. Both documents share the same viewer.
const fs = require("node:fs");
const path = require("node:path");
const assert = require("node:assert/strict");
const root = path.resolve(__dirname, "../../previews");
const folder = path.join(root, "765-detail");
const input = path.resolve(process.argv[2] || folder);
const standalone = path.join(root, "NKP765-detail.html");
const html = fs.readFileSync(path.join(folder, "index.html"), "utf8");
const groups = JSON.parse(html.match(/const groups=([\s\S]+?);\nconst data=null;/)[1]);
const cameras = JSON.parse(fs.readFileSync(path.join(folder, "cameras.json"), "utf8"));
const photos = groups.flatMap(([, rows])=>rows);
const identifiers = new Set();
const images = {};
function size(b) {
    assert.equal(b.readUInt16BE(), 0xffd8, "Expected a JPEG");
    let offset = 2;
    while (offset+9 < b.length) {
        const marker=b.readUInt16BE(offset), length=b.readUInt16BE(offset+2);
        if ([0xffc0,0xffc1,0xffc2].includes(marker)) return [b.readUInt16BE(offset+7),b.readUInt16BE(offset+5)];
        assert(length>1 && marker!==0xffda,"No image size");
        offset+=length+2;
    }
    throw Error("Incomplete capture");
}
for (const [id] of photos) {
    assert(/^[a-z0-9]+$/.test(id) && !identifiers.has(id),id);
    assert(cameras.views[id],id+" missing camera");
    identifiers.add(id);
    for (const [when,prefix] of [["before","pre_"],["after","post_"]]) {
        const key=id+"-"+when;
        const file=path.join(folder,key+".jpg");
        const b=fs.readFileSync(input===folder ? file : path.join(input,prefix+id+".jpg"));
        assert.deepEqual(size(b),cameras.frame,id+" "+when);
        if(input!==folder) fs.writeFileSync(file,b);
        images[key]="data:image/jpeg;base64,"+b.toString("base64");
    }
    assert.notEqual(images[id+"-before"],images[id+"-after"],id+" duplicate capture");
}
assert.equal(identifiers.size,Object.keys(cameras.views).length);
fs.writeFileSync(standalone,html.replace("const data=null;",()=>"const data="+JSON.stringify(images)+";"));
console.log(photos.length+" pairs, "+fs.statSync(standalone).size+" bytes");
