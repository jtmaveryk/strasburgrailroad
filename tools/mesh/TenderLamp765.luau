-- Run on the Rail Drive 765 tender after Exterior765. Stage meshes without touching the stock.
local A=game:GetService("AssetService")
local e=game.ServerStorage.RailroadStock["765"]
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning() and e:GetAttribute("RailDrive"))
local p=e.Tender.NKP_Tender
assert(p.MeshId=="rbxassetid://99138448860832&version=1")
local V=Vector3.new local offset=V(-600,0,-23.34495)
local function scan(p,m)
 local sc=p.Size/p.MeshSize
 local cf=p.CFrame-offset
 local vs,known,links,groups={},{},{},{}
 for _,id in m:GetVertices() do
  local u=m:GetPosition(id)
  local k=known[u] or id
  known[u]=k
  vs[id]=cf*(u*sc)
  links[id]=k
 end
 local function root(i) while links[i]~=i do i=links[i] end return i end
 local faces=m:GetFaces()
 for _,f in faces do local v=m:GetFaceVertices(f) local a=root(v[1]) links[root(v[2])]=a links[root(v[3])]=a end
 local list={}
 for _,f in faces do
  local vv=m:GetFaceVertices(f)
  local a=root(vv[1]) local g=groups[a]
  if not g then g={lo=vs[a],hi=vs[a],faces={},verts={}} groups[a]=g table.insert(list,g) end
  table.insert(g.faces,f)
  for _,id in vv do local u=vs[id] g.lo=g.lo:Min(u) g.hi=g.hi:Max(u) g.verts[id]=true end
 end
 return list,vs
end


local shell=A:CreateEditableMeshAsync(p.MeshContent,{FixedSize=false})
local groups=scan(p,shell)
local lens=groups[78]
local center=(lens.hi+lens.lo)*.5
assert(#lens.faces==316 and (center-V(-152.028,15.696,0)).Magnitude<.002)
for _,f in lens.faces do shell:RemoveFace(f) end
shell:RemoveUnused()
assert((shell:GetSize()-p.MeshSize).Magnitude<.001 and shell:GetCenter().Magnitude<.001)

-- Spin the retaining rings, silvered bowl and bulb socket about the lamp axis.
local bowl=A:CreateEditableMesh()
local colors={}
local function tint(hex)
 if not colors[hex] then colors[hex]=bowl:AddColor(Color3.fromHex(hex),1) end
 return colors[hex]
end
local function triangle(a,b,c,shade)
 local f=bowl:AddTriangle(a,b,c)
 local id=tint(shade)
 bowl:SetFaceColors(f,{id,id,id})
end
local last
local n=48
for _,pair in {
 {-.063,.539},{-.043,.522,"1f2328"},{-.040,.507,"787368"},
 {-.058,.502,"3c3f42"},{-.059,.487,"111315"},{-.077,.473,"787469"},
 {-.092,.461,"242628"},{-.113,.458,"9a9e99"},{-.123,.447,"454c52"},
 {-.166,.435,"a3a095"},{-.223,.405,"838991"},{-.285,.359,"939895"},
 {-.326,.306,"a5a799"},{-.355,.255,"b6b5a5"},{-.374,.190,"8b8c84"},
 {-.384,.149,"726758"},{-.377,.143,"1c1c1d"},{-.306,.14,"403831"},
 {-.300,.131,"9b885d"},{-.299,.113,"39332e"},{-.251,.099,"c0a568"},
 {-.251,.004,"332d25"},
} do
 local row={}
 for j=1,n do
  local theta=j*math.pi*2/n
  row[j]=bowl:AddVertex(V(-pair[1],math.cos(theta)*pair[2],math.sin(theta)*pair[2])*.28)
 end
 if last then
  for j=1,n do
   local k=j%n+1
   local color=pair[3]
   if pair[1]<=-.166 and pair[2]>.149 then
    local level=math.cos((j+.5)*math.pi*2/n)
    color=Color3.fromHex(color):Lerp(if level>0 then Color3.fromHex("273138") else Color3.fromHex("f0e8d5"),math.abs(level)*.5):ToHex()
   end
   triangle(last[j],row[j],row[k],color)
   triangle(row[k],last[k],last[j],color)
  end
 end
 last=row
end
local mid=bowl:GetCenter()
for _,id in bowl:GetVertices() do bowl:SetPosition(id,bowl:GetPosition(id)-mid) end
local front=V(-152.062,center.Y,center.Z)+offset
local items={}
for name,m in {Tender=shell,Reflector=bowl} do
 local part=A:CreateMeshPartAsync(Content.fromObject(m),{CollisionFidelity=if m==shell then p.CollisionFidelity else Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Precise})
 items[name]={part=part,mesh=m,cf=if m==shell then p.CFrame else CFrame.new(front+mid/.28),size=if m==shell then p.Size else bowl:GetSize()/.28}
end
return items,front
