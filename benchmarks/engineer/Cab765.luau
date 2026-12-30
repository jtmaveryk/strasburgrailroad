-- Studio Edit. Test motors and Rail Drive on 765 without spawning in the yard.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local e=game.ServerStorage.RailroadStock["765"]
local function verifyCab(model)
 assert(model:GetAttribute("NKP765Cab")==1 and model:GetAttribute("RailDrive"))
 local h=model.AHandle
 local seat=model["GUI Drive"].Drive
 local V=Vector3.new
 local eye=seat.CFrame*CFrame.new(seat:GetAttribute("CabEye"))
 local j=h.WhistleLever
 local w=j.Part1
 assert(w==model.WhistleLever.PrimaryPart and w.Name=="NKP_WhistleLever")
 local function gripPoint(joint,angle)
  local p=joint.Part1
  local pivot=joint.Part0.CFrame*joint.C0
  assert(((p.CFrame*joint.C1).Position-pivot.Position).Magnitude<.001)
  return pivot*CFrame.Angles(0,0,-angle)*joint.C1:Inverse()*p.CabGrip.Position
 end
 local last=math.huge
 for i=0,20 do
  local angle=seat:GetAttribute("WhistleThrow")*i/20
  local actual=gripPoint(j,angle)
  local drag=j.Part0.CFrame*j.C0*CFrame.Angles(0,0,-angle)*seat:GetAttribute("WhistleGripOffset")
  assert((actual-drag).Magnitude<.001 and actual.Y<last, "whistle drag "..i)
  last=actual.Y
 end
 assert(w.CabGrip.WorldPosition.Y-last>1.1)
 local previous=math.huge
 for i=0,8 do
  local p=gripPoint(h.Throttle,i*.086)
  local q=eye:PointToObjectSpace(p)
  assert(p.X<previous and q.Z < -1 and math.atan2(q.Y,-q.Z)<.44,"throttle notch "..i)
  previous=p.X
 end
 local truck=model["Trailing truck"]
 local bottoms={}
 for i=0,1 do
  local name="Trail"..i
  local axle=model[name.." axle"]
  local center=axle.AHandle.Position
  local tire=axle["NKP_"..name.."_Rim"]
  local wheel=axle["NKP_"..name]
  assert((center-tire.Position).Magnitude<.002 and (center-wheel.Position).Magnitude<.002)
  assert(math.abs(wheel.Size.Y-(4.656+i*.32))<.002)
  assert((tire.Size/tire.MeshSize-wheel.Size/wheel.MeshSize).Magnitude<.001)
  local matched=false
  for _,p in truck:GetDescendants() do
   if p.Name=="Bearing" and (center-p.Position).Magnitude<.002 then matched=true end
  end
  assert(matched)
  local colliders=0
  for _,p in axle:GetChildren() do
   if p.Name=="Collider" then
    colliders+=1
    assert(math.abs(p.Size.Y-(4.354+i*.32))<.002)
    assert(math.abs(p.Position.Y-p.Size.Y*.5-1.264)<.002)
   end
  end
  assert(colliders==2)
  bottoms[i]=center.Y-wheel.Size.Y*.5
 end
 assert(math.abs(bottoms[0]-bottoms[1])<.002)
 for _,name in {"Lead","Trail0","Trail1"} do
  local rim=model[name.." axle"]["NKP_"..name.."_Rim"]
  assert(rim.SurfaceAppearance.Color==Color3.fromRGB(21,24,29))
 end
 for i=0,3 do
  assert(model:FindFirstChild("NKP_Driver"..i.."_Rim",true).SurfaceAppearance.Color==Color3.new(1,1,1))
 end
 local copy=model:Clone()
 local ok,msg=pcall(function()
  local s=copy["GUI Drive"].Drive
  local rail=require(game.ServerScriptService.RailDrive90)
  local d=rail.new(copy,s,s.Parent.GOING)
  local axles=0
  for _,j in copy.RailTrailing:GetChildren() do
   if j.Name=="RailAxle" then
    axles+=1
    assert(math.abs(j:GetAttribute("Radius")-j.Part1.Parent.Collider.Size.Y*.5)<.0001)
   end
  end
  assert(axles==2)
  for _,n in {"Manifold","Lining","DialTrim","BackheadFittings","Quadrant"} do
   local p=copy["NKP_"..n]
   assert(p:FindFirstChildOfClass("WeldConstraint").Part0==copy.RailEngine and not p.CanCollide)
  end
  for _,v in {-10,10} do
   for i=1,40 do assert(d:move(v,v,.1)) end
   assert(d:move(0,0,.1))
   assert(math.abs(d.distance-(if v<0 then -40 else 0))<.01)
  end
 end)
 copy:Destroy()
 assert(ok,tostring(msg))
