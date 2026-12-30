-- Studio Play Server, no live train on the test track. Exercise only
-- disposable copies of the switch controls with the original scripts.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.PlaceId==5690559708)
local lib=game.ServerStorage.RailroadStock
local archive=game.ServerStorage.RideOriginals
local rows={}
local function trial(s,scope)
 local box=s.Parent
 local shell=Instance.new("Model")
 shell.Name="Railroad switch fixture"
 local result={scope=scope,stock=box:GetFullName(),cases={}}
 local ok,why=pcall(function()
  local state=box.isSwitched:Clone() state:ClearAllChildren() state.Parent=shell
  local origin=box.N:FindFirstChildWhichIsA("BasePart").Position
  local pos=Vector3.new(-2600,1500,2750)
  for _,key in {"N","R"} do
   local group=Instance.new("Model") group.Name=key group.Parent=shell
   for _,v in box[key]:GetChildren() do
    if v:IsA("BasePart") then
     local p=v:Clone()
     p:ClearAllChildren() p.Anchored=true
     p.CFrame=(v.CFrame-origin)+pos
     p.Parent=group
    end
   end
  end
  local code=s:Clone() code:ClearAllChildren() code.Parent=shell
  assert(code.Enabled)
  shell.Parent=workspace
  task.wait(.18)
  for _,selection in {true,false,true,false} do
   state.Value=selection
   task.wait(.17)
   local chosen=if selection then "R" else "N"
   local r={side=chosen,physical={},mesh=0,weight=0,hiddenContact=0,wrong=0,sound=0}
   for _,mode in {"N","R"} do
    local active=mode==chosen
    for _,p in shell[mode]:GetChildren() do
     if not p:IsA("BasePart") then continue end
     if p.CanCollide then
      table.insert(r.physical,("%s %s %.3f %.3f %.3f"):format(mode,p.ClassName,p.Size.X,p.Size.Y,p.Size.Z))
     end
     if p.Name=="DetailMass" then
      r.weight+=1
      if p.CanCollide or p.CanQuery or p.CanTouch or p.Transparency<1 then r.wrong+=1 end
     elseif p:GetAttribute("RailMeshParts") then
      r.mesh+=1
      if p.CanCollide or p.CanQuery or p.CanTouch or (p.Transparency==0)~=active then r.wrong+=1 end
     elseif p:GetAttribute("RailSwitchContact") then
      r.hiddenContact+=1
      if p.CanCollide~=active or p.Transparency<1 then r.wrong+=1 end
     elseif p.CanCollide~=active or (p.Transparency==0)~=active then r.wrong+=1 end
    end
   end
   for _,x in shell:GetDescendants() do if x:IsA("Sound") then r.sound+=1 end end
   table.sort(r.physical)
   table.insert(result.cases,r)
  end
 end)
 shell:Destroy() result.cleaned=shell.Parent==nil
 if not ok then result.error=tostring(why) end
 table.insert(rows,result)
end
for _,area in {workspace,lib,archive} do
 if not area then continue end
 local contacts={}
 for _,s in area:GetDescendants() do
  if not s:IsA("Script") or not s.Enabled or s.Name~="Switch" then continue end
  if s.Parent:FindFirstChild("isSwitched") and s.Parent:FindFirstChild("N") and s.Parent:FindFirstChild("R") then
   local id
   if area~=workspace then
    local m=s.Parent
    while m and m.Parent~=area do m=m.Parent end
    id=m and m:GetAttribute("StockId")
   end
   if id and (id=="stock-094" or id=="stock-095" or id=="stock-041" or id=="stock-042") then
    table.insert(contacts,{s,area.Name.."/"..id})
   elseif area==workspace and (s:GetAttribute("OriginalEnableSound") or s.Parent.Name=="Door" or s.Parent.Name=="Switch" or s:IsDescendantOf(workspace.Scenery["Vehicle Shop"])) then
    table.insert(contacts,{s,"map"})
   end
  end
 end
 for _,c in contacts do trial(c[1],c[2]) end
end
return game.HttpService:JSONEncode(rows)
