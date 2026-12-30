-- Run with execute_luau on the Studio play server. The test uses a private
-- registry and clock, so no live stock is aged, moved or retired.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer())
local ss=game.ServerScriptService
local lib=game.ServerStorage.RailroadStock
local scope=Instance.new("Folder")
local ctl=ss.StockControls:Clone()
local timer=ss.StockRetirement:Clone()
local coaches=ss.RailCoaches:Clone()
local train=Instance.new("Model")
local engine=Instance.new("Model")
local char=Instance.new("Model")
local report={}
local function check()
	local code=ctl.Source:gsub('require%(script.Parent:WaitForChild%("StockEngineer"%)%)','{}')
	code=code:gsub('game:GetService%("ReplicatedStorage"%):WaitForChild%("UncoupleStock"%)','Instance.new("RemoteEvent",script)')
	code=code:gsub('game:GetService%("ReplicatedStorage"%):WaitForChild%("CouplerAudio"%)','{FireAllClients=function() end}')
	ctl.Source=code:gsub("return Controls%s*$","Controls.testRelease=releaseCoupler\nreturn Controls")
	local r=timer.Source:gsub("os%.clock%(%)","testTime()"):gsub("return Retirement%s*$","function Retirement.clock(v) stamp=v end\nreturn Retirement")
	timer.Source="local stamp=0 local function testTime() return stamp end\n"..r
	ctl.Parent,timer.Parent,coaches.Parent=scope,scope,scope
	local controls=require(ctl)
	local ret=require(timer)
	local function step(t) ret.clock(t) ret.sweep(t) ret.sweep(t) end
	local function port(source,x,parent)
		local p=source:Clone()
		for _,v in p:GetChildren() do
			if not (v:IsA("Attachment") or v:IsA("ClickDetector") or v:IsA("RopeConstraint")) then v:Destroy() end
		end
		p.Anchored=true p.CanCollide=false p.CanTouch=false
		p.CFrame=CFrame.new(x,3500,0)
		p.RopeConstraint.Attachment0=p.Attachment
		p.RopeConstraint.Attachment1=p.Attachment
		p.Parent=parent
		return p
	end
	local function join(a,b)
		a.RopeConstraint.Attachment1=b.Attachment
		b.RopeConstraint.Attachment1=a.Attachment
	end
	train.Name="Test cut - coaches" engine.Name="Test cut - tender"
	local tender=port(lib["765"].Tender.Connect,0,engine)
	local head,tail
	for _,unit in lib["Hourly · Rail Drive"]:GetChildren() do
		if not unit:IsA("Model") then continue end
		local car=Instance.new("Model",train)
		local n=#train:GetChildren()
		local ends={}
		for _,v in unit:GetDescendants() do
			if v.Name=="Connect" and v:IsA("BasePart") then
				local p=port(v,1+(n-1)*86+#ends*85,car)
				p:SetAttribute("GuidedCoach",true)
				table.insert(ends,p)
			end
		end
		assert(#ends==2)
		if tail then join(tail,ends[1]) else head=ends[1] end
		tail=ends[2]
	end
	assert(#train:GetChildren()==9)
	local root=Instance.new("Part",char) root.Name="HumanoidRootPart" root.Position=tender.Position
	train.Parent=workspace engine.Parent=workspace
	ret.track(train,nil) ret.track(engine,nil)
	local player={Character=char}
	local function clear()
		return head.RopeConstraint.Attachment1==head.Attachment and tender.RopeConstraint.Attachment1==tender.Attachment
	end
	local function stale(t)
		train:SetAttribute("RemoteEngineer",1)
		engine:SetAttribute("RemoteEngineer",1)
		step(t)
		train:SetAttribute("RemoteEngineer",nil)
		engine:SetAttribute("RemoteEngineer",nil)
		step(t+1)
		step(t+950)
		assert(train.Parent and engine.Parent)
	end
	join(tender,head)
	step(1800)
	controls.testRelease(player,tender)
	step(3000)
	report.neverBoarded=clear() and train.Parent==workspace
	for i,endpoint in {tender,head} do
		local t=3000*i+1
		join(tender,head)
		stale(t)
		controls.testRelease(player,endpoint)
		assert(clear())
		step(t+956)
		report["afterNextSweep"..i]=#train:GetChildren()
		step(t+1849)
		report["after899s"..i]=#train:GetChildren()
		assert(engine.Parent and train.Parent and #train:GetChildren()==9,"premature cleanup")
	end
	step(7852)
	report.expiredNormally=not train.Parent and not engine.Parent
end
local ok,err=pcall(check)
train:Destroy() engine:Destroy() char:Destroy() scope:Destroy()
if not ok then report.error=tostring(err) end
return game.HttpService:JSONEncode(report)
