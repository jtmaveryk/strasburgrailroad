const fs=require("fs"),zlib=require('zlib')
const makeGrid = (all,dist=36)=>{
const W=7040,H=3024,L=-23040,B=-2880,N=W*H,map=new Uint8Array(N)
const X=x=>L+4*x+2, Z=z=>B+z*4+2
let cover=0
for(let [g,k,area,neg,n,l] of all){
 let rows={}
 for(let i=0;i<l.length;i+=6){
 let [x,a,h,u,b]=l.slice(i,i+5).map(v=>v/10)
 if(x!==u){if(a!==b)throw Error("slope");continue}
 let xi=Math.round((x-L)/4)
 for(let j=Math.round((Math.min(a,b)-B)/4);j<Math.round((Math.max(a,b)-B)/4);j++)(rows[j]??=[]).push(xi)
 }
 for(let [z,row] of Object.entries(rows)){row.sort((a,b)=>a-b);if(row.length%2)throw Error("odd")
 for(let i=0;i<row.length;i+=2){let p=z*W;map.fill(1,p+row[i],p+row[i+1]);cover+=row[i+1]-row[i]}}
}
let hor=new Uint8Array(N),band=new Uint8Array(N)
for(let z=0;z<H;z++){let off=z*W,c=0;for(let x=-dist;x<W;x++){
 if(x+dist<W)c+=map[off+x+dist];if(x>dist)c-=map[off+x-dist-1];if(x>=0&&c>0)hor[off+x]=1
}}
let count=new Uint16Array(W),runs=[],batch=[],sum=0,total=0
for(let z=-dist;z<H;z++){let start=-1
 for(let x=0;x<W;x++){
 let p=z*W+x;if(z+dist<H)count[x]+=hor[p+W*dist];if(z>dist)count[x]-=hor[p-W*(dist+1)];if(z<0)continue
 if(!map[p]&&count[x]>0){if(start<0)start=x;band[p]=1}
 else if(start>=0){batch.push([X(start),Z(z),x-start]);sum+=x-start;total+=x-start;start=-1}
 }
 if(sum>145000||batch.length>=4000){runs.push(batch);sum=0;batch=[]}
}
if(batch.length)runs.push(batch)
return {W,H,L,B,N,map,band,runs,cover,total,X,Z}
}
const grid=((a=require('./RayScan.json'))=>{
let obj=makeGrid(require('./MeshEdges.json')), {W,H,N,L,B,X,Z,map,band,runs}=obj;
const mat=new Uint8Array(N);mat.fill(255);
for(let b=0;b<a.length;b++){let [codes,info,n]=a[b];let ix=0,left=0,id=0,count=0;
for(let [x,z,len] of runs[b]){let p=(z-B-2)/4*W+(x-L-2)/4;for(let i=0;i<len;i++){if(!left){let s=codes[ix++];left=s>>6;id=s%64}mat[p+i]=id;left--;count++}}if(ix!=codes.length||left!==0||count!==n)throw Error("bad length")}
let solid=Uint8Array.from(mat,v=>v>0&&v!==255?1:0),comp=new Int32Array(N),list=[null],q=new Int32Array(1800000)
for(let k=0;k<N;k++){if(!solid[k]||comp[k])continue;
let l=list.length,read=0,tail=0,minx=W,minz=H,maxx=0,maxz=0,air=0,wall=0,limit=0,types={};
q[tail++]=k;comp[k]=l
while(read<tail){let p=q[read++],x=p%W,z=p/W|0;minx=Math.min(minx,x);minz=Math.min(minz,z);maxx=Math.max(maxx,x);maxz=Math.max(maxz,z);types[mat[p]]=(types[mat[p]]||0)+1;
for(let f of [p-1,p+1,p-W,p+W]){if(comp[f])continue;if(map[f])wall++;else if(!band[f])limit++;else if(!solid[f])air++;else{comp[f]=l;q[tail++]=f}}
}
list.push({l,n:tail,x:X(minx),z:Z(minz),x2:X(maxx),z2:Z(maxz),air,wall,limit,types})
}
return {...obj,mat,solid,comp,list}
})()
function show(name,filter,zoom=4,x0=0,z0=0,x1=grid.W,z1=grid.H){
const {H,W}=grid
const w=Math.floor((x1-x0)/zoom),h=Math.floor((z1-z0)/zoom)
const a=Buffer.alloc(h*(1+w*3));for(let z=0;z<h;z++)for(let x=0;x<w;x++){
let color=filter((z0+z*zoom)*W+x0+x*zoom,grid);let k=(w*3+1)*z+1+x*3
a[k]=color>>16;a[k+1]=color>>8;a[k+2]=color
}
function pack(n){let d=Buffer.alloc(4);d.writeUInt32BE(n);return d}function chunk(name,t){let full=Buffer.concat([Buffer.from(name),t]);return Buffer.concat([pack(t.length),full,pack(zlib.crc32(full))])}
fs.writeFileSync(__dirname+'/'+name+'.png', Buffer.concat([Buffer.from("89504e470d0a1a0a","hex"),chunk("IHDR",Buffer.concat([pack(w),pack(h),Buffer.from([8,2,0,0,0])])),chunk("IDAT",zlib.deflateSync(a)),chunk("IEND",Buffer.alloc(0))]))
}
const palette={0:0x0e1523,2:0x97e754,6:0xef1598,10:0xffffff,12:0xd47030,14:0x936251,16:0xadadd8,20:0x5048ee,255:0x1c2b40}
const base=(i,g)=>g.map[i]?0x458789:palette[g.mat[i]]??0xeca800
if(require.main===module)show("Survey",base)
module.exports={grid,base,show}
