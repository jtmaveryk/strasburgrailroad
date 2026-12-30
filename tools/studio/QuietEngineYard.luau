-- Edit mode. Quiet the workshop recordings and limit East Strasburg crowd spill.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local target=Vector3.new(-676.075,16.371,-59.491)
local bed="rbxassetid://91692145035233"
local sounds={[bed]=true,["rbxassetid://136617287709521"]=true,["rbxassetid://118018535919133"]=true}
local found={}
for _,part in workspace:GetChildren() do
	if part:IsA("BasePart") and (part.Position-target).Magnitude<1 then
		for _,sound in part:GetChildren() do
			if sound:IsA("Sound") and sounds[sound.SoundId] then
				assert(sounds[sound.SoundId]==true)
				sounds[sound.SoundId]=sound
				table.insert(found,sound)
			end
		end
	end
end
assert(#found==3,"Expected the original three engine yard sounds")
for _,sound in found do
	if sound:GetAttribute("YardOriginalVolume")==nil then
		sound:SetAttribute("YardOriginalVolume",sound.Volume)
		sound:SetAttribute("YardOriginalPlaying",sound.Playing)
		sound:SetAttribute("YardOriginalLooped",sound.Looped)
		sound:SetAttribute("YardOriginalMin",sound.RollOffMinDistance)
		sound:SetAttribute("YardOriginalMax",sound.RollOffMaxDistance)
		sound:SetAttribute("YardOriginalMode",sound.RollOffMode.Name)
	end
	if sound.SoundId==bed then
		sound.Volume=.022
		sound.RollOffMode=Enum.RollOffMode.LinearSquare
		sound.RollOffMinDistance=4
		sound.RollOffMaxDistance=32
		sound.Looped=true
		sound.Playing=true
	else
		sound.Playing=false
		sound.Looped=false
		sound.Volume=0
	end
end

-- Keep the station crowd close to its platforms. These sources are overhead.
local crowd={}
for _,v in workspace["Man Made Objects"]["People SFX"]:GetDescendants() do
	if v:IsA("Sound") and v.Name=="People" and v.SoundId=="rbxassetid://1202347858"
		and v.Parent.Name=="People SFX (East Stras. Station)" then
		table.insert(crowd,v)
	end
end
assert(#crowd==4,"Expected four East Strasburg platform emitters")
for _,v in crowd do
	if v:GetAttribute("YardOriginalMax")==nil then
		v:SetAttribute("YardOriginalMax",v.RollOffMaxDistance)
		v:SetAttribute("YardOriginalMode",v.RollOffMode.Name)
	end
	v.RollOffMode=Enum.RollOffMode.InverseTapered
	v.RollOffMaxDistance=255
end
