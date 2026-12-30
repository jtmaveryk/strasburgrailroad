-- Studio Play Solo client with a stopped Rail Drive 765 on open level track.
-- Moves the test avatar. Keep the overhead area and sides clear.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning() and #game.Players:GetPlayers()==1)
local char=game.Players.LocalPlayer.Character
local hum=char.Humanoid
local m=workspace["765"]
assert(not hum.SeatPart and m:GetAttribute("RailDrive") and not m:GetAttribute("RailMoving"))
local before=char:GetPivot()
local function verify()
	local n=0
	for _,o in m:GetDescendants() do if o:IsA("BasePart") and o.CanCollide then
	 n+=1
	 local root=if o:IsDescendantOf(m.Tender) then m.RailTender else m.RailEngine
	 assert(o.AssemblyRootPart==root and not o.Anchored and o.Massless and not o.CanTouch and o:IsA("Part") and o.Shape==Enum.PartType.Block,o:GetFullName())
	end end
	assert(n==31)
	local rp=RaycastParams.new()
	rp.FilterDescendantsInstances={char}
	rp.RespectCanCollide=true
	local rows={}
	local function stand(p,x,z)
	 local start=p.CFrame:PointToWorldSpace(Vector3.new(x or 0,p.Size.Y*.5+3.9,z or 0))
	 char:PivotTo(CFrame.new(start))
	 local root=hum.RootPart
	 root.AssemblyLinearVelocity=Vector3.zero
	 task.wait(.75)
	 local hit=workspace:Raycast(root.Position,-Vector3.yAxis*6,rp)
	 assert(hit and hit.Instance==p and hum.FloorMaterial~=Enum.Material.Air,p.Name)
	 table.insert(rows,{p.Name,hit and hit.Instance.Name or "miss",hum:GetState().Name,math.round((root.Position.Y-start.Y+3.9)*100)/100,hum.FloorMaterial.Name})
	end
	stand(m["Cab roof"])
	stand(m["Boiler crown"])
	stand(m.Tender["Coal bunker"])
	stand(m.Tender["Tender deck"],-16)
	stand(m["Running board"])
	stand(m["Pilot beam"],0,4)
	stand(m.Gangway)
	stand(m["Cab floor"],-.8)
	local results={}
	for _,row in {{m.Chassis,1},{m.Tender["Tender deck"],-1},{m["Cab floor"],1},{m.Cylinders,-1},{m["Drawbar cover"],1}} do
	 local block,sign=row[1],row[2]
	 local f=block.CFrame
	 local start=f:PointToWorldSpace(Vector3.new(0,5-f.Y,sign*11))
	 char:PivotTo(CFrame.lookAt(start,start-f.ZVector*sign))
	 hum.RootPart.AssemblyLinearVelocity=Vector3.zero
	 task.wait(.3)
	 local now=os.clock()
	 repeat game:GetService("RunService").RenderStepped:Wait() hum:Move(-f.ZVector*sign,false) until os.clock()-now>1.1
	 hum:Move(Vector3.zero,false)
	 local endPos=f:PointToObjectSpace(hum.RootPart.Position)
	 assert(sign*endPos.Z>=block.Size.Z/2 and sign*endPos.Z<block.Size.Z/2+2,block.Name)
	 table.insert(results,{block.Name,sign*endPos.Z,block.Size.Z/2,hum.RootPart.Position.Y})
	end
	return game.HttpService:JSONEncode({boxes=n,standing=rows,walking=results})
end
local ok,result=pcall(verify)
hum:Move(Vector3.zero,false)
char:PivotTo(before)
assert(ok,result)
return result
