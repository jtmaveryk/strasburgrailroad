-- Edit only. Count unique referenced IDs and actual object reuse in the two libraries.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local s=game.ServerStorage
local function inventory(models,selectable)
	local out={models=0,appearance=0,items={},nonStandard={},sameLayer=0,emptyDecal=0,invisible=0}
	local function add(category,value,obj)
		if value=="" then return end
		local desc=out.items[category] or {uses=0,counts={},formats={},classes={}}
		out.items[category]=desc
		local id=value:match("^rbxassetid://(%d+)$") or value:match("[?&]id=(%d+)") or value:match("^(%d+)$") or value
		local versions=desc.formats[id] or {}
		desc.formats[id]=versions
		versions[value]=true
		desc.uses+=1
		desc.counts[id]=(desc.counts[id] or 0)+1
		desc.classes[obj.ClassName]=(desc.classes[obj.ClassName] or 0)+1
	end
	for _,model in models:GetChildren() do
		if selectable and model:GetAttribute("StockBuild")~=1 then continue end
		out.models+=1
		local faces={}
		for _,o in model:GetDescendants() do
			if o:IsA("Decal") then
				add("texture",o.Texture,o)
				if o.Texture=="" then out.emptyDecal+=1 end
				if o.Transparency>=1 then out.invisible+=1 end
				local signature=o.ClassName.."/"..o.Texture.."/"..tostring(o.Face).."/"..tostring(o.Color3).."/"..tostring(o.Transparency).."/"..tostring(o.ZIndex)
				local set=faces[o.Parent] or {}
				faces[o.Parent]=set
				if set[signature] then out.sameLayer+=1 end
				set[signature]=true
			elseif o:IsA("MeshPart") then
				add("texture",o.TextureID,o) add("mesh",o.MeshId,o)
			elseif o:IsA("SpecialMesh") then
				add("texture",o.TextureId,o) add("mesh",o.MeshId,o)
			elseif o:IsA("SurfaceAppearance") then
				out.appearance+=1
				for _,p in {"ColorMap","MetalnessMap","NormalMap","RoughnessMap"} do add("texture",o[p],o) end
			elseif o:IsA("ImageLabel") or o:IsA("ImageButton") then add("image",o.Image,o)
			elseif o:IsA("Beam") or o:IsA("Trail") or o:IsA("ParticleEmitter") then add("effects",o.Texture,o)
			elseif o:IsA("Sound") then add("audio",o.SoundId,o) end
		end
	end
	for _,desc in out.items do
		local ranked={}
		local mixed,formats=0,0
		for id,n in desc.counts do
			table.insert(ranked,{id,n})
			local f=0
			for _ in desc.formats[id] do f+=1 end
			formats+=f
			if f>1 then mixed+=1 end
		end
		table.sort(ranked,function(a,b) if a[2]==b[2] then return a[1]<b[1] end return a[2]>b[2] end)
		desc.unique=#ranked
		desc.distinctStrings=formats
		desc.mixedIDs=mixed
		desc.top={}
		for i=1,math.min(#ranked,10) do table.insert(desc.top,ranked[i]) end
		desc.formats=nil desc.counts=nil
	end
	return out
end
return game.HttpService:JSONEncode({before=inventory(s.FleetWork.Baseline,false),after=inventory(s.RailroadStock,true)})
