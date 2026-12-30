-- Read-only inventory of faint repeat textures in the converted stock.
assert(game.PlaceId==5690559708 and game.CreatorId==445190 and game:GetService("RunService"):IsStudio() and not game:GetService("RunService"):IsRunning())
local detailAssets = {
 ["rbxassetid://319943116"] = true,
 ["rbxassetid://10371675"] = true,
 ["rbxassetid://321649430"] = true,
}
local function measure(face,p)
 local s=p.Size
 local n=Vector3.FromNormalId(face):Abs()
 local xyz=(Vector3.one-n)*s
 local longest=math.max(xyz.X,xyz.Y,xyz.Z)
 local shortest=xyz.X+xyz.Y+xyz.Z-longest
 return longest,shortest
end
local function finishAllowed(v)
 if not v:IsA("Texture") or not detailAssets[v.Texture] or v.Transparency<.74 or v.Transparency>=1 then return false end
 local p=v.Parent
 if not p or not p:IsA("BasePart") or p.Transparency~=0 or p.Material==Enum.Material.Glass or p.Material==Enum.Material.Neon then return false end
 local major,minor=measure(v.Face,p)
 return major<=15 and minor<=5
end
local totals={}
local assets={}
local stock=game.ServerStorage.RailroadStock
for _,m in stock:GetChildren() do
 if not m:GetAttribute("StockBuild") then continue end
 local count,eligible,partCount=0,0,0
 local seen={}
 for _,v in m:GetDescendants() do
  if not v:IsA("Texture") or not v.Parent:IsA("BasePart") then continue end
  count+=1
  if not detailAssets[v.Texture] then continue end
  local a=assets[v.Texture] or {n=0,eligible=0,sizes={},alpha={},materials={},seen={}}
  assets[v.Texture]=a
  local p=v.Parent
  a.n+=1
  local major,minor=measure(v.Face,p)
  local bucket=(major<5 and "0-5" or major<10 and "5-10" or major<20 and "10-20" or "20+").." × "..(minor<1 and "0-1" or minor<3 and "1-3" or minor<5 and "3-5" or "5+")
  a.sizes[bucket]=(a.sizes[bucket] or 0)+1
  local t=tostring(math.round(v.Transparency*100))
  a.alpha[t]=(a.alpha[t] or 0)+1
  if not finishAllowed(v) then continue end
  eligible+=1 a.eligible+=1
  if not seen[p] then seen[p]=true partCount+=1 end
  a.materials[p.Material.Name]=(a.materials[p.Material.Name] or 0)+1
 end
 if count>0 then totals[m:GetAttribute("StockId")]={count,eligible,partCount} end
end
return game.HttpService:JSONEncode({totals=totals,assets=assets})
