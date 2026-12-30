-- Edit only. Keep the 90 backup. The 765 spawns exclusively in Rail Drive.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local ss=game.ServerStorage
local stock=ss.RailroadStock
local old=stock["765"]
local v2=stock["90 (Engineer V2)"]
local button=ss.BerkshireV2Button
assert(not ss:FindFirstChild("RailDriveRollback") and not ss:FindFirstChild("Rail765Button"))
assert(button.Model.Value==old and ss.EngineerV2Button.Model.Value==v2)
assert(old:HasTag("Berkshire765") and not old:GetAttribute("RailDrive"))
local m=old:Clone()
local active=button:Clone()
active.Name="Rail765Button"
active.Text="NKP 765 (Rail Drive)"
active.Model.Value=m
m:SetAttribute("RailDrive",true)
m:SetAttribute("StockWeldRecipe",nil)
m.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
local drive=m["GUI Drive"].Drive
drive:SetAttribute("CabRailroad","N I C K E L  P L A T E   /   RAIL DRIVE")
local base=m["Driver0 axle"].AHandle.Position-Vector3.yAxis*m:GetAttribute("DriverRadius")
local joints=0
for _,o in m:GetDescendants() do
	if o:IsA("Motor6D") then
		joints+=1
	elseif o:IsA("Constraint") and not o:IsA("RopeConstraint") then
		o:Destroy()
	elseif o:IsA("BasePart") and (o.Name=="Glider" or o.Name=="Collider" or o.Name=="Bearing") then
		o.CanCollide,o.CanTouch,o.CanQuery=false,false,false
	elseif o.Name=="VehicleSeat2 Configuration" then
		o:SetAttribute("MotorVariant",nil)
	end
end
assert(joints==50)
for _,port in {m.Connect,m.Tender.Connect} do
	local face=Vector3.new(port.Position.X,base.Y+34.5*6.4/56,base.Z)
	port.CFrame+=face-port.Position
	port.Attachment.Position=Vector3.new(0,0,.525)
	port.RopeConstraint.Attachment1=port.Attachment
	port.StaticCasting.Value.Transparency=1
	port.StaticCasting.Value.CanQuery=false
end
local archive=Instance.new("Folder")
archive.Name="RailDriveRollback"
archive.Parent=ss
for _,obj in {v2,ss.EngineerV2Button} do obj.Parent=archive end
m.Parent=stock
active.Parent=ss
assert(active.Model.Value==m and m:GetAttribute("RailDrive"))
button:Destroy()
old:Destroy()
ss.Rail90Button.Text="90 (Rail Drive)"
