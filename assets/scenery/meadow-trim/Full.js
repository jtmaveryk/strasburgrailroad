const {grid:g,base,show}=require('./Survey')
let {map,W,N,mat,L,B,X,Z,band}=g
const survey=require('./Global.json')
let coarse=new Uint8Array(1173*504);let ix=0
for(let code of survey){coarse.fill(code%64,ix,ix+(code>>6));ix+=code>>6}
for(let z=0;z<3024;z++)for(let x=0;x<7040;x++){let i=z*W+x;if(!band[i]&&!map[i])mat[i]=coarse[Math.min(1172,Math.floor(x/6))+Math.floor(z/6)*1173]}
if(require.main===module)show("Full",base)
module.exports=g
