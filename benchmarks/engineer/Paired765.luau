-- Studio Edit. Exercise the installed timing functions with recording
-- emitters. No crank, throttle beats or other motion inputs are supplied.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local src=game.StarterPlayer.StarterPlayerScripts.EngineerEffects.Source
local first=assert(src:find("local drainPairs=",1,true))
local last=assert(src:find("local function step(",first,true))
local flow,vent=assert(loadstring(src:sub(first,last-1).."return cylinderFlow,dynamoExhaust"))()
local e={drains={},clouds={},dynamos={},dynamoSeed=0}
local calls={}
for kind,array in {jet=e.drains,cloud=e.clouds,pipe=e.dynamos} do
	for i=1,if kind=="pipe" then 3 else 4 do
		array[i]={Emit=function(_,n)
			assert(n>0 and n<=8)
			table.insert(calls,kind..i)
		end}
	end
end
local function check(t,opened,steam,distance,expect)
	table.clear(calls)
	local level=flow(e,opened,100+t,.08,distance,steam,1)
	assert(table.concat(calls,",")==expect,tostring(t).." "..table.concat(calls,","))
	return level
end
local a,b="jet1,cloud1,jet4,cloud4","jet2,cloud2,jet3,cloud3"
for i=0,99 do
	check(i*.08,100,1,60,if i%50<25 then a else b)
end
assert(check(1,100,1,60,a)>check(1.93,100,1,60,a))
assert(check(1,nil,1,60,"")==0)
assert(check(1,100,.05,60,"")==0)
assert(check(3,100,1,350,"")>0)
check(3,103,1,60,a)
e.clouds=nil
e.drains={e.drains[1],e.drains[3]}
check(1,100,1,60,"jet1,jet3")
for _,steam in {.36,.7,1} do
	for window=0,5 do
		local active=0
		for i=0,249 do
			table.clear(calls)
			vent(e,window*25+i*.1,60,steam)
			if #calls>0 then
				assert(#calls==1 and calls[1]=="pipe"..(window%3+1))
				active+=.1
			end
		end
		assert(math.abs(active-30*(.42+.35*steam))<.101)
	end
end
return "Two-second paired jets, fade, stop, restart, range, 90 outlets and 18 dynamo releases passed"
