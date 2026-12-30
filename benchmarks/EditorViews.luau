local camera=workspace.CurrentCamera local cf=camera.CFrame local f=camera.Focus local ct=camera.CameraType
local points={{"spawn",630,28,26},{"station",255,11,-39},{"gift shop",-403,11,-80},{"engines",-726,15,-73},{"freight",-949,11,68},{"hoppers",-1970,12,110},{"red caboose",-3933,35,65},{"Esbenshade",-10014,35,-13},{"Leamans",-19803,14,5564},{"Paradise",-17195,21,9062},{"turntable",954,24,-335}}
local a={} local ss=game:GetService("SceneAnalysisService")
local ok,err=pcall(function()
camera.CameraType=Enum.CameraType.Scriptable
for _,p in points do
local origin=Vector3.new(p[2],p[3],p[4])
for _,dir in {Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis} do
camera.CFrame=CFrame.lookAlong(origin,dir-Vector3.yAxis*.04) camera.Focus=CFrame.new(origin+dir*55)
task.wait(.35)
local row={p[1],tostring(dir)}
for k=1,3 do local passes=ss:GetTriangleCompositionAsync() local draw,tri=0,0 local c={}
for _,q in passes.Children do if q.Name~="Shadows" and q.Name~="UI" then draw+=q.Sizes.Drawcalls tri+=q.Sizes.Triangles c[q.Name]={q.Sizes.Drawcalls,q.Sizes.Triangles} end end
table.insert(row,{draw,tri,c}) task.wait(.045) end
table.insert(a,row)
end end end)
camera.CFrame=cf camera.Focus=f camera.CameraType=ct
if not ok then return tostring(err) end
return game.HttpService:JSONEncode({a,tostring(camera.ViewportSize),camera.FieldOfView,tostring(camera.CFrame==cf)})
