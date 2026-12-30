-- Run in Studio edit mode on the stored stock, before binding spawned copies.
local stock=game.ServerStorage.RailroadStock
local scales={["4758068060"]=1,["6347409460"]=1,["6902430837"]=.43}
local assigned,ports,counts={},{},{}
for _,train in stock:GetChildren() do
	local heads,ends={},{}
	for _,obj in train:GetDescendants() do
		if obj:IsA("MeshPart") and scales[obj.MeshId:match("%d+")] then
			table.insert(heads,obj)
		elseif obj.Name=="Connect" and obj:IsA("BasePart") and obj:FindFirstChild("RopeConstraint") and obj:FindFirstChild("Attachment") then
			table.insert(ends,obj)
		end
	end
	for _,port in ends do
		local nearest,dist=nil,3.3
		for _,obj in heads do
			local d=(obj.Position-port.Position).Magnitude
			if d<dist then nearest,dist=obj,d end
		end
		if nearest then
			assert(not assigned[nearest],train.Name)
			assigned[nearest]=true
		end
		local id=nearest and nearest.MeshId:match("%d+") or "bare"
		counts[id]=(counts[id] or 0)+1
		table.insert(ports,{port,nearest,scales[id] or (if port.Size.X<1.2 then .43 else 1)})
	end
end
for _,entry in ports do
	local port,nearest,scale=table.unpack(entry,1,3)
	if nearest then
		local ref=port:FindFirstChild("StaticCasting") or Instance.new("ObjectValue")
		ref.Name="StaticCasting"
		ref.Value=nearest
		ref.Parent=port
	end
	if scale~=1 then port:SetAttribute("CastingScale",scale) end
	if not port:GetAttribute("StockCoupler") then
		for _,obj in port:GetChildren() do
			if obj:IsA("Script") and (obj.Source:find("onTouched") or obj.Source:find("onClicked")) then obj.Enabled=false end
		end
		port:SetAttribute("StockCoupler",true)
	end
	port.CanQuery=true
	local detector=port:FindFirstChildOfClass("ClickDetector")
	if detector then detector.MaxActivationDistance=math.max(12,detector.MaxActivationDistance) end
end
if not game.ReplicatedStorage:FindFirstChild("UncoupleStock") then
	local event=Instance.new("RemoteEvent")
	event.Name="UncoupleStock"
	event.Parent=game.ReplicatedStorage
end

-- Sync src/StockControls.luau and src/CouplerMotion.client.luau before running.
local client=game.StarterPlayer.StarterPlayerScripts.CouplerMotion
local assets=game:GetService("AssetService")
for name,data in {Head={108915446255113,Vector3.new(-.09,.033,2.345)},Knuckle={75530025042169,Vector3.new(.285,.0135,.195)}} do
	local current=client:FindFirstChild(name)
	-- Upgrade the original guard in place without touching custom meshes.
	if current and (name~="Head" or current.MeshId:match("%d+")~="72019305118625") then continue end
	local p=assets:CreateMeshPartAsync(Content.fromUri("rbxassetid://"..data[1]),{CollisionFidelity=Enum.CollisionFidelity.Box})
	if current then
		assert((current.MeshSize-p.MeshSize).Magnitude<.001 and (current:GetAttribute("Offset")-data[2]).Magnitude<.001)
		current:ApplyMesh(p)
		p:Destroy()
		continue
	end
	p.Name=name
	p.Color=Color3.new(1,1,1)
	p.Material=Enum.Material.Metal
	p.Anchored=true
	p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
	p:SetAttribute("Offset",data[2])
	p.Parent=client
end
