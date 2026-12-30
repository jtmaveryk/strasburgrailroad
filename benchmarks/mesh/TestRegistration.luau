-- Kill a temporary coach set after the first car registers. Never touch existing trains.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.PlaceId==5690559708)
local server=game.ServerScriptService
local storage=game.ServerStorage
local retirement=require(server.StockRetirement)
local factory=require(server.StockFactory)
for _,m in workspace:GetChildren() do assert(not m:GetAttribute("StockId"),"Test lane is in use") end
local result={}
local function sample(id,mode)
 local template
 for _,m in storage.RailroadStock:GetChildren() do if m:GetAttribute("StockId")==id then template=m:Clone() end end
 assert(template)
 template:SetAttribute("CancelTrial",mode)
 local current
 local receipt={id=id,mode=mode,entries=0,modelCount=0,confirm=0}
 local before=workspace.ChildAdded:Connect(function(m)
  if m:GetAttribute("CancelTrial")~=mode or m:GetAttribute("StockId")~=id then return end
  current=m
  receipt.entries+=1
  for _,c in m:GetChildren() do if c:IsA("Model") then receipt.modelCount+=1 end end
  if mode=="cancel" then m:Destroy() end
 end)
 local ok,train,why=pcall(factory.spawn,template,nil,function()
  receipt.confirm+=1
  if mode=="deny" then return "Track occupied" end
 end)
 if not ok then why=tostring(train):sub(-160) train=nil end
 before:Disconnect()
 receipt.success=ok
 receipt.message=why
 if current and current.Parent then current:Destroy() end
 if train and train.Parent then train:Destroy() end
 template:Destroy()
 task.wait(.5)
 receipt.cleaned=not current or (not current.Parent and not retirement.tracked(current))
 receipt.pass=receipt.cleaned and receipt.confirm==1 and not train and (
  mode=="deny" and ok and why=="Track occupied" and not current or
  mode=="cancel" and not ok and receipt.entries==1 and receipt.modelCount==1 and why:find("removed during registration",1,true)~=nil)
 table.insert(result,receipt)
end
for _,n in {"stock-026","stock-029","stock-056"} do
 sample(n,"deny")
 sample(n,"cancel")
end
return game.HttpService:JSONEncode(result)
