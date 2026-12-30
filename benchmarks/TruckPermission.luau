-- Studio Play server. The character and seat here are test tables. No real rider is modified.
local rs=game:GetService("RunService")
assert(game.PlaceId==5690559708 and rs:IsServer() and rs:IsRunning() and rs:IsStudio())
local seat=workspace.Roads["Amish Truck"]["2018 Kenworth W900"].Body.VehicleSeat
local proxy=Instance.new("ModuleScript")
local source=seat.SeatPermission.Source
assert(source:find("local allowed =",1,true))
proxy.Source="return function(seat,task)\n"..source:gsub("local seat = script.Parent","").."\nend"
local callback
local object={Parent={},Touched={Connect=function(_,fn) callback=fn end}}
local count=0
local fire=require(proxy)
fire(object,{delay=function() count+=1 end})
assert(callback)
local list={"MrStreetcar","UnbornVassily","bossbananzaMAN","BritishRailwaysMrC"}
for _,name in list do
 local human={Health=100,IsA=function(r,class) return class=="Humanoid" end}
 callback({Parent={Name=name:lower(),FindFirstChild=function() return human end}})
 assert(human.Health==100 and object.Transparency==1)
end
for _=1,100 do callback({Parent=object.Parent}) end
callback({Parent=nil})
local other={Health=100,IsA=function(r,class) return class=="Humanoid" end}
callback({Parent={Name="Example",FindFirstChild=function() return other end}})
assert(other.Health==0 and count==1)
proxy:Destroy()
return game.HttpService:JSONEncode({allowed=#list,rejected=1,nonhuman=101,scheduled=count})
