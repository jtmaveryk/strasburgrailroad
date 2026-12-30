assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local out={}
local function note(key,n) out[key]=(out[key] or 0)+(n or 1) end
do
local function rails(root,restricted)
	for _,part in root:GetDescendants() do
		if not part:IsA("MeshPart") or not part.Anchored then continue end
		if not ((part.Name=="MeshRail" and part.MeshId=="rbxassetid://622973432")
			or (part.Name=="Ties" and part.MeshId=="rbxassetid://869752370")) then continue end
		local top=part
		while top.Parent~=root do top=top.Parent end
		if restricted and top.Name~="Track" then continue end
		if part.RenderFidelity==Enum.RenderFidelity.Precise then
			part.RenderFidelity=Enum.RenderFidelity.Automatic
			note(root.Name.." "..part.Name)
		end
		-- Leave the running surface and switch logic alone.
		if part.Name=="Ties" and not part.CanCollide and part.CanTouch
			and not part:FindFirstChildWhichIsA("LuaSourceContainer") and not part:FindFirstChildWhichIsA("ClickDetector")
			and not part:FindFirstChildWhichIsA("TouchTransmitter") then
			part.CanTouch=false note("visualTies")
		end
	end
end
rails(workspace.Track,false)
rails(workspace["Cagney Track"],false)
rails(workspace.Scenery,true)
end

do
local foliage=workspace.Scenery
local function isTree(mesh)
	return mesh:IsA("MeshPart") and mesh.Anchored and mesh.Name=="MeshPart" and
		(mesh.MeshId=="rbxassetid://682945142" or mesh.MeshId=="rbxassetid://682946819")
end
for _,tree in foliage:GetChildren() do
	if not tree:IsA("Model") or tree.Name~="Model" then continue end
	local parts=tree:GetChildren()
	if #parts~=2 or not isTree(parts[1]) or not isTree(parts[2]) or parts[1].MeshId==parts[2].MeshId then continue end
	if tree:FindFirstChildWhichIsA("LuaSourceContainer",true) then continue end
	for _,p in parts do
		if p.RenderFidelity==Enum.RenderFidelity.Precise then
			p.RenderFidelity=Enum.RenderFidelity.Automatic
			note("treeLod")
		end
		if not p.CanCollide and p.CanTouch and not p:FindFirstChildWhichIsA("TouchTransmitter") then
			p.CanTouch=false note("treeNoTouch")
		end
		if p.MeshId=="rbxassetid://682945142" and not p.CanCollide and p.CollisionFidelity~=Enum.CollisionFidelity.Box and not p.CanQuery then
			p.CollisionFidelity=Enum.CollisionFidelity.Box note("treeBox")
		end
	end
	note("trees")
end
end

do
-- Restrict to individually identified non-rolling objects. Keep track and all interactions intact.
local allow={
	[workspace]={"Station Light","Sign Post","Wood Sign","Cone","Tri-Position","Gooseneck","Flag Pole",
		"Door","Fence Parking Lot Front","Plant","Guard Rail","Iron Fences","Roads","Switches","MeshRail","Ties","Turn Table"},
	[workspace.Scenery]={"Vehicle Shop","PicinicBench","AnimatedFlag","Tractor","Smooth top traler","Tree","Tree1","Extra Large Bush","Bush2","Bluebell Flower"},
	[workspace["Man Made Objects"]]={"Railroad Crossing Signal (w/Gate)","Signal","Door","FreightBuilding2","Scrap rail"}
}
local function tune(o)
	if not o:IsA("BasePart") or not o.Anchored then return end
	if (o:IsA("MeshPart") or o:IsA("PartOperation")) and o.RenderFidelity==Enum.RenderFidelity.Precise then
		o.RenderFidelity=Enum.RenderFidelity.Automatic
		note("decorLod")
	end
end
for root,groups in allow do
	for _,model in root:GetChildren() do
		if not table.find(groups,model.Name) then continue end
		if model.Name=="MeshRail" or model.Name=="Ties" then
			if not model:IsA("MeshPart") or (model.MeshId~="rbxassetid://622973432" and model.MeshId~="rbxassetid://869752370") then continue end
		end
		tune(model)
		for _,o in model:GetDescendants() do tune(o) end
	end
end
end

do
local function distanceLamp(l)
	if not l.Enabled or l:HasTag("RailDownlight") then return end
	l:SetAttribute("NearBrightness",l.Brightness)
	if l.Shadows then
		l:SetAttribute("NearShadows",true)
		l.Shadows=false
		note("dynamicShadow")
	end
	l:AddTag("RailDownlight")
	note("lights")
end
for _,root in workspace:GetChildren() do
	if root.Name=="Station Light" or root.Name=="Lights" then
		for _,o in root:GetDescendants() do if o:IsA("Light") then distanceLamp(o) end end
	end
end
for _,root in workspace.Scenery:GetChildren() do
	if root.Name=="Vehicle Shop" or root.Name=="Candle" then
		for _,o in root:GetDescendants() do if o:IsA("Light") then distanceLamp(o) end end
	end
end
end
return game.HttpService:JSONEncode(out)
