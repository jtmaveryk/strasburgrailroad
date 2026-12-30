-- The pitch line runs down the lifting side, round the bight, then back over the wheel.
-- Both the Studio builder and the local animation use this same closed path.
local Chain={}
local C,R=CFrame.new,CFrame.Angles
local pi=math.pi
local wheel,bend=.325,.19
function Chain.path(chain)
	local height=chain:GetAttribute("Drop")
	local length=height*2+pi*(bend+wheel)
	local count=2*math.ceil(length/(.165*2))
	return {
		frame=chain:GetAttribute("Axle"), height=height, length=length,
		count=count, pitch=length/count, links=table.create(count), frames=table.create(count),
	}
end

function Chain.at(path,i,travel)
	local h=path.height
	local s=((i-1)*path.pitch+travel)%path.length
	local angle,y,z
	if s<h then
		y=-s
		z=wheel-(wheel-bend)*(s/h)^3
		angle=math.atan(3*(wheel-bend)*(s/h)^2/h)
	elseif s<h+pi*bend then
		angle=(s-h)/bend
		y=-h-bend*math.sin(angle)
		z=bend*math.cos(angle)
	elseif s<2*h+pi*bend then
		y=s-2*h-pi*bend
		z=-wheel+(wheel-bend)*(-y/h)^3
		angle=pi-math.atan(3*(wheel-bend)*(y/h)^2/h)
	else
		angle=pi+(s-2*h-pi*bend)/wheel
		y=-wheel*math.sin(angle)
		z=wheel*math.cos(angle)
	end
	-- Successive links cross at right angles. A hanging strand twists slightly.
	local twist=.30+.18*math.sin(s*1.3)+.14*math.sin(s*2.37)
	return path.frame*C(0,y,z)*R(angle,0,0)*R(0,i%2*pi/2+twist,0)
end

function Chain.bind(chain)
	local path=Chain.path(chain)
	path.rotor=chain.Rotor
	for _,p in chain.Links:GetChildren() do path.links[tonumber(p.Name)]=p end
	assert(#path.links==path.count,"Incomplete hoist")
	return path
end

function Chain.draw(path,distance)
	for i=1,path.count do path.frames[i]=Chain.at(path,i,distance) end
	workspace:BulkMoveTo(path.links,path.frames,Enum.BulkMoveMode.FireCFrameChanged)
	path.rotor:PivotTo(path.frame*R(distance/wheel,0,0))
end

-- Only one replicated travel value per door. No server physics or per-link network updates.
function Chain.run(door)
	local run=game:GetService("RunService")
	local paths={Chain.bind(door:WaitForChild("WestChain")),Chain.bind(door:WaitForChild("EastChain"))}
	local current=door:GetAttribute("TakeUp") or 0
	local target=current
	local running=false
	local function draw()
		for _,path in paths do Chain.draw(path,current) end
	end
	draw()
	door:GetAttributeChangedSignal("TakeUp"):Connect(function()
		target=door:GetAttribute("TakeUp") or 0
		if running then return end
		running=true
		while current~=target and door:IsDescendantOf(workspace) do
			local dt=run.RenderStepped:Wait()
			if not door:IsDescendantOf(workspace) then break end
			local delta=target-current
			local step=math.max(.001,dt*2.2)
			current=if math.abs(delta)<=step or math.abs(delta)>.4 then target else current+math.sign(delta)*step
			draw()
		end
		running=false
	end)
end
return Chain