end
local function checkDrag(model)
 local seat=model["GUI Drive"].Drive
 local function attr(k,f) return seat:GetAttribute(k) or f end
 local camera={ViewportSize=Vector2.new(1296,764)}
 function camera:WorldToViewportPoint(p)
  local q=self.CFrame:PointToObjectSpace(p)
  local w,h=self.ViewportSize.X,self.ViewportSize.Y
  local f=-h/(2*q.Z*math.tan(math.rad(35)))
  return Vector3.new(w*.5+q.X*f,h*.5-q.Y*f,-q.Z)
 end
 local workspace={CurrentCamera=camera}
 local code=game.ServerStorage.EngineerV2Cab.CabControls.Source:gsub("\r","")
 assert(code:find([==[local function whistlePath()
		local camera=workspace.CurrentCamera
		local handle=model:FindFirstChild("AHandle")
		local joint=handle and handle:FindFirstChild("WhistleLever")
		local offset=seat:GetAttribute("WhistleGripOffset")
		local path={}
		if camera and joint and joint.Part0 and offset then
			local pivot=joint.Part0.CFrame*joint.C0
			local travel=attr("WhistleThrow",.34)
			for n=0,20 do
				local pt=camera:WorldToViewportPoint(pivot*CFrame.Angles(0,0,-travel*n/20)*offset)
				if pt.Z<=0 then break end
				path[n]=Vector2.new(pt.X,pt.Y)
			end
		end
		if model:GetAttribute("NKP765Cab") then
			-- When looking up at the loop the lower end of its stroke can
			-- pass below the viewport. Keep full travel within reach.
			local height=camera and camera.ViewportSize.Y or 600
			local room=math.max(48,height-(path[0] and path[0].Y or 0)-32)
			if not path[20] or path[20].Y-path[0].Y<48 then
				local step=math.min(room,math.clamp(height*.24,88,170))/20
				for n=0,20 do path[n]=Vector2.new(0,step*n) end
			elseif path[20].Y-path[0].Y>room then
				local scale=room/(path[20].Y-path[0].Y)
				for n=1,20 do path[n]=path[0]+(path[n]-path[0])*scale end
			end
		elseif not path[20] or (path[20]-path[0]).Magnitude<48 then
			for n=0,20 do path[n]=Vector2.new(4,-3)*n end
		end
		return path
	end]==],1,true),"update embedded projection test")
 local function whistlePath()
		local camera=workspace.CurrentCamera
		local handle=model:FindFirstChild("AHandle")
		local joint=handle and handle:FindFirstChild("WhistleLever")
		local offset=seat:GetAttribute("WhistleGripOffset")
		local path={}
		if camera and joint and joint.Part0 and offset then
			local pivot=joint.Part0.CFrame*joint.C0
			local travel=attr("WhistleThrow",.34)
			for n=0,20 do
				local pt=camera:WorldToViewportPoint(pivot*CFrame.Angles(0,0,-travel*n/20)*offset)
				if pt.Z<=0 then break end
				path[n]=Vector2.new(pt.X,pt.Y)
			end
		end
		if model:GetAttribute("NKP765Cab") then
			-- When looking up at the loop the lower end of its stroke can
			-- pass below the viewport. Keep full travel within reach.
			local height=camera and camera.ViewportSize.Y or 600
			local room=math.max(48,height-(path[0] and path[0].Y or 0)-32)
			if not path[20] or path[20].Y-path[0].Y<48 then
				local step=math.min(room,math.clamp(height*.24,88,170))/20
				for n=0,20 do path[n]=Vector2.new(0,step*n) end
			elseif path[20].Y-path[0].Y>room then
				local scale=room/(path[20].Y-path[0].Y)
				for n=1,20 do path[n]=path[0]+(path[n]-path[0])*scale end
			end
		elseif not path[20] or (path[20]-path[0]).Magnitude<48 then
			for n=0,20 do path[n]=Vector2.new(4,-3)*n end
		end
		return path
	end
 local eye=seat.CFrame*CFrame.new(seat:GetAttribute("CabEye"))
 for _,pitch in {.81,1.1,1.28} do
  camera.CFrame=eye*CFrame.Angles(pitch,0,0)
  local arc=whistlePath()
  assert(arc[0].Y>0 and arc[20].Y<=camera.ViewportSize.Y-31.98 and arc[20].Y-arc[0].Y>250)
  for i=1,20 do assert(arc[i].Y>arc[i-1].Y) end
 end
 
end
verifyCab(e)
checkDrag(e)
return "765 cab travel, drag projection, wheel datums, axle radii, welds and Rail Drive movement passed"
