-- Test a private clone in Edit. Include the new static plates in the Rail Drive weld checks.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local e=game.ServerStorage.RailroadStock["765"]
assert(e:GetAttribute("NKP765Plates")==1 and e:GetAttribute("RailDrive") and not game.ServerStorage.RailDriveRollback:FindFirstChild("765"))
local model=e:Clone()
local h=model["GUI Drive"]
local port=h.GOING.CFrame*h.Drive:GetAttribute("WhistlePort")
assert((port-h.Whistle.Position).Magnitude<.001)
local tip=port+h.GOING.CFrame:VectorToWorldSpace(Vector3.new(0,129,290).Unit)*(1.6*6.4*12/56)
assert((tip-h["Whistle Emitter"].Position).Magnitude<.25)
assert(model.NKP_Nathan.TextureID==model.NKP_Lining.TextureID and model.NKP_Plates.TextureID~="")
local m=game:GetService("AssetService"):CreateEditableMeshAsync(model.NKP_Plates.MeshContent)
local counts={0,0,0,0,0}
local plates=model.NKP_Plates
for _,id in m:GetVertices() do
 local p=plates.CFrame*(m:GetPosition(id)*plates.Size/plates.MeshSize)+Vector3.new(600,0,23.34495)
 assert(math.abs(p.X+28.061)<1.03 and math.abs(p.Z)>4.95)
 local idx=if p.Z>0 then (if p.Y>16.3 then 1 elseif p.Y<15.19 then 3 else 2) else (if p.Y>16.3 then 4 else 5)
 assert(p.Z>0 or p.Y>15.19)
 counts[idx]+=1
end
m:Destroy()
for _,count in counts do assert(count>100) end
local d=require(game.ServerScriptService.RailDrive90).new(model,h.Drive,h.GOING)
for _,n in {"Boiler","RightLines","Nathan","Plates"} do
 local p=model["NKP_"..n]
 assert(p:FindFirstChildOfClass("WeldConstraint").Part0==model.RailEngine and not p.CanCollide,n)
end
for _,speed in {-10,10} do
 for i=1,40 do assert(d:move(speed,speed,.1)) end
 assert(d:move(0,0,.1))
end
assert(math.abs(d.distance)<.01)
model:Destroy()
return "765 three engineer and two fireman plates, whistle port, jet, four welds and bidirectional motion passed"
