-- Play Server only. Capture the click callbacks from a disposable copy of the module.
local rs=game:GetService("RunService")
assert(rs:IsStudio() and rs:IsRunning() and rs:IsServer() and game.PlaceId==5690559708)
local tools=game.ServerScriptService.StockControls:Clone()
local sample=game.ServerStorage.RailroadStock["SRC 90 Present Day"]:Clone()
local rig=Instance.new("Model")
rig.Name="IsolatedClickTest"
local result={checks=0}
local function check(value,what)
	assert(value,what)
	result.checks+=1
end
local ok,err=pcall(function()
	local body,n=tools.Source:gsub("([%w_%.]+)%.MouseClick:Connect%(","capture(%1, ")
	assert(n==4,"Unexpected control bindings")
	-- Keep closures in the module, including their instance references.
	tools.Source="local map={} local function capture(detector,fn) map[detector]=fn end\n"..
		body:gsub("return Controls%s*$","Controls.callbacks=map return Controls")
	local controls=require(tools)
	local function activate(detector)
		check(controls.callbacks[detector],"No callback for "..detector:GetFullName())
		controls.callbacks[detector]()
	end
	local switch,cylinder,template
	for _,obj in sample:GetDescendants() do
		if obj:GetAttribute("BellSwitch") then switch=obj end
		if obj:GetAttribute("CylinderButton") then cylinder=obj end
		if obj:GetAttribute("StockCoupler") then template=obj end
	end
	assert(switch and cylinder and template)
	local function endPart(z)
		local parent=Instance.new("Model",rig)
		local housing=Instance.new("Model",parent)
		local signal=Instance.new("Part")
		signal.Anchored=true signal.Name="Signal" signal.CFrame=CFrame.new(0,5000,z+10) signal.Parent=parent
		local p=template:Clone()
		p.Anchored=true p.CFrame=CFrame.new(0,5000,z)
		p.Parent=housing
		return p
	end
	local a,b=endPart(0),endPart(6)
	rig.Parent=workspace
	controls.bind(rig,{a,b})
	controls.bind(sample,{switch,cylinder})
	local a1,b1=a.Attachment,b.Attachment
	b.RopeConstraint.Attachment1=a1
	activate(a.ClickDetector)
	check(a.RopeConstraint.Attachment1==a1 and b.RopeConstraint.Attachment1==b1,"Incoming link retained")
	a.RopeConstraint.Attachment1=b1
	b.RopeConstraint.Attachment1=a1
	activate(b.ClickDetector)
	check(a.RopeConstraint.Attachment1==a1 and b.RopeConstraint.Attachment1==b1,"Two-way link retained")
	rig.Parent=nil
	local system=switch.Parent.Parent
	activate(switch.ClickDetector)
	check(switch.Parent.Off.Value and system.Top.Swing.Enabled and system.Clanger.Swing.Enabled,"Bell on")
	activate(switch.ClickDetector)
	check(not switch.Parent.Off.Value and not system.Top.Swing.Enabled and not system.Clanger.Swing.Enabled,"Bell off")
	local fx=cylinder.Parent:FindFirstChild("FX").ParticleEmitter
	activate(cylinder.ClickDetector)
	check(fx.Enabled and cylinder.ClickDetector.MaxActivationDistance==0,"Cylinder on")
	activate(cylinder.ClickDetector)
	task.wait(6.1)
	check(not fx.Enabled and cylinder.ClickDetector.MaxActivationDistance==0,"Cylinder expiry")
	task.wait(3)
	check(cylinder.ClickDetector.MaxActivationDistance==16,"Cylinder re-arm")
end)
tools:Destroy() rig:Destroy() sample:Destroy()
result.passed=ok
if not ok then result.failure=tostring(err) end
return game.HttpService:JSONEncode(result)
