local function testJob(j)
 local removed={}
 for _,item in j.list do
  assert(item.p.Parent==j.g.group and (item.rigid or not j.entry.secure[item.p]))
  if not item.keep then table.insert(removed,item.p) end
 end
 local pr,err,mass
 if j.g.h then pr,err,mass=parkMass(j,removed,j.frame) if pr then pr:Destroy() end end
 local mesh,lo,hi=generate(j)
 local vals={j.asset,j.name,j.g.group.Name,j.triangles,#mesh:GetFaces(),#mesh:GetVertices(),#mesh:GetColors(),err or 0,mass or 0}
 local size=hi-lo
 assert(math.min(size.X,size.Y,size.Z)>=.001 and math.max(size.X,size.Y,size.Z)<2048)
 assert((mesh:GetSize()-size).Magnitude<.02 and (mesh:GetCenter()-(lo+hi)*.5).Magnitude<.02)
 mesh:Destroy()
 return vals
end
