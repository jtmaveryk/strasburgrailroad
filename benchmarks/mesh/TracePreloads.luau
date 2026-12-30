-- Studio Play server. Replace the last table with numeric asset IDs from both preload callback logs.
-- Only inspects existing properties. Never requests, replaces or clears a resource.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.PlaceId==5690559708)
local storage=game.ServerStorage
local targets={"416350030"}
local found={}
for _,id in targets do
 assert(id:match("^%d+$"))
 found[id]={}
end
local function check(part,model,prop,source)
 local v=part[prop]
 if type(v)~="string" or v=="" then return end
 for id in v:gmatch("%d+") do
  local records=found[id]
  if not records then continue end
  local key=model:GetAttribute("StockId")
  local tag=source.."/"..key.."/"..part.ClassName.."."..prop
  local result=records[tag]
  if not result then
   result={source=source,id=key,property=prop,kind=part.ClassName,name=model.Name,
    example=part:GetFullName(),value=v,count=0}
   records[tag]=result
  end
  result.count+=1
 end
end
for _,source in {"RailroadStock","RideOriginals","RenderOriginals"} do
 local lib=assert(storage:FindFirstChild(source))
 for i,model in lib:GetChildren() do
  if not model:IsA("Model") or not model:GetAttribute("StockId") then continue end
  for _,item in model:GetDescendants() do
   if item:IsA("Decal") then check(item,model,"Texture",source)
   elseif item:IsA("MeshPart") then
    check(item,model,"TextureID",source)
    check(item,model,"MeshId",source)
   elseif item:IsA("SpecialMesh") then
    check(item,model,"TextureId",source)
    check(item,model,"MeshId",source)
   elseif item:IsA("ImageLabel") or item:IsA("ImageButton") then check(item,model,"Image",source)
   elseif item:IsA("SurfaceAppearance") then
    for _,k in {"ColorMap","NormalMap","MetalnessMap","RoughnessMap"} do check(item,model,k,source) end
   end
  end
  if i%8==0 then task.wait() end
 end
end
return game:GetService("HttpService"):JSONEncode(found)
