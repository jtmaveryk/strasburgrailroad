local function confirmedSounds(reasons,commit)
 local items,logs={},{}
 local function scan(root,group,id,model)
  for _,s in root:GetDescendants() do
   if not s:IsA("Sound") or s.SoundId=="" then continue end
   local key=s.SoundId:match("rbxassetid://(%d+)") or s.SoundId:match("id=(%d+)")
   if not key or not reasons[key] then continue end
   assert(not s:GetAttribute("OriginalSoundId") and not s:GetAttribute("SoundFailure"))
   assert(not items[s] and not s.IsLoaded)
   items[s]=true
   table.insert(logs,{source=s.SoundId,playing=s.Playing,path=s:GetFullName(),stock=id,area=group,name=model.Name,reason=reasons[key]})
  end
 end
 for _,m in lib:GetChildren() do scan(m,if m:GetAttribute("StockBuild") then "active" else "catalog",m:GetAttribute("StockId"),m) end
 for i,m in session.roots do scan(m,session.meta[i].mode,session.meta[i].id,m) end
 local other={}
 for _,root in {workspace,game.ServerStorage,game.ReplicatedStorage,game.SoundService,game.StarterGui,game.StarterPlayer} do
  for j,s in root:GetDescendants() do
   if s:IsA('Sound') and s.SoundId~="" and not items[s] and not (session.rideFolder and s:IsDescendantOf(session.rideFolder)) then
    local key=s.SoundId:match("rbxassetid://(%d+)") or s.SoundId:match("id=(%d+)")
    if reasons[key] then
     if s:IsDescendantOf(game.ServerStorage["Museum Interior"]) and (key=="263097421" or key=="188608071" or key=="1029582578") then
      assert(not s:GetAttribute("OriginalSoundId") and not s:GetAttribute("SoundFailure") and not s.IsLoaded)
      items[s]=true
      table.insert(logs,{source=s.SoundId,playing=s.Playing,path=s:GetFullName(),stock="museum-audio",area="stored",name=s.Name,reason=reasons[key]})
     else table.insert(other,{s:GetFullName(),key,s.IsLoaded}) end
    end
   end
   if j%25000==0 then task.wait() end
  end
 end
 if commit then
  assert(#logs==25 and #other==0)
  for s in items do
   local key=s.SoundId:match("rbxassetid://(%d+)") or s.SoundId:match("id=(%d+)")
   s:SetAttribute("OriginalSoundId",s.SoundId)
   s:SetAttribute("OriginalPlaying",s.Playing)
   s:SetAttribute("SoundFailure",reasons[key])
   s.Playing=false s.SoundId=""
  end
 end
 return json:JSONEncode({rows=logs,other=other})
end
-- Failure reasons observed in Studio Play.
local observed = json:JSONDecode([==[{"187120161":"Requester does not have permission for Asset.","188608071":"Asset is not approved for the requester","247466897":"Requested asset is archived","247466938":"Requested asset is archived","263097421":"Asset is not approved for the requester","1029582578":"Requester does not have permission for Asset.","1958150703":"Requester does not have permission for Asset.","2132031810":"Requester does not have permission for Asset.","5708771274":"Requester does not have permission for Asset.","6092434830":"Requester does not have permission for Asset.","6076305675":"Requester does not have permission for Asset.","5656824237":"Requester does not have permission for Asset."}]==])
