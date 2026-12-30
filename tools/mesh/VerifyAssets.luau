local payload={}
local corrections=session.roundInstalled or {}
for _,v in w.UploadRecords:GetChildren() do
 local record=json:JSONDecode(v.Value)
 local id=assert(record.id)
 local approval=assert(session.approved[id],record.name)
 local usable=session.verified[record.key] or session.pastMeshes[id]
 assert(record.key==v.Name and record.group==445190 and approval.group==445190 and approval.name==record.name and approval.moderation=="Approved" and approval.state=="Active")
 if record.key~="yard-scrap-wheelset-6105" then assert(usable and usable.id==id and usable.faces==record.triangles,record.key.." not checked") end
 local entry={id=id,name=record.name,key=record.key,creatorGroupId=approval.group,moderation=approval.moderation,status=approval.state,revision=approval.revision,createdAt=approval.createdAt,
  faces=record.triangles,vertices=record.vertices,sourceParts=record.parts,size=record.size,offset=record.offset,
  palette=usable and usable.colors or 0,sizeError=usable and usable.errorSize or 0,offsetError=usable and usable.errorCenter or 0}
 table.insert(payload,entry)
end
table.sort(payload,function(a,b) return a.name<b.name end)
return json:JSONEncode(payload)
