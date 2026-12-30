-- Studio. Return a detached library from archive/studio/6105/RailroadStock.rbxm.
-- Pass the deserialized RailroadStock folder, never the live templates.
-- All creation happens on copies. No archived scripts or constraints survive.
local function recover(archive)
	assert(game.PlaceId==5690559708 and game:GetService("RunService"):IsStudio())
	local stock=game.ServerStorage.RailroadStock
	assert(stock~=archive and #archive:GetChildren()==101 and #archive:GetDescendants()==164532)
	local function template(folder,id)
		for _,m in folder:GetChildren() do
			if m:GetAttribute("StockId")==id then return m end
		end
		error(id)
	end
	local function like(p,x,y,z)
		return (p.Size-Vector3.new(x,y,z)).Magnitude<.04
	end
	local function kept(p,parts)
		for _,o in parts do
			if o:IsA("BasePart") and o.Transparency<1 and p.ClassName==o.ClassName and p.Name==o.Name
				and (p.Size-o.Size).Magnitude<.04 and (p.Position-o.Position).Magnitude<.06 then return true end
		end
		return false
	end
	local library=Instance.new("Folder")
	library.Name="RailTruckParts"
	library:SetAttribute("SourceVersion",6105)
	local axle
	local function kit(i,meshId,count,size,whole)
		local id=string.format("stock-%03d",i)
		local old=template(archive,id)
		local current=template(stock,if i==61 then "rail-"..id else id)
		local parts=current:GetDescendants()
		local anchor
		for _,p in parts do
			if p:IsA("MeshPart") and p.MeshId:match("^rbxassetid://(%d+)")==meshId then
				if not anchor or p.Position.X>anchor.Position.X then anchor=p end
			end
		end
		assert(anchor,id.." anchor "..meshId)
		local folder=Instance.new("Folder")
		folder.Name=meshId
		folder:SetAttribute("AnchorSize",anchor.Size)
		local function add(src,role,cf,color)
			local part=src:Clone()
			part:ClearAllChildren()
			for key in part:GetAttributes() do part:SetAttribute(key,nil) end
			for _,tag in part:GetTags() do part:RemoveTag(tag) end
			part.Name=role
			part.Anchored,part.Massless=true,true
			part.CanCollide,part.CanTouch,part.CanQuery=false,false,false
			if color then part.Color=color end
			part.CFrame=anchor.CFrame:ToObjectSpace(cf)
			part.Parent=folder
		end
		local function near(p)
			if (p.Position-anchor.Position).Magnitude>size then return false end
			if i==1 then return p.Parent.Name=="Bogorb" end
			if i==18 or i==77 or i==97 then return p.Parent.Name=="Trucc" end
			if i==28 or i==98 then return p.Parent.Name=="Truck" end
			if i==4 then return p.Parent.Name==whole end
			return i==61
		end
		for _,p in old:GetDescendants() do
			if not p:IsA("BasePart") or p.Transparency>=1 or p.Name=="Connect" or p:IsA("MeshPart")
				or not near(p) or kept(p,parts) then continue end
			if like(p,8.4,3.9,11.1) then
				-- Two wheels cast into a single union. The two separate
				-- 8.4 x 3.9 x 3.9 axles on 475 have the matching section.
				assert(axle)
				for _,x in {-1,1} do
					add(axle,"Axle",p.CFrame*CFrame.new(0,0,x*(p.Size.Z-axle.Size.Z)*.5),p.Color)
				end
			elseif like(p,8.4,3.9,3.9) or like(p,7.8,3.1,3.1) or like(p,8.8,3.9,3.9) or like(p,7.6,3.9,3.91) then
				if i==1 then axle=p end
				-- Cinder Catcher already has four individual Coach Axles.
				if i~=61 then add(p,"Axle",p.CFrame) end
			elseif i==28 and (like(p,9.6,1,1) or like(p,6.4,1.1,1.1)) then
				add(p,"Axle detail",p.CFrame)
			elseif whole then
				local side=like(p,8.4,4.08,10) or like(p,10.8,2.4,8.19)
				add(p,if side then "Side frame" else "Body detail",p.CFrame)
			else
				add(p,p.Name,p.CFrame)
			end
		end
		local n=#folder:GetChildren()
		assert(n==count,anchor.Name.." "..n.." expected "..count)
		folder.Parent=library
	end
	kit(1,"124938226552413",4,7)
	kit(1,"94739059171735",3,7)
	kit(77,"90532516390186",4,7)
	kit(97,"86077192842194",4,7)
	kit(18,"97115531545524",5,7)
	kit(28,"137461682906216",9,7)
	kit(28,"127639698587189",9,7)
	kit(98,"92468633149860",4,7)
	kit(98,"91338982886880",4,7)
	kit(4,"88318067738351",12,36.5,"RBOX 50FT")
	kit(4,"86077721451884",22,21,"N5b IL DRGW scheme")
	kit(61,"78490440478720",23,60,"Cinder Catcher")
	return library
end
return recover
