assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local out={}
local function note(key,n) out[key]=(out[key] or 0)+(n or 1) end
local failed = {
	["0"] = "Invalid asset ID",
	["187120161"] = "Access denied",
	["188608071"] = "Access denied",
	["247466897"] = "Archived",
	["247466938"] = "Archived",
	["263097421"] = "Access denied",
	["314002449"] = "Access denied",
	["1008576387"] = "Access denied",
	["2913172740"] = "Archived",
	["6076305675"] = "Access denied",
	["6416718586"] = "Access denied",
	["7267358842"] = "Access denied",
	["6385941565"] = "Access denied",
	["4503199855"] = "Access denied",
	["5253867009"] = "Access denied",
	["5753460942"] = "Archived",
	["5088463592"] = "Archived",
	["5288671641"] = "Access denied",
	["6256944154"] = "Archived",
	["5656824237"] = "Access denied",
	["6390925302"] = "Archived",
	["5708771274"] = "Access denied",
}
local function mute(sound, note)
	local id = sound.SoundId:match("%d+")
	if not id or not failed[id] then return end
	sound:SetAttribute("OriginalSoundId", sound.SoundId)
	sound:SetAttribute("OriginalPlaying", sound.Playing)
	sound:SetAttribute("SoundFailure", failed[id])
	sound.Playing = false
	sound.SoundId = ""
	note("muted")
end
local allow={
	["Workspace.Station Light.Model.kmart music track"]="5253867009",
	["Workspace.Roads.Amish Truck.2018 Kenworth W900.Body.VehicleSeat.EngineIdle"]="263097421",
	["Workspace.Roads.Amish Truck.2018 Kenworth W900.Body.VehicleSeat.TireNoise"]="188608071",
}
for _,o in workspace:GetDescendants() do
	if not o:IsA("Sound") or o:GetAttribute("OriginalSoundId") then continue end
	local id=allow[o:GetFullName()]
	if id and o.SoundId:match("%d+")==id then mute(o,note) end
end
return game.HttpService:JSONEncode(out)
