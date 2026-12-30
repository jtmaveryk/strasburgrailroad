-- Offline preparation only. Call balance(copy) on a detached, freshly cloned template
-- before staging it in ServerStorage. Discard the copy if an assertion fails.
-- Does not add joints, scripts, body movers or client/network ownership changes.
local function balance(copy)
	local id=copy:GetAttribute("StockId")
	local expected={["stock-026"]={14,60},["stock-029"]={18,76},["stock-056"]={10,48},
		["stock-028"]={6,24}}
	if not expected[id] or copy:GetAttribute("RideBalance") then return end
	assert(not copy.Parent and copy:IsA("Model"),"Prepare an unparented copy")
	assert(not copy:FindFirstChildWhichIsA("VehicleSeat",true),"Powered stock excluded")
	local trucks,wheels,moved,errorSum=0,0,0,0
	local function density(part,value,soft)
		local f=part.CurrentPhysicalProperties
		part.CustomPhysicalProperties=PhysicalProperties.new(value,f.Friction,
			soft and 0 or f.Elasticity,f.FrictionWeight,soft and 100 or f.ElasticityWeight,
			f.AcousticAbsorption)
	end
	local function transfer(from,parts,share,soft)
		assert(not from.Massless and #parts>0)
		local old=from.Mass
		local targetMass=0
		for _,p in parts do
			assert(not p.Massless and p.Mass>0)
			targetMass+=p.Mass
		end
		local scale=1+share*old/targetMass
		local delta=-targetMass
		for _,p in parts do
			density(p,math.min(100,p.CurrentPhysicalProperties.Density*scale),soft)
			delta+=p.Mass
		end
		density(from,from.CurrentPhysicalProperties.Density*(1-delta/old),false)
		errorSum+=math.abs(from.Mass-old+delta)
		moved+=delta
	end
	if id=="stock-028" then
		-- Fixed freight wheel cylinders share the truck assembly. Lower part of the
		-- upper ballast equally into each truck. Keep friction and rebound unchanged.
		for _,car in copy:GetChildren() do
			if not car:IsA("Model") then continue end
			local body,holders,cylinders=nil,{},{}
			for _,p in car:GetDescendants() do
				if not p:IsA("BasePart") or p.Massless then continue end
				if p.Name=="Truck Holder" then
					table.insert(holders,p)
				elseif p.Name=="Collider" and p:IsA("Part") and p.CanCollide and p.Shape==Enum.PartType.Cylinder and p.Size.Y<5 then
					table.insert(cylinders,p)
				elseif p.Name=="Collider" and p.Mass>50000 then
					assert(not body)
					body=p
				end
			end
			assert(body and #holders==2 and #cylinders==8)
			transfer(body,holders,.35,false)
			trucks+=#holders
			wheels+=#cylinders
		end
	else
		-- Free coach axles have working hinges. Move up to 3% of their own truck
		-- ballast into their wheel cylinders and suppress contact bounce there only.
		for _,handle in copy:GetDescendants() do
			if handle.Name~="AHandle" or not handle:IsA("BasePart") then continue end
			local cylinders,hinges={},0
			for _,p in handle.Parent:GetDescendants() do
				if p:IsA("Part") and p.Name=="Wheel Collide" and p.CanCollide then
					assert(p.Shape==Enum.PartType.Cylinder)
					table.insert(cylinders,p)
				elseif p:IsA("HingeConstraint") and p.Name=="VS2Hinge" then
					assert(p.ActuatorType==Enum.ActuatorType.None and p.Attachment0.Parent==handle
						and p.Attachment1.Parent.Name=="Wheel Collide")
					hinges+=1
				end
			end
			assert((hinges==2 or hinges==3) and #cylinders==2*hinges)
			transfer(handle,cylinders,.03,true)
			trucks+=1
			wheels+=#cylinders
		end
	end
	assert(trucks==expected[id][1] and wheels==expected[id][2] and errorSum<.25)
	copy:SetAttribute("RideBalance",1)
	return {trucks=trucks,wheels=wheels,moved=moved,massError=errorSum}
end
return balance
