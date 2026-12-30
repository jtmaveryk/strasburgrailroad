-- Run once in Edit after installing TurnoutMotion. Keep server route and
-- collision handling intact. A single client cue now follows each throw.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local motion=game.StarterPlayer.StarterPlayerScripts.TurnoutMotion
assert(motion.Enabled and motion.Source:find("Point seat",1,true))
local changes={}
for _,m in game.CollectionService:GetTagged("RemoteTurnout") do
	local legacy=m:FindFirstChild("RealStuff")
	if legacy and legacy:IsA("Script") and legacy.Source:find("local enableSound = true",1,true) then
		assert(legacy.Source:find("6342656596",1,true))
		table.insert(changes,legacy)
	end
end
assert(#changes==28 or #changes==0)
for _,legacy in changes do
	game:GetService("ScriptEditorService"):UpdateSourceAsync(legacy,function(src)
		return (src:gsub("local enableSound = true","local enableSound = false",1))
	end)
end
return #changes
