local paradise = {
	["Empty FlatCar Freight Set Paradise"] = "Paradise 1",
	["Mixed Freight Set Paradise"] = "Paradise 2",
	["FlatCar Freight Set Paradise"] = "Paradise 3",
}

local function getBerth(board, template)
	if board.Name == "Paradise Freight Spawner" then
		local key = paradise[template.Name]
		return key and board.Parent:FindFirstChild(key)
	end
	local track = template:FindFirstChild("Track")
	local selector = board.ClickDetector.Script.ScreenGui.ViewportFrame.Script
	local ref = track and selector:FindFirstChild(track.Value)
	return ref and ref:IsA("ObjectValue") and ref.Value
end

local out={}
local function vector(p) return {p.X,p.Y,p.Z} end
for _,board in workspace.Spawners:GetChildren() do
 for _,ref in board:GetDescendants() do
  if ref:IsA("ObjectValue") and ref.Name=="Model" and ref.Value then
   local m=ref.Value
   local b=getBerth(board,m)
   if not b then continue end
   local cf,size=m:GetBoundingBox()
   local min,max=Vector3.one*1e7,-Vector3.one*1e7
   local count=0
   for _,o in m:GetDescendants() do
    if o:IsA("BasePart") and o.CanCollide and (o.Name=="Glider" or o.Name=="Gliders" or o.Name=="Wheel Collide" or o.Name=="Collider") then
     min=min:Min(o.Position) max=max:Max(o.Position) count+=1
    end
   end
   local center=if count>0 then (min+max)/2 else cf.Position
   local regular=b.Size.X>b.Size.Z
   local localpos=b.CFrame:PointToObjectSpace(center)
   table.insert(out,{m:GetAttribute("StockId"),m.Name,board.Name,b.Name,vector(b.Position),vector(b.Size),vector(center),if regular then localpos.Z else localpos.X,count})
  end
 end
end
return game.HttpService:JSONEncode(out)
