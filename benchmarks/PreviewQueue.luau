-- Studio Play server. Run the production preview queue in isolation with simulated users.
local run=game:GetService("RunService")
assert(run:IsServer() and run:IsRunning() and run:IsStudio() and game.PlaceId==5690559708)
local code=game.ServerScriptService.RailroadSpawners.Source
local block=assert(code:match("(local RunService = game:GetService%(\"RunService\"%).-)local function bind%(board%)"))
local test=Instance.new("ModuleScript")
test.Name="PreviewQueueFixture"
test.Source=block..[[
return {push=queuePreview, disconnect=function(user) queued[user]=nil end,
	empty=function() return not draining and not next(queued) and #queue==0 end}
]]
local mock=require(test)
local out={log={},overlaps=0,frame=0,passed=false}
local active=false
local heartbeat=run.Heartbeat:Connect(function() out.frame+=1 end)
local function visit(id)
	assert(not active,"Overlapping preview builders")
	active=true
	local start=out.frame
	if id=="alice-latest" then
		mock.push("alice",function() visit("alice-again") end)
		for _=1,3 do run.Heartbeat:Wait() end
	end
	table.insert(out.log,{id,start,out.frame})
	active=false
end
for i=1,50 do mock.push("alice",function() visit("superseded") end) end
mock.push("bob",function() visit("bob") end)
mock.push("alice",function() visit("alice-latest") end)
mock.push("charlie",function() visit("stale") end)
mock.push("dana",function() visit("dana") end)
mock.disconnect("charlie")
local deadline=os.clock()+4
while not mock.empty() and os.clock()<deadline do task.wait() end
heartbeat:Disconnect()
test:Destroy()
assert(mock.empty() and #out.log==4,"Jobs left, missing or duplicated")
for i,id in {"alice-latest","bob","dana","alice-again"} do
	assert(out.log[i][1]==id,"Playback order")
	if i>1 then assert(out.log[i][2]>out.log[i-1][3],"Two builders in one frame") end
end
out.passed=true
return game.HttpService:JSONEncode(out)
