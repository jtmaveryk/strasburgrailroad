-- Lower the East Strasburg platform mix without moving the overhead crowd sources.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local crowd={}
local music
for _,part in workspace:GetChildren() do
	local sound=part:FindFirstChild("Station Waiting Music'")
	if sound and sound:IsA("Sound") and sound.SoundId=="rbxassetid://139402105664476" then
		assert(not music)
		music=sound
	end
end
for _,v in workspace["Man Made Objects"]["People SFX"]:GetDescendants() do
	if v:IsA("Sound") and v.Parent.Name=="People SFX (East Stras. Station)" and v.SoundId=="rbxassetid://1202347858" then
		table.insert(crowd,v)
	end
end
assert(#crowd==4 and music)
local function mix(sound,volume,near,far)
	if sound:GetAttribute("StationOriginalVolume")==nil then
		sound:SetAttribute("StationOriginalVolume",sound.Volume)
		sound:SetAttribute("StationOriginalMin",sound.RollOffMinDistance)
		sound:SetAttribute("StationOriginalMax",sound.RollOffMaxDistance)
		sound:SetAttribute("StationOriginalMode",sound.RollOffMode.Name)
	end
	sound.Volume=volume
	sound.RollOffMode=Enum.RollOffMode.LinearSquare
	sound.RollOffMinDistance=near
	sound.RollOffMaxDistance=far
end
mix(music,.028,4,32)
for _,v in crowd do mix(v,.045,18,210) end
