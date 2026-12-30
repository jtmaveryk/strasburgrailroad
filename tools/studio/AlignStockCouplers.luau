-- Standard 34.5 inch knuckle center at the game's 6.4 stud running gauge.
local target=34.5*6.4/56
local plans={}
local missing={}
for _,m in game.ServerStorage.RailroadStock:GetChildren() do
	local wheels,ports={},{}
	local narrow=m.Name=="Cagney #3" or m.Name=="Coaches"
	for _,p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Name=="Connect" and p:GetAttribute("StockCoupler") then table.insert(ports,p)
		elseif p:IsA("Part") and (p.CanCollide or (m:HasTag("Berkshire765") and p.Name=="Collider"))
			and p.Shape==Enum.PartType.Cylinder and p.Size.Y>(if narrow then .65 else 2)
			and p.Size.X>(if narrow then .2 else .28) and math.abs(p.CFrame.RightVector.Y)<.06 and not p.Name:find("Glider") then table.insert(wheels,p) end
	end
	for _,port in ports do
		local own=port.Attachment
		local dir=port.CFrame.ZVector*math.sign(own.Position.Z)
		local ref=port:FindFirstChild("StaticCasting")
		local casting=ref and ref.Value
		local frame=CFrame.lookAlong(port.Position,dir)
		local function pair(sign)
			local score=math.huge
			local picked
			for _,wheel in wheels do
				if math.abs(wheel.CFrame.RightVector:Dot(dir))>.13 then continue end
				local pt=frame:PointToObjectSpace(wheel.Position)
				if pt.Z*sign<.3 or math.abs(pt.Z)>32 then continue end
				local wide=wheel.Size.X>6.5 and math.abs(pt.X)<.7
				local spacing=if narrow then 1.1 else 3.4
				if not wide and math.abs(math.abs(pt.X)-spacing)>.7 then continue end
				local center=if wide then wheel.Position else nil
				if not wide then
					for _,other in wheels do
						local mate=frame:PointToObjectSpace(other.Position)
						if pt.X*mate.X<0 and math.abs(mate.Z-pt.Z)<.35 and math.abs(mate.Y-pt.Y)<.22
							and math.abs(mate.X+pt.X)<1.4 and math.abs(wheel.Size.Y-other.Size.Y)<.1 then
							center=(wheel.Position+other.Position)*.5 break
						end
					end
				end
				if center and math.abs(pt.Z)<score and wheel.Position.Y-math.min(wheel.Size.Y,wheel.Size.Z)*.5<port.Position.Y then
					local floor=center.Y-math.min(wheel.Size.Y,wheel.Size.Z)*.5
					local pos=frame:PointToObjectSpace(center)
					score=math.abs(pt.Z)
					picked={floor=floor,lateral=pos.X,center=center}
				end
			end
			return picked
		end
		local g=pair(1) or pair(-1)
		if m.Name=="BoxCar Freight Set" and port.Position.X>-945 then
			for _,v in m:GetDescendants() do
				if v.Name=="N5bGlider" and v.Size.X>8 and math.abs(v.Position.X-port.Position.X)<12 then
					g={floor=v.Position.Y-v.Size.Y*.5,lateral=frame:PointToObjectSpace(v.Position).X}
				end
			end
		end
		if not g then table.insert(missing,m.Name) continue end
		local height=if narrow then 1.0 else target
		local face=port.Position+frame.RightVector*g.lateral
		face=Vector3.new(face.X,g.floor+height,face.Z)
		local guided=m:GetAttribute("RailDrive")
		if guided and m:GetAttribute("RailCoachSet") then
			local unit=port
			while unit.Parent~=m do unit=unit.Parent end
			local y=math.huge
			local z,n=0,0
			for _,w in wheels do if w:IsDescendantOf(unit) and math.abs(w.CFrame.RightVector.Z)>.95 then y=math.min(y,w.Position.Y-w.Size.Y*.5) z+=w.Position.Z n+=1 end end
			face=Vector3.new(port.Position.X,y+height,z/n)
		elseif guided and m:HasTag("Berkshire765") then
			local wheel=m["Driver0 axle"].AHandle
			face=Vector3.new(port.Position.X,wheel.Position.Y-m:GetAttribute("DriverRadius")+height,wheel.Position.Z)
		elseif guided then
			local engine=m.Model.Locomotive
			local axle=engine["Eccentric Axle"].Wheel
			face=Vector3.new(port.Position.X,axle.Position.Y-3.2+height,if port:IsDescendantOf(engine) then axle.Position.Z else g.center.Z)
		end
		table.insert(plans,{port=port,cf=frame,face=face,casting=casting,dir=dir,guided=guided,model=m,narrow=narrow})
	end
end
assert(#missing==0 and #plans>0,"Incomplete coupler survey")
for _,d in plans do
	assert((d.face-d.port.Position).Magnitude<.9,d.model.Name)
end
for _,d in plans do
	local port=d.port
	local own=port.Attachment
	if d.guided then
		local marker=port:FindFirstChild("WheelTruck")
		local pose=marker and marker.WorldCFrame
		port.CFrame+=d.face-port.Position
		if marker then marker.WorldCFrame=pose end
		own.Position=Vector3.new(0,0,math.sign(own.Position.Z)*.525)
	else
		-- Retain both the legacy touch envelope and its original reach.
		own.WorldPosition=d.face+d.dir*math.abs(own.Position.Z)
		if d.casting then
			local shift=d.face-d.casting.Position
			d.casting.CFrame+=shift-d.dir*shift:Dot(d.dir)
		end
	end
end
local storage=game:GetService("ReplicatedStorage")
if not storage:FindFirstChild("CouplerAudio") then
	local remote=Instance.new("RemoteEvent")
	remote.Name="CouplerAudio"
	remote.Parent=storage
end
