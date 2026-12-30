-- Local prompt and pointer highlights share one set of adornments per switch.
local prompts=game:GetService("ProximityPromptService")
local report=game:GetService("ReplicatedStorage"):WaitForChild("SwitchWatch")
local channels,views={},{}
local trainRed=Color3.fromRGB(255,53,64)
local colors={clear=Color3.new(1,1,1),moving=Color3.fromRGB(255,192,63),blocked=Color3.fromRGB(221,55,62)}
local hatchColor=Color3.fromRGB(255,112,107)
-- The dark iron needs a denser fill than the ballast to look equally bright.
local standFill,routeFill,routeEdge=.41,.66,.18
local function mark(part,name,color,fillTransparency,outlineTransparency)
	local h=Instance.new("Highlight")
	h.Name=name
	h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
	h.Adornee=part
	h.FillTransparency=fillTransparency
	h.OutlineTransparency=outlineTransparency
	h.FillColor=color
	h.OutlineColor=color
	h.Parent=workspace
	return h
end
local function remove(entries)
	for _,h in entries do h:Destroy() end
	table.clear(entries)
end
-- The prompt and pointer can watch different turnouts under the same car.
-- Share its outline and keep it until the last view releases it.
local outlines={}
-- A root Highlight also paints its children. Mask 765's nested tender
-- and its separate trucks only while the engine alone occupies the block.
local function separateTender(engine,entry)
	local tender=engine:FindFirstChild("Tender")
	if not tender or outlines[tender] then
		if entry.mask then remove(entry.mask) entry.mask=nil end
		return
	end
	if entry.mask then return end
	entry.mask={}
	for _,child in engine:GetChildren() do
		if child==tender or child.Name:match("^Tender truck") or child.Name:match("^TankWheel") then
			local mask=mark(child,"ClearTender",trainRed,1,1)
			mask.Parent=child
			table.insert(entry.mask,mask)
		end
	end
end
local function blockers(view,vehicles)
	local nextStock={}
	for _,unit in vehicles do
		if unit and unit:IsDescendantOf(workspace) then nextStock[unit]=true end
	end
	for unit in view.stock do
		if nextStock[unit] then continue end
		local entry=outlines[unit]
		entry.count-=1
		if entry.count==0 then
			entry.highlight:Destroy()
			if entry.mask then remove(entry.mask) end
			outlines[unit]=nil
		end
	end
	for unit in nextStock do
		if view.stock[unit] then continue end
		local entry=outlines[unit]
		if not entry then
			local h=mark(unit,"BlockingTrain",trainRed,.51,0)
			h.OutlineColor=Color3.fromRGB(255,105,107)
			entry={highlight=h,count=0}
			outlines[unit]=entry
		end
		entry.count+=1
	end
	view.stock=nextStock
	for unit,entry in outlines do
		if unit.Parent==workspace then separateTender(unit,entry) end
	end
end
local function displayState(view)
	if next(view.stock) then return "blocked" end
	if view.model:GetAttribute("PointsMoving") then return "moving" end
	return view.status
end
local readLever
-- Each route supplies one running rail. The blade's Side is the signed
-- offset from that rail towards the track center, including on reversed yards.
local halfGauge=3.328
local lift=Vector3.yAxis*.65
-- The track past the last switch rail can already be curving again.
-- Sample the two continuation rails at each cross section of the fade.
local function extend(path,point,dir)
	local right=dir:Cross(Vector3.yAxis).Unit
	local nearby=workspace:GetPartBoundsInBox(CFrame.lookAt(point+dir*20,point+dir*21),Vector3.new(16,5,44))
	for _,distance in {12,23,31,39} do
		local at=point+dir*distance-lift
		local left,rightRail
		local leftGap,rightGap=math.huge,math.huge
		for _,rail in nearby do
			if rail.Name~="MeshRail" or not rail:IsA("BasePart") then continue end
			local axis=rail.CFrame.LookVector
			local dot=axis:Dot(dir)
			if math.abs(dot)<.98 then continue end
			local offset=(at-rail.Position):Dot(dir)/dot
			if math.abs(offset)>rail.Size.Z*.5+.5 then continue end
			local hit=rail.Position+axis*offset
			local side=(hit-at):Dot(right)
			local gap=math.abs(math.abs(side)-halfGauge)
			if gap>2.1 then continue end
			if side<0 and gap<leftGap then left,leftGap=hit,gap
			elseif side>0 and gap<rightGap then rightRail,rightGap=hit,gap end
		end
		if left and rightRail and math.abs((rightRail-left).Magnitude-2*halfGauge)<.45 then
			at=(rightRail+left)*.5
		end
		table.insert(path,at+lift)
	end
