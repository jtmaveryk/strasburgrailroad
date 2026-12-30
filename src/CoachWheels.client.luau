-- Cosmetic wheelsets only. The server keeps the original colliders and welds.
local tags=game:GetService("CollectionService")
local run=game:GetService("RunService")
local folder=Instance.new("Folder")
folder.Name="RollingWheels"
folder.Parent=workspace
local trucks,near,parts,poses={},{},{},{}
local function restore(t)
	for _,wheel in t.wheels do
		wheel.copy:Destroy()
		if wheel.part.Parent then wheel.part.LocalTransparencyModifier=wheel.alpha end
	end
	table.clear(t.wheels)
	t.prev=nil
end
local function add(mark)
	if mark:IsDescendantOf(workspace) then trucks[mark]={wheels={},distance=0} end
end
tags:GetInstanceAddedSignal("WheelTruck"):Connect(add)
tags:GetInstanceRemovedSignal("WheelTruck"):Connect(function(mark)
	if trucks[mark] then restore(trucks[mark]) end
	trucks[mark],near[mark]=nil,nil
end)
for _,mark in tags:GetTagged("WheelTruck") do add(mark) end

local function mount(mark,t)
	for _,ref in mark:GetChildren() do
		if ref.Name~="WheelVisual" then continue end
		local part=ref.Value
		if not part or not part:IsDescendantOf(workspace) then restore(t) return end
		local copy=part:Clone()
		copy:ClearAllChildren()
		for _,tag in copy:GetTags() do copy:RemoveTag(tag) end
		copy.Anchored=true
		copy.CanCollide,copy.CanTouch,copy.CanQuery=false,false,false
		copy.LocalTransparencyModifier=0
		table.insert(t.wheels,{part=part,copy=copy,alpha=part.LocalTransparencyModifier,
			pivot=ref:GetAttribute("Pivot"),rest=ref:GetAttribute("Rest"),radius=ref:GetAttribute("Radius")})
		part.LocalTransparencyModifier=1
		copy.Parent=folder
	end
end

local scan=0
run:BindToRenderStep("CoachWheels",Enum.RenderPriority.Camera.Value-3,function(dt)
	scan-=dt
	if scan<=0 and workspace.CurrentCamera then
		scan=.22
		local eye=workspace.CurrentCamera.CFrame.Position
		for mark,t in trucks do
			local range=if near[mark] then 245 else 210
			if (mark.WorldPosition-eye).Magnitude<range then
				near[mark]=t
			elseif near[mark] then
				restore(t)
				near[mark]=nil
			end
		end
	end
	for mark,t in near do
		local cf=mark.WorldCFrame
		local prev=t.prev
		t.prev=cf
		if not prev or prev==cf then continue end
		local delta=cf.Position-prev.Position
		local axis=cf.RightVector+prev.RightVector
		if delta.Magnitude>math.max(18,dt*145) or axis.Magnitude<1 then restore(t) continue end
		local step=delta:Dot(axis.Unit)
		if #t.wheels==0 then
			if math.abs(step)<.001 then continue end
			mount(mark,t)
		end
		t.distance+=step
		for _,wheel in t.wheels do
			if not wheel.part.Parent then restore(t) break end
			parts[#parts+1]=wheel.copy
			poses[#poses+1]=cf*wheel.pivot*CFrame.Angles(0,0,-t.distance/wheel.radius)*wheel.rest
		end
	end
	if #parts>0 then
		workspace:BulkMoveTo(parts,poses,Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(poses)
	end
end)
