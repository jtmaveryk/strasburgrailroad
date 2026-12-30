-- Exercise the 765-specific stack plume and inspect persisted materials in Edit.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local model=game.ServerStorage.RailroadStock["765"]
assert(model:GetAttribute("NKP765Finish")==1 and model:GetAttribute("RailDrive"))
local map=model.NKP_Lining.TextureID
assert(map:match("^rbxassetid://%d+"))
for _,n in {"Lining","FireLeft","FireRight","Firebox","CabDetail","Throttle","Quadrant","BackheadFittings","Manifold","DialTrim"} do
 local p=model:FindFirstChild("NKP_"..n,true)
 assert(p.TextureID==map and not p:FindFirstChildOfClass("SurfaceAppearance") and not p.CanCollide,n)
end
assert(model.NKP_Instruments:FindFirstChildOfClass("SurfaceAppearance").ColorMap=="rbxassetid://96084121293939")
local scripts=game.StarterPlayer.StarterPlayerScripts
local src=scripts.EngineerEffects.Source
local function segment(a,b)
 local i=assert(src:find(a,1,true))
 return src:sub(i,assert(src:find(b,i, true))-1)
end
local run=assert(loadstring([[
return function(lima)
 local stack=Instance.new("Attachment")
 local e={}
]]..segment("local function mist(a)","-- The paired fittings")..segment("e.smoke = mist(stack)","e.vapor = mist(stack)")..[[
 assert((e.beatSmoke~=e.smoke)==lima)
 assert(e.beatSmoke.Acceleration.Y==3 and not e.beatSmoke.Enabled)
 assert(math.abs(e.smoke.Acceleration.Y-(if lima then 4.15 else 3))<.001)
 for band=0,8 do
 ]]..segment("if e.band ~= band then","e.smoke.Enabled = fire")..[[
  assert(e.beatSmoke.Speed==e.smoke.Speed and e.beatSmoke.Color==e.smoke.Color)
  assert(math.abs(e.smoke.Rate-(if lima then 7+band*.85 else 4+band*.5))<.001)
 end
 stack:Destroy()
end
]]))()
run(true)
run(false)
return "765 cab texture, separate continuous smoke and 9 exhaust bands checked on both variants."