end
local function routePath(model,iron,name,axis)
	local origin=iron:GetAttribute("Center")
	local paired=name=="Ca"
	local side=iron[name]:FindFirstChildOfClass("Model"):GetAttribute("Side")
	local spans={}
	local finish=0
	for _,rail in model[name]:GetChildren() do
		if rail.Name~="MeshRail" or not rail:IsA("BasePart") then continue end
		local dir=rail.CFrame.LookVector
		if dir:Dot(axis)<0 then dir=-dir end
		local right=dir:Cross(Vector3.yAxis).Unit
		local sign=if paired then math.sign((origin-rail.Position):Dot(right)) else side
		local mid=rail.Position+right*(halfGauge*sign)
		local station=(mid-origin):Dot(axis)
		local length=rail.Size.Z*.5*dir:Dot(axis)
		table.insert(spans,{center=mid,station=station,half=length,dir=dir})
		finish=math.max(finish,station+length)
	end
	local function sample(s)
		local best,gap=nil,math.huge
		for _,span in spans do
			local distance=math.abs(s-span.station)-span.half
			if distance<gap then best,gap=span,distance end
		end
		return best.center+best.dir*((s-best.station)/best.dir:Dot(axis))+lift,best.dir
	end
	-- Use matching stations for all alignments so a throw can be interpolated
	-- without creating new geometry. Continue past the points and the frog.
	local path={origin-axis*19+lift,origin+lift}
	for i=1,6 do
		local point,dir=sample(finish*i/6)
		table.insert(path,point)
		if i==6 then extend(path,point,dir) end
	end
	return path
end

-- Sample across the same track sections as the white band. Stations 2 to 8
-- run from the blades to the exit, independent of the camera or throw direction.
local function onBand(view,station,side)
	local n=math.clamp(math.floor(station),1,#view.nodes-1)
	local a,b=view.nodes[n][1].CFrame,view.nodes[n+1][1].CFrame
	return a:Lerp(b,station-n)*Vector3.new(0,side,-.045)
end

local function stripe(root,name,width,color,fade,segments)
	local a,b=Instance.new("Attachment"),Instance.new("Attachment")
	a.Parent,b.Parent=root,root
	local beam=Instance.new("Beam")
	beam.Name=name
	beam.Attachment0,beam.Attachment1=a,b
	beam.Width0,beam.Width1=width,width
	beam.Color=ColorSequence.new(color)
	beam.Transparency=fade
	beam.LightInfluence,beam.LightEmission=0,0
	beam.Segments=segments
	beam.FaceCamera=false
	beam.Parent=root
	return beam
end

local function lay(beam,a,b)
	local dir=(b-a).Unit
	local frame=CFrame.fromMatrix(a,dir,dir:Cross(Vector3.yAxis).Unit)
	beam.Attachment0.CFrame=frame
	beam.Attachment1.CFrame=frame+(b-a)
end

local function sweep(view,progress)
	local glow=view.glow
	if not glow then
		glow=stripe(view.root,"Amber sweep",halfGauge*2,Color3.fromRGB(255,246,185),
			NumberSequence.new({
				NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.67),
				NumberSequenceKeypoint.new(.75,.08),NumberSequenceKeypoint.new(1,1),
			}),12)
		view.glow=glow
	end
	glow.Enabled=progress>0 and progress<1
	if glow.Enabled then
		local station=1.9+progress*7
		lay(glow,onBand(view,station-.9,0),onBand(view,station+.35,0))
	end
end

