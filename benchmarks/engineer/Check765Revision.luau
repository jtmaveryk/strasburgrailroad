-- Studio Edit, following Refine765. Check alignment against the authored stock.
local ss=game.ServerStorage
local model=ss.RailroadStock["765"]
local assembly=model["GUI Drive"]
local guide=assembly["Whistle Emitter"]
local jet=guide.ParticleEmitter
local axis=model.AHandle.CFrame:VectorToObjectSpace(guide.CFrame.LookVector)
assert(axis.X<-.90 and axis.Y>.39 and axis.Y<.42 and math.abs(axis.Z)<.01)
assert(jet.EmissionDirection==Enum.NormalId.Front and not jet.Enabled)
assert(model:GetAttribute("BerkshireRevision")==2 and ss.BerkshireV2Button.Model.Value==model)
assert(model["765 Number Board"]["Gold Leaf"].Texture:find("73980356813064",1,true))
assert(model.NKP_Lamps.MeshId:find("134137732915686",1,true))
assert(model.Tender.Delete:GetAttribute("DeleteLevels")==2 and model.Tender.Delete:FindFirstChildOfClass("ClickDetector"))
local cf,size=model:GetBoundingBox()
for _,prefix in {"StockPreview","StockSpawn"} do
	assert((model:GetAttribute(prefix.."Size")-size).Magnitude<.001)
	assert(((model:GetPivot()*model:GetAttribute(prefix.."Frame")).Position-cf.Position).Magnitude<.001)
end
for _,name in {"Driver0","Driver1","Driver2","Driver3","Lead","Trail0","Trail1"} do
	local part=model:FindFirstChild("NKP_"..name,true)
	assert(part.RenderFidelity==Enum.RenderFidelity.Precise)
end
for i,side in {"Left","Right"} do
	local joint=model.AHandle[side.."Sash"]
	local frame=model[side.." Rear Window"]
	assert(joint.Part1==frame.AHandle and joint.Part0==model.AHandle)
	assert(frame.Sash.Massless and not frame.Sash.CanCollide and frame.AHandle.CanQuery)
	assert(joint:GetAttribute("Travel")>3 and frame.AHandle:FindFirstChildOfClass("ClickDetector"))
	local bearing=model["Tender truck "..i].AHandle.Bolster
	assert(bearing:IsA("UniversalConstraint"))
	assert((bearing.Attachment0.WorldPosition-bearing.Attachment1.WorldPosition).Magnitude<.001)
	assert(math.abs(bearing.Attachment0.WorldSecondaryAxis:Dot(bearing.Attachment1.WorldSecondaryAxis))<.001)
	local suffix=side:sub(1,1)
	local hose=model.AHandle["WaterOut"..suffix]
	local inlet=model.AHandle["WaterIn"..suffix]
	assert((hose.C0.Position+hose:GetAttribute("ToBend")-inlet.C0.Position-inlet:GetAttribute("ToBend")).Magnitude<.001)
	assert((model.Tender.AHandle.CFrame*hose:GetAttribute("Socket")-model.AHandle.CFrame*hose.C0.Position).Magnitude<.001)
end
return "765 revision 2 OK"
