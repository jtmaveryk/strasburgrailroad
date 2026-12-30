-- Run once in edit mode before the wheel and coupler layout pass.
local storage=game.ServerStorage
local stock=storage.RailroadStock
local assets=game:GetService("AssetService")
local parts={}
local records=game.HttpService:JSONDecode([==[{"Disc":{"name":"Strasburg Railroad No 90 Tender Wheel","id":"rbxassetid://129680880941420&version=1","centers":[[-3.4187846183776855,-0.1414460688829422,3.832463026046753],[3.145598888397217,-0.14144639670848846,3.8323419094085693],[-3.418811321258545,-0.1414460688829422,-3.7747857570648193],[3.1456313133239746,-0.14144639670848846,-3.774906873703003]],"faces":188,"group":445190},"Tender":{"name":"Strasburg Railroad No 90 Tender Truck Frame","id":"rbxassetid://137217912606004&version=1","centers":[[-3.4187846183776855,-0.1414460688829422,3.832463026046753],[3.145598888397217,-0.14144639670848846,3.8323419094085693],[-3.418811321258545,-0.1414460688829422,-3.7747857570648193],[3.1456313133239746,-0.14144639670848846,-3.774906873703003]],"faces":7660,"group":445190},"BodyB":{"name":"Strasburg Railroad Cinder Catcher Carbody B","id":"rbxassetid://87125155285049&version=1","centers":[[3.1627004146575928,0.095489501953125,-3.068817138671875],[3.1636927127838135,0.106414794921875,4.731964111328125]],"faces":4942,"group":445190},"BodyA":{"name":"Strasburg Railroad Cinder Catcher Carbody A","id":"rbxassetid://78490440478720&version=1","centers":[[-1.35308837890625,-2.7693545818328857,0.11207199096679688],[6.44866943359375,-2.7683565616607666,0.10114669799804688]],"faces":5824,"group":445190},"Axle":{"name":"Strasburg Railroad Cinder Catcher Wheelset","id":"rbxassetid://91022727281724&version=1","centers":[[-1.35308837890625,-2.7693545818328857,0.11207199096679688],[6.44866943359375,-2.7683565616607666,0.10114669799804688]],"faces":1052,"group":445190}}]==])
for name,info in records do
	parts[name]=assets:CreateMeshPartAsync(Content.fromUri(info.id),{CollisionFidelity=Enum.CollisionFidelity.Box})
end
local trucks={
	["rbxassetid://70605879144240"]="rbxassetid://132596007068028&version=1",
	["rbxassetid://124320308528826"]="rbxassetid://96942220821012&version=1",
}
for id,uri in trucks do
	trucks[id]=assets:CreateMeshPartAsync(Content.fromUri(uri),{CollisionFidelity=Enum.CollisionFidelity.Box})
end
local function swap(obj,source,faces)
	local cf=obj.CFrame
	obj:ApplyMesh(source)
	obj.Size=source.MeshSize
	obj.CFrame=cf
	if faces then obj:SetAttribute("RailMeshFaces",faces) end
end
local regular=stock["90 (Engineer V2)"].Model.Tender.Connect.StaticCasting.Value
for _,model in stock:GetChildren() do
	local cinder=model.Name:find("Cinder Catcher")
	local guided=model:GetAttribute("RailDrive")
	local tender=model==storage.Rail90Button.Model.Value
	local list=model:GetDescendants()
	for _,o in list do
		if o:IsA("MeshPart") and trucks[o.MeshId] and (model.Name=="Hourly Coaches" or model.Name=="Half Hourly Coaches") then
			swap(o,trucks[o.MeshId],3072)
		elseif o:IsA("MeshPart") and ((cinder and o.Name:find("Lounge Car Body")) or (tender and o.Name=="90 Truck V2")) then
			local job=if tender then "Tender" elseif o.Name:find("Body 2") then "BodyB" else "BodyA"
			local wheel=if tender then "Disc" else "Axle"
			local truck=o.Parent
			local pivot=truck:GetPivot()
			swap(o,parts[job],records[job].faces)
			for _,offset in records[job].centers do
				local v=parts[wheel]:Clone()
				v.Name=if tender then "Tender Wheel" else "Coach Axle"
				v.Material=o.Material
				v.Color=o.Color
				v.Anchored=true
				v.CanCollide,v.CanQuery,v.CanTouch=false,false,false
				v.Massless=true
				local pos=o.CFrame*Vector3.new(table.unpack(offset))
				v.CFrame=CFrame.new(pos)*(if tender then o.CFrame.Rotation else CFrame.Angles(0,math.pi,0))
				v.Parent=truck
			end
			if not truck.PrimaryPart then truck.WorldPivot=pivot end
		end
	end
	if not guided and (cinder or model.Name=="Hourly Coaches" or model.Name=="Half Hourly Coaches") then
		for _,port in list do
			if port.Name~="Connect" or not port:IsA("BasePart") or port:FindFirstChild("StaticCasting") then continue end
			local v=regular:Clone()
			v:ClearAllChildren()
			v.Anchored=true
			v.Massless=true
			v.Size=Vector3.new(5,1.5,2)
			local dir=port.CFrame.ZVector*math.sign(port.Attachment.Position.Z)
			v.CFrame=CFrame.fromMatrix(port.Position-dir*1.6,dir,Vector3.yAxis)
			v.Parent=port.Parent
			local ref=Instance.new("ObjectValue")
			ref.Name="StaticCasting"
			ref.Value=v
			ref.Parent=port
		end
	end
end
for _,v in parts do v:Destroy() end
for _,v in trucks do v:Destroy() end
