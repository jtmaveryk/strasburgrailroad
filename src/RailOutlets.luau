-- Studs relative to the driving wheelbase midpoint at rail height, nose +X.
-- The models have different origins and GOING on the J faces backwards.
-- Measure on the detached template, then keep all ports local to GOING.
local v=Vector3.new
local outlets={
	M={
		stack=v(20.70,19.55,-.11), pump=v(1.37,8.28,-5.73),
		valves={v(1.09,18.63,-.50),v(1.09,18.63,.28)},
		drains={19.31,23.46,1.22,-4.73,4.50},
	},
	["E-10-a"]={
		stack=v(16.01,19.75,-.08), pump=v(.58,11.41,-5.37),
		valves={v(-4.28,17.29,-.43),v(-4.28,17.29,.37)},
		drains={14.09,17.99,1.39,-5.17,5.20},
	},
	["O-9-a"]={
		stack=v(13.09,19.57,.08), pump=v(-3.02,9.45,-5.47),
		valves={v(-.65,18.75,-.29),v(-.65,18.75,.52)},
		drains={12.45,14.84,1.22,-4.53,4.80},
	},
	J={
		stack=v(24.85,20.76,.16), pump=v(29.24,5.68,-5.08),
		valves={v(.03,20.48,-.25),v(.01,20.48,.98),v(.05,20.41,-1.44),v(-.01,20.41,2.19)},
		drains={21.81,26.04,1.46,-4.59,5.49},
	},
	D16sb={
		stack=v(21.33,19.33,.37), pump=v(.08,9.85,-5.04), bell=v(18.37,17.32,.23),
		valves={v(.28,18.02,.31),v(.89,18.05,.31)},
		drains={19.67,23.52,1.98,-3.84,4.51},
	},
	K4s={
		stack=v(21.05,19.30,-.10), pump=v(-4.33,10.04,-5.04),
		valves={v(-10.45,18.57,-.59),v(-10.45,18.57,.39)}, fit=true,
		drains={18.94,22.78,2.83,-4.76,4.57},
	},
	Atlantic={
		stack=v(17.01,20.28,.03), pump=v(-12.90,10.25,-5.20),
		valves={v(-11.11,17.76,-.44),v(-11.11,17.76,.50)}, fit=true,
		drains={15.28,19.02,2.98,-4.52,4.58},
	},
	A5s={
		stack=v(10.56,18.90,.08), pump=v(6.44,9.09,-5.18),
		valves={v(-3.36,15.91,-.38),v(-3.36,15.91,.53)}, fit=true,
		drains={9.43,11.82,.44,-4.54,4.79},
	},
	A4b={
		stack=v(8.86,17.21,.22), pump=v(-10.13,6.06,-4.90),
		valves={v(-1.92,16.76,-.32),v(-1.16,16.76,-.32)},
		drains={7.87,10.31,.97,-4.59,4.79},
	},
	Porter={
		stack=v(11.21,15.58,.07), pump=v(-15.94,1.49,-3.97),
		-- The tall brass pair is the whistle. The two relief outlets are
		-- lower, outboard and slightly aft. Emit at the slotted ring
		-- below each cap, along the outward lean of its casting.
		valves={v(-6,12.43,-1.74),v(-6,12.43,1.90)},lean=math.rad(25),
		drains={9.98,12.43,1.16,-4.66,4.80},
	},
	Lady={
		stack=v(7.25,16.07,-.25), pump=v(-4.1,2.12,-3.76),
		valves={v(1.06,12.60,-.45),v(1.06,12.60,-.05)},
		drains={8.36,10.47,1.07,-4.59,4.09},
	},
	Dummy={stack=v(9.75,15.50,.10)},
	Percy={stack=v(10,13.33,.05)},
	["GE 44-ton"]={
		stack=v(4.70,17.52,.07), second=v(-4.71,17.52,.07),
		horn=v(2.82,18.40,.07), bell=v(.14,5.74,-4.32),
	},
	SW8={
		stack=v(5.48,19.13,-.05), horn=v(-11.53,19.19,-.06), bell=v(8.01,17.03,-.21),
	},
}
-- Stack extensions, spark arresters and film dressings are not uniform
-- even within a single class.
local stacks={
	["stock-001"]=v(20.70,20.67,-.11),
	["stock-034"]=v(20.70,20.22,-.11),
	["stock-035"]=v(20.70,20.22,-.11),
	["stock-037"]=v(20.70,19.60,-.11),
	["stock-027"]=v(21.33,22.16,.37),
	["stock-050"]=v(17.01,20.08,.03),
}

