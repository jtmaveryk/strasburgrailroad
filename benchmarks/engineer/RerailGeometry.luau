-- Studio Edit only. Pure geometry checks on the installed track, with no stock changes.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local track=assert(loadstring(game.ReplicatedStorage.RerailTrack.Source))()
local layout={{offset=0,sign=1,length=140.24}}
local function plan(x,y,z,flip)
	local f=track.plan(Vector3.new(x,y,z),Vector3.xAxis,layout,flip)
	return f and f[1]
end
local a=assert(plan(-1210,1,-33.017,false))
local b=assert(plan(-1210,1,-39.673,true))
assert((a.Position-b.Position).Magnitude<.05 and math.abs(a.Position.Z+36.345)<.05)
assert(a.LookVector:Dot(b.LookVector)<-.999)
assert(not plan(-1210,45,-36,false))
assert(not plan(-1210,1,-16,false))
local c=assert(plan(-9050,28,.404,false))
assert(math.abs(c.Position.Y-28.345)<.05)
return {a.Position,b.Position,c.Position}
