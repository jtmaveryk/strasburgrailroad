-- For the local Studio Play server only. Receives the archived Roblox binary from this project.
-- The server keeps the ten selected train templates under ServerStorage until Play stops.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.PlaceId==5690559708 and game.CreatorId==445190)
local storage=game.ServerStorage
local users=game.Players:GetPlayers()
assert(#users==1)
local user=users[1]
assert(not storage:FindFirstChild("RideOriginals") and not storage:FindFirstChild("RailTestImport"))
local queue=Instance.new("BindableFunction")
queue.Name="RailTestImport"
queue:SetAttribute("LocalArchive",true)
local capacity=26875216
local b=buffer.create(capacity)
local pos=0
local enc=game:GetService("EncodingService")
local serialize=game:GetService("SerializationService")
local names={"N&W Class J #611","SRC 90 Present Day","Hourly Coaches","Half Hourly Coaches","Santa Fe Coaches","BoxCar Freight Set","Mixed Freight Set","Empty FlatCar Freight Set Paradise","Mixed Freight Set Paradise","FlatCar Freight Set Paradise"}
local function mount()
 assert(not storage:FindFirstChild("RideOriginals") and pos==capacity)
 local list=serialize:DeserializeInstancesAsync(b)
 b=nil
 assert(#list==1)
 local bin=list[1]
 assert(bin.Name=="RailroadStock" and #bin:GetChildren()==101 and #bin:GetDescendants()==164532)
 local selected={}
 local n=0
 for _,name in names do
  local stock=storage.RailroadStock[name]
  assert(stock:GetAttribute("RailMeshVersion")==1 and not workspace:FindFirstChild(name))
  local id=stock:GetAttribute("StockId")
  local source=bin[name]
  assert(source:GetAttribute("StockId")==id and source:GetAttribute("StockBuild")==1 and not source:GetAttribute("RailMeshVersion"))
  selected[source]=true
  n+=1
 end
 local checked={}
 for _,m in bin:GetChildren() do
  if not selected[m] then m:Destroy() continue end
  local parts=0
  for _,p in m:GetDescendants() do if p:IsA("BasePart") then parts+=1 end end
  table.insert(checked,{id=m:GetAttribute("StockId"),parts=parts,name=m.Name})
 end
 assert(#bin:GetChildren()==10 and n==10)
 bin.Name="RideOriginals"
 bin:SetAttribute("LocalArchive",6105)
 bin.Parent=storage
 task.defer(function() queue:Destroy() end)
 return game.HttpService:JSONEncode(checked)
end
queue.OnInvoke=function(offset,s)
 if offset=="mount" then return mount() end
 if offset=="status" then return pos end
 assert(offset==pos and b and #s<=1048576)
 local chunk=enc:Base64Decode(buffer.fromstring(s))
 local count=buffer.len(chunk)
 assert(count>0 and pos+count<=capacity)
 buffer.copy(b,pos,chunk,0,count)
 pos+=count
 return pos
end
queue.Parent=storage
task.delay(600,function() if queue.Parent then queue:Destroy() b=nil end end)
return "ready"