-- These models have a bare firebox top. Give each discharge a fixed
-- fitting instead of venting into empty space. RailRig welds them as body parts.
local function fitting(parent,objects,point)
	local function ring(y,height,width,color)
		local p=Instance.new("Part")
		p.Name="ReliefValve"
		p.Shape=Enum.PartType.Cylinder
		p.Size=v(height,width,width)
		p.Material=Enum.Material.Metal
		p.Color=color
		p.Anchored,p.Massless=true,true
		p.CanCollide,p.CanQuery,p.CanTouch=false,false,false
		p.CFrame=CFrame.new(point+Vector3.yAxis*y)*CFrame.Angles(0,0,math.pi/2)
		p.Parent=parent
		table.insert(objects,p)
	end
	ring(-.47,.92,.37,Color3.fromRGB(64,53,42))
	ring(-.26,.36,.49,Color3.fromRGB(149,105,54))
	ring(-.02,.10,.44,Color3.fromRGB(176,135,78))
end

return function(model,seat,base,first,last,objects)
	local id=model:GetAttribute("StockId")
	local o=assert(outlets[model:GetAttribute("RailCalibration")],id)
	local proxy=seat.Parent.GOING.CFrame
	local function port(key,point)
		seat:SetAttribute(key,proxy:PointToObjectSpace(base+point))
	end
	seat:SetAttribute("Calibrated",true)
	port("StackOffset",stacks[id] or o.stack)
	if o.second then port("SecondStack",o.second) end
	if o.bell then
		port("BellPort",o.bell)
	elseif not seat:GetAttribute("BellPort") then
		-- These four small engines have no modeled bell. Keep the existing
		-- fallback signal at the cab, within the silhouette.
		port("BellPort",seat.Position-base+v(1,2,0))
	end
	port("BrakePipePort",seat.Position-base+v(1,-1,0))
	for _,side in {-1,1} do
		port("RearShoe"..side,v(first.low-base.X,.26,3.30*side))
		port("FrontShoe"..side,v(last.high-base.X,.26,3.30*side))
	end
	seat:SetAttribute("NoseAxis",proxy:VectorToObjectSpace(Vector3.xAxis))
	if o.horn then port("WhistlePort",o.horn) return end
	local whistle=seat.Parent:FindFirstChild("Whistle Emitter")
	if whistle then port("WhistlePort",whistle.Position-base) end
	if seat:GetAttribute("RequiresHelper") then return end
	-- Use the slit below the whistle bell. On the two horizontal whistles
	-- the opening is on the end facing the valve. All axes are body-local.
	local family=model:GetAttribute("RailCalibration")
	local axis=Vector3.yAxis
	if family=="Porter" then
		port("WhistlePort",v(-5.30,14.02,.67))
	elseif family=="Atlantic" then
		port("WhistlePort",v(-6.76,18.27,.05))
	elseif family=="A4b" then
		axis=v(-.866,.18,.50).Unit
	elseif family=="J" then
		axis=v(.985,.174,0)
	end
	seat:SetAttribute("WhistleAxis",proxy:VectorToObjectSpace(axis))
	port("AirPumpPort",o.pump)
	for i,p in o.valves do
		port("SafetyValve"..i.."Port",p)
		if o.lean then
			local direction=v(0,math.cos(o.lean),math.sign(p.Z)*math.sin(o.lean))
			seat:SetAttribute("SafetyValve"..i.."Axis",proxy:VectorToObjectSpace(direction))
		end
		if o.fit then fitting(seat.Parent,objects,base+p) end
	end
	seat:SetAttribute("ValveCount",#o.valves)
	local rear,front,y,left,right=table.unpack(o.drains)
	port("CylinderPort",v((front+rear)*.5,y+1,(left+right)*.5))
	for _,side in {-1,1} do
		local z=if side<0 then left else right
		port("DrainPort"..side,v(front,y,z))
		port("RearDrainPort"..side,v(rear,y,z))
		seat:SetAttribute("DrainAxis"..side,proxy:VectorToObjectSpace(v(0,-.24,side)))
	end
end
