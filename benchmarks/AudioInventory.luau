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
local r={}
for _,dest in {game.ServerStorage.RailroadStock,workspace} do
 local rows={ids={},reasons={},missed={},archived=0}
 for _,o in dest:GetDescendants() do if o:IsA("Sound") then
  local original=o:GetAttribute("OriginalSoundId")
  if original then
   local id=original:match("%d+")
   rows.ids[id]=(rows.ids[id] or 0)+1
   local reason=o:GetAttribute("SoundFailure")
   rows.reasons[reason]=(rows.reasons[reason] or 0)+1
   assert(o.SoundId=="" and not o.Playing)
   rows.archived+=1
  elseif failed[o.SoundId:match("%d+")] then
   table.insert(rows.missed,{o:GetFullName(),o.SoundId})
  end
 end end
 r[dest.Name]=rows
end
return game.HttpService:JSONEncode(r)
