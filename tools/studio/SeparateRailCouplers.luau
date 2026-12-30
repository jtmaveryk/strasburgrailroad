-- Apply to server-only Rail Drive templates after installing the engine and coaches.
-- Keep the physics templates and their original mesh assets intact.
local storage=game.ServerStorage
local A=game:GetService("AssetService")
local variants={
	["rbxassetid://95582722899750"]={uri="rbxassetid://138115447314502&version=1",faces=7928},
	["rbxassetid://70605879144240"]={uri="rbxassetid://132596007068028&version=1",faces=3072},
	["rbxassetid://85103320701825"]={uri="rbxassetid://129932220340818&version=1",faces=7046},
	["rbxassetid://124320308528826"]={uri="rbxassetid://96942220821012&version=1",faces=3072},
}
local changes,castings={},{}
for _,model in storage.RailroadStock:GetChildren() do
	if not model:GetAttribute("RailDrive") then continue end
	for _,part in model:GetDescendants() do
		if part:IsA("MeshPart") and variants[part.MeshId] then
			local info=variants[part.MeshId]
			if not info.ready then
				info.ready=A:CreateMeshPartAsync(Content.fromUri(info.uri),{
					CollisionFidelity=part.CollisionFidelity,RenderFidelity=part.RenderFidelity})
			end
			table.insert(changes,{part,info})
		elseif part:IsA("ObjectValue") and part.Name=="StaticCasting" and part.Value then
			assert(part.Value:IsDescendantOf(model) and not part.Value.CanCollide)
			table.insert(castings,part.Value)
		end
	end
end
for _,pair in changes do
	local part,info=pair[1],pair[2]
	local cf=part.CFrame
	local truck=part.Parent
	local pivot=if truck:IsA("Model") and truck.Name=="Truck" and not truck.PrimaryPart then truck:GetPivot() else nil
	part:ApplyMesh(info.ready)
	part.Size=info.ready.MeshSize
	part.CFrame=cf
	part:SetAttribute("RailMeshFaces",info.faces)
	if pivot then truck.WorldPivot=pivot end
end
for _,casting in castings do
	casting.Transparency=1
	casting.CanQuery=false
end
for _,info in variants do if info.ready then info.ready:Destroy() end end