local function hatch(view)
	if view.hatchedAt==view.stroke then return end
	view.hatchedAt=view.stroke
	view.stripes=view.stripes or {}
	local count=0
	for n=1,#view.nodes-1 do
		local length=(view.points[n+1]-view.points[n]).Magnitude
		local steps=math.max(1,math.round(length/5.3))
		for j=1,steps do
			local station=n+(j-.5)/steps
			local skew=math.min(.48,2.35/length)
			local across=halfGauge-.16
			count+=1
			local bar=view.stripes[count]
			local fade=if n==1 then 2-station elseif n>=#view.nodes-2 then (station-#view.nodes+2)*.5 else 0
			if not bar then
				bar=stripe(view.root,"Lock hatch",.82,hatchColor,NumberSequence.new(.12),1)
				view.stripes[count]=bar
			end
			bar.Transparency=NumberSequence.new(.12+.88*fade)
			lay(bar,onBand(view,station-skew,-across),onBand(view,station+skew,across))
			bar.Enabled=true
		end
	end
	for i=count+1,#view.stripes do view.stripes[i].Enabled=false end
end

local function poseBand(view,lever)
	if view.stroke==lever then return end
	view.stroke=lever
	local a,b,alpha=view.first,view.last,lever
	if view.middle then
		if lever<.5 then b,alpha=view.middle,lever*2
		else a,alpha=view.middle,(lever-.5)*2 end
	end
	local points=view.points
	for i,point in a do points[i]=point:Lerp(b[i],alpha) end
	for i,point in points do
		local tangent=((points[i+1] or point)-(points[i-1] or point)).Unit
		local across=tangent:Cross(Vector3.yAxis).Unit
		local frame=CFrame.fromMatrix(point-view.root.Position,tangent,across)
		local row=view.nodes[i]
		row[1].CFrame=frame
		row[2].CFrame=frame*CFrame.new(0,-halfGauge,0)
		row[3].CFrame=frame*CFrame.new(0,halfGauge,0)
	end
	if view.state=="blocked" then hatch(view) end
end

local function addBand(view)
	local m=view.model
	local iron=m:FindFirstChild("Turnout points")
	local branch=m:FindFirstChild("isSwitched")
	local first=iron and iron:FindFirstChild(if branch then "N" else "Aa")
	local blade=first and first:FindFirstChildOfClass("Model")
	local closed=blade and blade:GetAttribute("Closed")
	if not closed then return end
	local axis=closed.LookVector
	view.first=routePath(m,iron,if branch then "N" else "Ba",axis)
	view.last=routePath(m,iron,if branch then "R" else "Aa",axis)
	if not branch then view.middle=routePath(m,iron,"Ca",axis) end

	local root=Instance.new("Part")
	root.Name="SwitchRoute"
	root.Anchored=true
	root.CanCollide,root.CanTouch,root.CanQuery=false,false,false
	root.CastShadow=false
	root.Transparency=1
	root.Size=Vector3.one*.1
	root.Position=iron:GetAttribute("Center")
	view.root=root
	view.nodes,view.beams,view.points={},{},{}
	for i=1,#view.first do
		local row={}
		view.nodes[i]=row
		for stripe=1,3 do
			local node=Instance.new("Attachment")
			node.Parent=root
			row[stripe]=node
			if i==1 then continue end
			local fill=stripe==1
			local width=if fill then halfGauge*2 else .27
			local transparency=if fill then routeFill else routeEdge
			local beam=Instance.new("Beam")
			beam.Name=if fill then "Route fill" else "Rail edge"
			beam.Attachment0,beam.Attachment1=view.nodes[i-1][stripe],node
			beam.Width0,beam.Width1=width,width
			beam.FaceCamera=false
			beam.LightInfluence=0
			beam.LightEmission=0
			beam.Segments=1
			local endFade=1-(1-transparency)*.5
			local from=if i==2 then 1 elseif i==#view.first then endFade else transparency
			local to=if i==#view.first then 1 elseif i==#view.first-1 then endFade else transparency
			beam.Transparency=NumberSequence.new(from,to)
			beam.Parent=root
			table.insert(view.beams,beam)
		end
	end
	local lever=if branch then (if branch.Value then 1 else 0) else ({1,0,.5})[m.State.Value]
	poseBand(view,(readLever and readLever(m)) or lever)
	root.Parent=workspace
