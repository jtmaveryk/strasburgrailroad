local out={}
local t=game.ServerStorage.RailroadStock["Half Hourly Coaches"]
for _,m in t:GetChildren() do if m:IsA("Model") then 
local row={height=0,z=0,n=0,diameter=0,x=0}
for _,w in m:GetDescendants() do if w:IsA("BasePart") and w.Name=="Wheel Collide" then row.n+=1 row.x+=w.Position.X row.z+=w.Position.Z row.height+=w.Position.Y row.diameter+=w.Size.Y end end
for _,k in {"x","z","height","diameter"} do row[k]/=row.n end
local rays={} for _,dz in {15.83,22.48} do local hit=workspace:Raycast(Vector3.new(row.x,2.25,dz),Vector3.new(0,-4,0)) if hit then table.insert(rays,{hit.Instance.Name,hit.Position.Y,hit.Instance.Position.Z}) end end
row.rails=rays
out[m.Name]=row
end end
return game.HttpService:JSONEncode(out)
