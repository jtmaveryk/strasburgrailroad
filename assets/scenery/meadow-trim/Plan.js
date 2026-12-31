const fs=require('fs')
const grid=require('./Full')
const {base,show}=require('./Survey')
const {W,H,map,mat}=grid
const zones=require('./Regions.json')
const changed=new Uint8Array(W*H)
const n={}
for (const [x,z,nx,nz,k,lo,hi] of zones) {
 for(let j=0;j<nz;j++)for(let i=0;i<nx;i++){
  let u=(x-grid.L)/4+i,v=(z-grid.B)/4+j
  if(u>=W)continue
  let pos=v*W+u
  if(map[pos]||changed[pos])throw Error("overlap "+JSON.stringify([x,z,k]))
  changed[pos]=k
  if(mat[pos]>0){n[k]=(n[k]||0)+1}
 }
}
console.log(n)
show('Plan',(i,g)=>changed[i]&&mat[i]>0?0xf94a65:base(i,g))