end

local function paint(view)
	local hovered,objects=view.model,view.objects
	local state=displayState(view)
	local color=colors[state]
	if not hovered or not color then return end
	if not view.root then
		addBand(view)
		local folder=hovered:FindFirstChild("StandTargets")
		local ref=folder and folder:FindFirstChild("Hardware")
		local stand=ref and ref.Value
		if stand and not stand:IsDescendantOf(hovered) then
			table.insert(objects,mark(stand,"StandOutline",color,standFill,routeEdge))
			if stand:IsA("BasePart") then
				-- Two stands share one scenery model. Never light the neighbor.
				for _,piece in folder:GetChildren() do
					if piece~=ref and piece.Value then table.insert(objects,mark(piece.Value,"StandOutline",color,standFill,routeEdge)) end
				end
			end
		end
	end
	if view.root and view.state~=state then
		view.state=state
		local tint=ColorSequence.new(color)
		local outline=if state=="blocked" then hatchColor else color
		local edge=if outline==color then tint else ColorSequence.new(outline)
		for _,beam in view.beams do beam.Color=if beam.Name=="Rail edge" then edge else tint end
		if view.glow then view.glow.Enabled=false end
		if state=="blocked" then
			hatch(view)
		elseif view.hatchedAt then
			view.hatchedAt=nil
			for _,bar in view.stripes do bar.Enabled=false end
		end
		for _,h in objects do h.FillColor,h.OutlineColor=color,outline end
	end
end

local function watch(channel,m)
	local old=channels[channel]
	if old==m then return end
	channels[channel]=m
	if old and old~=channels.aim and old~=channels.near then
		local view=views[old]
		view.motion:Disconnect()
		if view.root then view.root:Destroy() end
		remove(view.objects)
		blockers(view,{})
		views[old]=nil
	end
	if m and not views[m] then
		local view={model=m,objects={},stock={}}
		views[m]=view
		view.motion=m:GetAttributeChangedSignal("PointsMoving"):Connect(function() paint(view) end)
	end
	report:FireServer(channel,m)
end

report.OnClientEvent:Connect(function(m,state,trains)
	local view=views[m]
	if not view then return end
	view.status=state
	blockers(view,trains)
	paint(view)
end)

local nearby
prompts.PromptShown:Connect(function(prompt)
	local m=prompt.Parent and prompt.Parent.Parent
	if m and m:HasTag("RemoteTurnout") then
		nearby=prompt
		watch("near",m)
	end
end)
prompts.PromptHidden:Connect(function(prompt)
	if prompt==nearby then nearby=nil watch("near",nil) end
end)
game:GetService("CollectionService"):GetInstanceRemovedSignal("RemoteTurnout"):Connect(function(m)
	if channels.near==m then nearby=nil watch("near",nil) end
	if channels.aim==m then watch("aim",nil) end
end)
game.Players.LocalPlayer.CharacterRemoving:Connect(function()
	nearby=nil
	watch("near",nil)
	watch("aim",nil)
end)

return {
	bindLever=function(reader) readLever=reader end,
	pose=function(model,lever,progress)
		local view=views[model]
		if view and view.root then
			poseBand(view,lever)
			if progress and view.state=="moving" then sweep(view,progress) end
		end
	end,
	-- Allow the player to keep pointing at a visible tail outside the
	-- regular hover boxes. Direct hits on adjacent turnouts take priority.
	routeTarget=function(ray,limit)
		local best
		for model,view in views do
			if not view.root or math.abs(ray.Direction.Y)<.001 then continue end
			local t=(view.points[1].Y-ray.Origin.Y)/ray.Direction.Y
			if t<=0 or t>limit then continue end
			local hit=ray.Origin+ray.Direction*t
			for i=2,#view.points do
				local start=view.points[i-1]
				local d=view.points[i]-start
				local u=math.clamp((hit-start):Dot(d)/d:Dot(d),0,1)
				if (hit-start-d*u).Magnitude<=halfGauge then
					best,limit=model,t
					break
				end
			end
		end
		return best
	end,
	aim=function(model) watch("aim",model) end,
	state=function(model)
		local view=views[model]
		return view and displayState(view)
	end,
}
