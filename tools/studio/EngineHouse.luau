-- Edit-only retrofit for the East Strasburg engine house. Keep the original roof pitches,
-- timberwork, smoke jacks, shop lights, pit floors, spawn boards and rails.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local SS=game:GetService("ServerStorage")
local M=workspace["Man Made Objects"]
local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local function new(class,name,parent)
	local v=Instance.new(class)
	v.Name=name
	v.Parent=parent
	return v
end
local function model(parent,name) return new("Model",name,parent) end
local function rgb(hex) return Color3.fromHex(hex) end
local iron,ink,green,cream,gold,stone="424442","272d2b","263d35","e8dabb","ad8851","9c917e"
local cast=Enum.Material.Concrete
local metal,wood=Enum.Material.Metal,Enum.Material.Wood
local function part(parent,name,x,y,z,dx,dy,dz,color,material,solid,kind)
	local p=Instance.new(kind or "Part")
	p.Name=name
	p.Anchored=true
	p.Size=V(dx,dy,dz)
	p.CFrame=C(x,y,z)
	p.Color=rgb(color)
	p.Material=material or metal
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	p.CanTouch=false
	p.CanCollide=solid==true
	p.CanQuery=p.CanCollide
	p.CastShadow=solid==true or math.max(dx,dy,dz)>3
	p.Parent=parent
	return p
end
local function bar(parent,name,a,b,w,h,color)
	local p=part(parent,name,0,0,0,w,h,(b-a).Magnitude,color)
	local up=if math.abs((b-a).Unit.Y)>.999 then Vector3.xAxis else Vector3.yAxis
	p.CFrame=CFrame.lookAt((a+b)*.5,b,up)
	return p
end
local function label(p,face,words,color,font)
	local gui=new("SurfaceGui","Enamel",p)
	gui.Face=face>0 and Enum.NormalId.Right or Enum.NormalId.Left
	gui.CanvasSize=Vector2.new(p.Size.Z*38,p.Size.Y*38)
	gui.LightInfluence=.58
	gui.MaxDistance=300
	local l=new("TextLabel","Legend",gui)
	l.Size=UDim2.fromScale(.96,.89)
	l.Position=UDim2.fromScale(.02,.055)
	l.BackgroundTransparency=1
	l.TextScaled=true
	l.Font=font or Enum.Font.GothamBold
	l.TextColor3=rgb(color)
	l.Text=words
	return l
end
local oxide,ash,sash="592e2a","2d2b2a","d4d0bd"
local function rod(g,name,a,b,d,col,mat)
	local v=b-a
	local p=part(g,name,0,0,0,v.Magnitude,d,d,col,mat)
	p.Shape=Enum.PartType.Cylinder
	local up=math.abs(v.Unit.Y)>.999 and Vector3.xAxis or Vector3.yAxis
	p.CFrame=CFrame.lookAt((a+b)*.5,b,up)*R(0,math.pi/2,0)
	return p
end
local function hip(g,x,y,z,r,h,col)
	for i=0,3 do
		local p=part(g,"Hip",0,0,0,r,h,r,col,metal,false,"CornerWedgePart")
		p.CFrame=C(x,y,z)*R(0,math.pi*i/2,0)*C(-r/2,h/2,r/2)
	end
end
local house=workspace:FindFirstChild("EngineHouse")
local archive=SS:FindFirstChild("EngineHouseOriginal")
local rise=6.5
local walls,roof,keep,old={},{},{},{}
local function near(a,b) return math.abs(a-b)<.12 end
if not archive then
	assert(not house)
	for _,x in workspace:GetChildren() do
		if x:IsA("UnionOperation") then
			local a,y,z=x.Position.X,x.Position.Y,x.Position.Z
			if near(a,-670.12) and near(y,3.64) then table.insert(walls,x) end
			if near(a,-767.16) and near(y,12.18) then table.insert(old,x) end
			if a>-730 and a<-580 and (near(y,24.35) or near(y,25.2)) and z>-50 and z<-22 then table.insert(roof,x) end
		elseif x:IsA("Model") and x.Name=="Model" then
			local c=x:GetBoundingBox()
			if near(c.X,-670.2) and near(c.Y,21.72) then table.insert(roof,x) end
			if near(c.X,-768.02) and near(c.Z,-36.3) or near(c.X,-572.23) and near(c.Z,-37.11) then table.insert(old,x) end
		end
	end
	for _,x in M:GetChildren() do
		if not x:IsA("BasePart") then continue end
		local a,y,z=x.Position.X,x.Position.Y,x.Position.Z
		if a< -771 or a> -561 or z< -98 or z> -6 or y<1 then continue end
		if y>16 and (x.Size.Magnitude>180 or y>23) then
			table.insert(roof,x)
		elseif near(z,-36.45) and near(y,14.58) then
			table.insert(keep,x)
		elseif (near(a,-767.04) and near(z,-81.94)) or (near(a,-573.17) and near(z,-81.94))
			or (near(a,-573.23) and near(z,-69.16)) or (a< -769 and near(z,-66.68))
			or (a> -570 and a< -567 and near(y,11.5) and x.Size.Magnitude>18)
			or (near(a,-573.22) and near(z,-37.13)) then
			table.insert(old,x)
		end
	end
	for _,x in workspace.Lights:GetDescendants() do
		if x:IsA("BasePart") and x.Position.Y>15 then table.insert(roof,x) end
	end
	for _,x in workspace.Door:GetChildren() do
		if x:GetPivot().X< -766 and x:GetPivot().X> -770 then table.insert(old,x) end
	end
	table.insert(old,workspace["Engine House Signs"])
	assert(#walls==1 and #keep==4 and #old==26,("Shell %d, columns %d, retired %d, roof %d"):format(#walls,#keep,#old,#roof))
	table.insert(old,walls[1])
else
	assert(house and (house:GetAttribute("Revision")==1 or house:GetAttribute("Revision")==2 or house:GetAttribute("Revision")==3 or house:GetAttribute("Revision")==4 or house:GetAttribute("Revision")==5 or house:GetAttribute("Revision")==6) and archive:GetAttribute("Lift")==rise)
	walls[1]=archive.Shell.Value
end
-- The retired window grids crossed the new brickwork and one another.
-- Archive them as whole objects so the old shell can still be restored.
local function obsolete(p)
	if not p:IsA("BasePart") then return false end
	local a,y,z=p.Position.X,p.Position.Y,p.Position.Z
	if near(a,-670.17) and near(y,33.425) and near(z,-42.56) then return true end
	return a>-769 and a<-571 and y>1 and y<16 and (math.abs(z+95.46)<.3 or math.abs(z+9.06)<.3)
end
local function masonry(parent,x,y,z,dx,dy,dz,kind)
	return part(parent,"Brickwork",x,y,z,dx,dy,dz,"55372f",Enum.Material.Brick,true,kind)
end
local replacement=model(nil,"EngineHouse")
replacement:SetAttribute("Revision",6)
local doors=new("Folder","Doors",replacement)
local chunks={}
local function chunk(name)
	local g=model(nil,name)
	table.insert(chunks,g)
	return g
end

-- Recessed divided lights set in the openings of the retained inner wall.
for _,side in {-1,1} do
	local g=chunk(side==1 and "Track elevation" or "Road elevation")
	local z=side==1 and -9.06 or -95.46
	local low,high,top=8.05,side==1 and 20.25 or 15.25,side==1 and 28.62 or 23.45
	local function wall(a,b,bottom,cap)
		return masonry(g,(a+b)/2,(bottom+cap)/2,z,b-a,cap-bottom,.72)
	end
	local left=-766.58
	wall(left,-573.66,-.95,2.44).Color=rgb("372520")
	wall(left,-573.66,2.44,low)
	wall(left,-573.66,high,top)
	if side==1 then part(g,"Plate beam",-670.12,25.47,-10.42,192.69,6.09,2.00,"544d47",cast,true) end
	local mid,h=(high+low)/2,high-low
	local frame=side==1 and sash or "3e3934"
	local w=side==1 and 5.55 or 7.6
	for j=0,9 do
		local x=-739.05+15*j
		wall(left,x-w/2,low,high)
		left=x+w/2
		if side==1 then
			for _,k in {-1,1} do part(g,"Reveal",x+k*(4+w/2)*.5,mid,-10.55,4-w/2-.16,h-.18,2.29,"564d45",cast,true) end
		end
		part(g,"Sill",x,low-.26,z+side*.37,w+.84,.34,1.17,"aca494",cast)
		local glass=part(g,"Glass",x,mid,z-side*.18,w-.49,h-.49,.07,"65717b",Enum.Material.Glass,true)
		glass.Transparency=.47
		glass.CastShadow=false
		for _,k in {-1,1} do
			part(g,"Sash",x+k*(w/2-.12),mid,z,.24,h,.44,frame,wood)
			part(g,"Sash",x,mid+(h/2-.12)*k,z,w-.48,.24,.44,frame,wood)
		end
		local rows=if side==1 then 5 else 3
		local cols=if side==1 then 2 else 4
		for i=1,cols-1 do
			part(g,"Mullion",x+(w-.48)*(i/cols-.5),mid,z,.105,h-.48,.29,frame)
		end
		for row=1,rows-1 do
			part(g,"Transom",x,low+.24+(h-.48)*row/rows,z,w-.48,.105,.14,frame)
		end
	end
	wall(left,-573.66,low,high)
	part(g,"Fascia",-670.12,top-.62,z+side*.79,194.77,.84,.42,oxide,wood)
	part(g,"Gutter",-670.12,top-.73,z+side*1.56,195.61,.49,.56,"877c6e")
	for _,x in {-761,-579} do
		rod(g,"Leader",V(x,1,z+side*.81),V(x,top-1.52,z+side*.81),.37,"65564b")
		rod(g,"Elbow",V(x,top-1.54,z+side*.81),V(x,top-.8,z+side*1.56),.38,"65564b")
		for _,y in {3.65,12,21} do part(g,"Strap",x,y,z+side*.64,.52,.15,.87,iron) end
	end
end

-- Two worn shingle slopes and the red standing-seam extension, divided at the partition.
local roofwork=chunk("Roof and ventilators")
local ridgeZ,ridgeY=-36.46,38.87
for _,side in {-1,1} do
	local pitch=side==-1 and .2562 or .3596
	local run=side==-1 and 61.05 or 29.1
	local angle=side*math.atan(pitch)
	local length=run*math.sqrt(1+pitch^2)
	local plane=C(-670.15,ridgeY-run*pitch/2,ridgeZ+side*run/2)*R(angle,0,0)
	local function strip(name,u,v,w,dx,dy,dz,color,solid)
		local p=part(roofwork,name,0,0,0,dx,dy,dz,color,metal,solid)
		p.CFrame=plane*C(u,v,w)
		return p
	end
	local wing=if side==-1 then 21.5/math.cos(angle) else 0
	local sheet=strip("Roof deck",0,-.29,wing/2,196.9,.58,length-wing,"403936",true)
	sheet.Material=wood
	local tile=new("Texture","Shingles",sheet)
	tile.Texture="rbxassetid://296397676"
	tile.Face=Enum.NormalId.Top
	tile.StudsPerTileU,tile.StudsPerTileV=7,5.6
	tile.Color3=rgb("917c6f")
	if wing>0 then
		local mid=(wing-length)/2
		strip("Painted tin",0,-.29,mid,196.9,.58,wing,"94483c",true)
		for j=-33,33 do strip("Standing seam",j*2.93,.065,mid,.085,.14,wing-.07,"70362f") end
		strip("Counterflashing",0,.12,mid+wing/2,197,.16,.58,"62342b")
	end
	for _,endSide in {-1,1} do
		strip("Rake trim",endSide*98.61,-.37,0,.32,.83,length+.12,oxide)
	end
	strip("Drip",0,-.33,side*(length/2+.07),197.04,.64,.19,oxide)
	strip("Ridge cap",0,.1,-side*(length/2-.49),197.31,.16,1.26,"423d39")
	local pots=if side==-1 then {{-726.42,-49.06},{-666.42,-49.06},{-589.32,-49.01}}
		else {{-726.42,-22.81},{-666.42,-22.81},{-600.42,-22.81}}
	for _,pos in pots do
		local x,z=pos[1],pos[2]
		local w=(z-plane.Z)/math.cos(angle)
		local y=ridgeY-math.abs(z-ridgeZ)*pitch
		strip("Stack flashing",x-plane.X,.13,w,4.21,.24,4.05,"383c3e")
		rod(roofwork,"Curb",V(x,y-.45,z),V(x,y+1.34,z),3.04,"393c39")
		local rim=if side==-1 then 43.75 else 42.35
		rod(roofwork,"Smoke ring",V(x,rim-.48,z),V(x,rim+.05,z),2.72,ink)
		for _,i in {-1,1} do for _,j in {-1,1} do
			rod(roofwork,"Cap stay",V(x+i*.84,rim,z+j*.84),V(x+i*1.25,rim+1.42,z+j*1.25),.11,ink)
		end end
		hip(roofwork,x,rim+1.39,z,1.83,1.03,"292b2d")
	end
	for _,x in side<0 and {-733,-647,-612} or {-752,-632} do
		local z=ridgeZ+side*19
		local y=ridgeY-19*pitch
		rod(roofwork,"Vent",V(x,y-.41,z),V(x,y+4.1,z),.51,ink)
		rod(roofwork,"Cowl",V(x,y+4,z),V(x,y+4.47,z),.86,ash)
	end
end
for _,x in {-708,-627} do
	local z=ridgeZ
	part(roofwork,"Lantern curb",x,38.76,z,6.56,2.47,6.56,"765142",wood)
	part(roofwork,"Vent throat",x,41.52,z,5.73,3.05,5.73,ash)
	for i=0,3 do
		local cf=C(x,41.52,z)*R(0,math.pi*i/2,0)
		local post=part(roofwork,"Corner",0,0,0,.38,3.29,.38,cream,wood)
		post.CFrame=cf*C(2.97,0,2.97)
		for j=-2,2 do
			local blade=part(roofwork,"Louver",0,0,0,5.55,.51,.21,"873d33",wood)
			blade.CFrame=cf*C(0,j*.59,3.06)*R(-.56,0,0)
		end
	end
	part(roofwork,"Eave",x,43.26,z,7.13,.24,7.13,"bd9c78")
	hip(roofwork,x,43.38,z,3.53,2.18,"c4935f")
end
local shop=chunk("Running shed")
-- Replace the buried rectangular footing formerly included in the exterior CSG.
part(shop,"Footing",-610.995,-10.73,-36.36,4,8.55,23,stone,Enum.Material.Concrete,true)
part(shop,"Shop partition",-670.1,25.32,-75.65,192.8,6.56,.7,"534f47",Enum.Material.Concrete,true)
for _,x in {-757.83,-685.42,-655.42,-595.42} do
	for _,s in {-1,1} do
		bar(shop,"Knee brace",V(x,26.4,-36.45),V(x+s*6.45,36.3,-36.45),.56,.63,iron)
	end
	part(shop,"Column shoe",x,2.48,-36.45,2.12,2.65,2.28,"393734")
	for _,y in {1.46,3.78} do part(shop,"Foot flange",x,y,-36.45,2.3,.25,2.48,ink) end
end
-- Steel pit lips and timber crossing straps sit clear of the existing rail heads.
local pits=chunk("Inspection roads")
for _,z in {-23.34,-48.32} do
	for _,k in {-1,1} do
		local edge=z+3.8*k
		part(pits,"Angle iron",-670,1.237,edge,191,.102,.35,"595851")
		part(pits,"Channel web",-670,.76,edge-k*.21,190.8,.9,.08,"333335")
		for j=0,27 do
			local x=-761+j*6.7
			local tab=part(pits,"Gusset",x,1.25,edge+.58*k,.71,.085,.87,"45423e",metal,false,"WedgePart")
			tab.CFrame*=R(0,k*math.pi/2,math.pi/2)
			tab.Size=V(.095,.78,.86)
			rod(pits,"Head",V(x,1.27,edge+.45*k),V(x,1.35,edge+.45*k),.175,iron)
		end
	end
	for _,x in z>-30 and {-620.95,-679.05} or {-640.65,-698.75} do
		for _,k in {-1,1} do
			part(pits,"Bridge strap",x,1.269,z+k*1.71,6.26,.097,.29,"544e44")
			for _,dx in {-2.65,-.88,.88,2.65} do
				rod(pits,"Coach screw",V(x+dx,1.29,z+k*1.71),V(x+dx,1.37,z+k*1.71),.14,"7a756d")
			end
		end
	end
end
-- Floor joints break up the poured slabs. Shallow drip trays collect oil by the pits.
for i=0,11 do
	local x=-755+15*i
	for _,v in {{-14.7,9.3},{-35.81,16.25},{-62.14,19.69}} do
		part(pits,"Saw cut",x,1.221,v[1],.048,.042,v[2],"474542",cast)
	end
end
for _,v in {{-669,-53.98},{-723,-31.52},{-638,-40.21},{-617,-16.87}} do
	local x,z=v[1],v[2]
	part(pits,"Oil pan",x,1.27,z,3.37,.13,1.61,ink)
	part(pits,"Sump oil",x,1.38,z,3.13,.096,1.36,"211f1e",metal).Reflectance=.025
	for _,k in {-1,1} do
		part(pits,"Lip",x,1.44,z+k*.77,3.35,.21,.066,iron)
		part(pits,"Lip",x+k*1.64,1.44,z,.068,.21,1.47,iron)
	end
end

local rig=chunk("Steam and air lines")
local function ring(g,name,cf,r,width,col,n)
	local function point(j)
		local a=j*math.pi*2/n
		return cf*V(math.cos(a)*r,math.sin(a)*r,0)
	end
	for i=1,n do rod(g,name,point(i-1),point(i),width,col) end
end
for _,v in {{-36.44,26.48,.41,"66594a"},{-35.86,26.62,.28,"4f5251"},{-71.46,19.24,.42,"69645b"},{-71.46,18.59,.23,"795945"},{-12.13,22.87,.31,"5f5d56"}} do
	local z,y,d,col=table.unpack(v)
	rod(rig,"Main",V(-766,y,z),V(-574,y,z),d,col)
	for j=0,7 do
		local x=-752+j*23.14
		rod(rig,"Coupling",V(x-.19,y,z),V(x+.19,y,z),d+.16,iron)
	end
end
for _,x in {-757.83,-685.42,-655.42,-595.42} do
	local z=-36.44
	rod(rig,"Air drop",V(x+1.16,3,z),V(x+1.16,26.48,z),.23,"917456")
	rod(rig,"Water",V(x+1.55,2,z),V(x+1.55,26.54,z),.32,iron)
	for _,y in {4.6,11.6,19.6,25.19} do
		part(rig,"Clamp",x+1.26,y,z,1.01,.17,.51,ash)
	end
	local at=V(x+1.55,6.55,z-.83)
	rod(rig,"Valve stem",at+V(0,0,.88),at-V(0,0,.14),.21,"998267")
	ring(rig,"Shutoff",C(at),.51,.09,"933d2a",12)
	for j=0,2 do rod(rig,"Spoke",at,C(at)*R(0,0,j*2.094)*V(.52,0,0),.07,"84382b") end
	rod(rig,"Gauge",at+V(0,1.38,.63),at+V(0,1.38,.04),.86,ink)
	rod(rig,"Dial",at+V(0,1.38,.05),at+V(0,1.38,-.026),.73,sash)
	rod(rig,"Needle",at+V(0,1.38,-.07),at+V(.19,1.62,-.07),.052,ink)
	local hook=V(x,7.44,z-1.17)
	rod(rig,"Hook",hook+V(0,0,.42),hook-V(0,0,.61),.19,iron)
	for j=0,1 do
		local cf=C(hook-V(.07*j,1.23+j*.1,.22+j*.18))*R(0,0,j*.18)
		ring(rig,"Wash hose",cf,1.19+j*.1,.16,"212224",18)
	end
	rod(rig,"Hose tail",hook+V(.99,-.53,-.24),hook+V(.65,-3.71,-.24),.16,ink)
	rod(rig,"Nozzle",hook+V(.65,-3.71,-.24),hook+V(.58,-4.23,-.24),.21,gold)
end
for _,x in {-742,-710,-673,-644,-616,-587} do
	rod(rig,"Hanger",V(x,26.38,-36.45),V(x,36.45,-36.45),.115,iron)
	for _,s in {-1,1} do
		rod(rig,"Tie rod",V(x,26.29,-36.44),V(x+6*s,36.61,-36.44),.105,"59564f")
	end
end
local lamps=chunk("Shop pendants")
local function pendant(x,z,y,top)
	local function disk(name,offset,h,d,col,mat)
		return rod(lamps,name,V(x,y+offset,z),V(x,y+offset+h,z),d,col,mat)
	end
	disk("Drop",.64,top-y-.64,.087,ink)
	disk("Socket",.49,.54,.42,iron)
	disk("Shade",.23,.31,.91,"404341")
	disk("Reflector",.09,.19,1.26,"454847")
	disk("Rolled rim",0,.12,1.49,"53524f")
	local bulb=disk("Diffuser",-.22,.24,1.22,"ffe4a8",Enum.Material.Neon)
	local light=new("PointLight","Shop light",bulb)
	light.Color=rgb("ffdeb1")
	light.Range=32
	light.Brightness=.77
end
for _,x in {-743,-714,-671,-638,-614,-581} do pendant(x,-36.45,22.68,26.5) end
for _,x in {-737,-681,-624,-596} do pendant(x,-62.38,19.6,31.44) end
rod(lamps,"Cable",V(-766,24.63,-62.38),V(-574,24.63,-62.38),.079,"33302a")

-- Adjustable yoke lights on the post faces illuminate the motion and valve gear.
for i,x in {-685.42,-655.42,-595.42} do
	for _,s in {-1,1} do
		local height=if s<0 then 12.5 else 8.3
		local c=V(x,height,-36.45+s*1.91)
		local dir=V(i==1 and .7 or -.5,-.34,s)
		local cf=CFrame.lookAt(c,c+dir)
		rod(lamps,"Bracket",c-V(0,0,.99*s),c,.21,iron)
		local body=part(lamps,"Case",0,0,0,2.37,1.43,.47,ink)
		body.CFrame=cf
		local lamp=part(lamps,"Work light",0,0,0,2.08,1.12,.09,"ffe9b5",Enum.Material.Neon)
		lamp.CFrame=cf*C(0,0,-.271)
		for j=-1,1 do
			local guard=part(lamps,"Guard",0,0,0,2.26,.054,.063,iron)
			guard.CFrame=cf*C(0,j*.32,-.36)
		end
		local light=new("SurfaceLight","Inspection",lamp)
		light.Face=Enum.NormalId.Front
		light.Color=rgb("ffead1")
		light.Brightness=2.65
		light.Angle=123
		light.Range=25
	end
end
local yellow="e0a82c"
local function caster(g,x,z,r)
	local c=V(x,1.2+r,z)
	rod(g,"Tyre",c-V(0,0,.14),c+V(0,0,.14),2*r,"202020")
	rod(g,"Hub",c-V(0,0,.18),c+V(0,0,.18),r*1.17,"787369")
	rod(g,"Pin",c-V(0,0,.27),c+V(0,0,.27),.14,ink)
	for _,s in {-1,1} do
		bar(g,"Cheek",c+V(0,0,.21*s),c+V(.21,r+.16,.21*s),.085,.17,iron)
	end
	rod(g,"Swivel",c+V(.21,r+.12,0),c+V(.21,r+.26,0),.59,"716d66")
end

-- Mobile Baker scaffold parked beside the second road, clear of the spawn envelope.
do
	local g=chunk("Rolling scaffold")
	local x,z=-667.5,-61.75
	local function at(a,b,c) return V(x+a,b,z+c) end
	for _,s in {-1,1} do
		for _,k in {-1,1} do
			caster(g,x+s*4.86-.21,z+1.89*k,.36)
			rod(g,"Upright",at(s*4.86,2.09,1.89*k),at(s*4.86,11.57,1.89*k),.21,yellow)
			rod(g,"End plug",at(s*4.86,11.56,1.89*k),at(s*4.86,11.65,1.89*k),.22,ink)
			rod(g,"Diagonal",at(s*4.86,4.86,k*1.89),at(s*2.57,7.35,k*1.89),.14,yellow)
			for _,y in {3.28,7.38} do
				rod(g,"Lock",at(s*4.86,y,k*1.89),at(s*4.86,y,k*2.11),.145,iron)
			end
		end
		for j=0,8 do
			local y=2.5+j*1.04
			rod(g,"Rung",at(s*4.86,y,-1.89),at(s*4.86,y,1.89),.135,yellow)
		end
		for _,y in {3.28,7.38} do
			part(g,"Side channel",x,y,z+s*1.89,9.61,.37,.18,yellow)
			part(g,"Band",x,y+.19,z+s*1.89,9.48,.07,.34,"e2a733")
		end
		rod(g,"Guard",at(-4.86,10.31,s*1.89),at(4.86,10.31,s*1.89),.14,yellow)
	end
	for _,y in {3.38,7.48} do
		part(g,"Plank platform",x,y,z,9.47,.24,3.45,"6a5843",wood,true)
	end
	for i=1,14 do
		local function link(j) return at(-4.86+9.72*j/14,9.42-.91*math.sin(j*math.pi/14),1.89) end
		rod(g,"Chain",link(i-1),link(i),.083,i%2==0 and ink or yellow)
	end
	local tag=part(g,"Work tag",x-5.02,6.02,z,.15,2.31,3.17,"252728",wood)
	label(tag,-1,"475  Checklist\nDO NOT MOVE\n↓",sash,Enum.Font.PermanentMarker)
	for _,k in {-1,1} do
		rod(g,"Wire",at(-5,7.02,k),at(-4.86,7.73,k),.045,iron)
	end
	g.WorldPivot=C(x,1.2,z)
	g:PivotTo(g.WorldPivot*R(0,.113,0))
end
do
	local g=chunk("Cribbing truck")
	local x,z=-672,-35.87
	for _,k in {-1,1} do
		for _,s in {-1,1} do caster(g,x+k*2.16-.21,z+s*1.28,.53) end
		part(g,"Channel",x,2.57,z+k*1.38,6.26,.26,.23,"64503d")
		part(g,"Runner",x+k*2.31,2.93,z,.46,.49,3.3,"956837",wood)
		rod(g,"Bail",V(x+3,2.59,z+k*.73),V(x+4.27,3.81,z+k*.73),.119,iron)
	end
	rod(g,"Push rail",V(x+4.27,3.81,z-.73),V(x+4.27,3.81,z+.73),.16,ash)
	part(g,"Bed",x,2.66,z,6.1,.21,2.48,iron,metal,true)
	for i=-3,3 do part(g,"Deck",x+i*.87,3.24,z,.74,.18,3.56,"b28b57",wood) end
	local rng=Random.new(89)
	for j=0,2 do
		for k=1,5-j do
			local p=part(g,"Block",x+rng:NextNumber(-.42,.42),3.61+j*.55,z+(k-3+.5*j)*.64,
				rng:NextNumber(3.15,5.71),.54,.56,({"c5a16b","a0774b","ad8959","be9355"})[rng:NextInteger(1,4)],wood)
			p.CFrame*=R(0,rng:NextNumber(-.055,.055),0)
		end
	end
end
do
	local g=chunk("Barrel fan")
	local x,z=-647,-36.04
	local c=V(x,3.55,z)
	for _,k in {-1,1} do
		caster(g,x+1.45*k-.21,z-.52,.27)
		rod(g,"Stand",c+V(1.42*k,-1.57,-.53),c+V(1.42*k,-2.28,.93),.15,iron)
		rod(g,"Standard",c+V(1.42*k,-1.59,-.53),c+V(1.87*k,0,0),.17,iron)
		ring(g,"Shroud",C(c+V(0,0,k*.37)),1.84,.16,iron,22)
	end
	rod(g,"Motor",c-V(0,0,.58),c+V(0,0,.71),.83,ink)
	for j=0,11 do
		local cf=C(c)*R(0,0,j*math.pi/6)
		rod(g,"Wire guard",cf*V(.31,0,-.46),cf*V(1.84,0,-.37),.052,"686964")
		rod(g,"Band",cf*V(1.84,0,-.37),cf*V(1.84,0,.37),.094,iron)
		if j%3==0 then
			local blade=part(g,"Blade",0,0,0,1.46,.63,.08,"65625b")
			blade.CFrame=cf*C(1,0,0)*R(.46,0,0)
		end
	end
	ring(g,"Screen",C(c-V(0,0,.43)),1.19,.064,"686964",18)
	g.WorldPivot=C(c)
	g:PivotTo(C(c)*R(0,.38,0))
end
-- Tooling grouped at the service wall so the full longitudinal aisle remains usable.
local equipment=chunk("Fitting benches")
for _,x in {-642,-607} do
	local z=-70.23
	local g=model(equipment,"Bench")
	part(g,"Butcher block",x,4.59,z,12.72,.42,3.82,"86603f",wood,true)
	part(g,"Shelf",x,2.05,z,11.04,.24,2.64,iron)
	for _,k in {-1,1} do
		for _,j in {-1,1} do
			part(g,"Leg",x+5.76*k,2.79,z+1.51*j,.36,3.18,.33,"474f49",metal,true)
		end
		part(g,"Rail",x,4.1,z+k*1.53,11.16,.52,.24,"50574c")
		part(g,"Back post",x+k*5.93,7.85,z-1.75,.16,6.05,.17,iron)
	end
	part(g,"Backboard",x,7.71,z-1.74,11.67,5.64,.18,"484742",wood)
	for i=0,8 do
		local start=V(x-5.12+i*.78,9.28,z-1.41)
		local d=.25+.028*i
		rod(g,"Socket",start,start+V(0,0,.31),d,"84847d")
		rod(g,"Wrench",start,start-V(0,1.34+i*.18,0),.12,"93928a")
		rod(g,"Jaw",start-V(0,1.34+i*.18,.1),start-V(0,1.34+i*.18,-.1),d*.87,"76766e")
	end
	local taskLamp=part(lamps,"Bench lamp",x,10.34,z-1.14,9.45,.15,.24,"ffe9c4",Enum.Material.Neon)
	part(g,"Hood",x,10.57,z-1.45,10,.29,.99,iron)
	local light=new("SurfaceLight","Task",taskLamp)
	light.Face=Enum.NormalId.Bottom
	light.Range=11
	light.Angle=133
	light.Brightness=1.74
	light.Color=rgb("ffebc9")
	local vise=V(x-3.67,5.31,z+1.46)
	rod(g,"Base",vise-V(0,.51,0),vise-V(0,.08,0),1.71,"415056")
	rod(g,"Screw",vise+V(0,0,-1.14),vise+V(0,0,1.06),.55,iron)
	for _,k in {-1,1} do
		part(g,"Jaw",vise.X,5.75,vise.Z+k*.59,1.36,.94,.42,"33494d")
		part(g,"Face",vise.X,6.29,vise.Z+k*.59,1.63,.16,.61,"83827b")
	end
	rod(g,"T-bar",vise+V(-.38,-.86,1.03),vise+V(.38,.86,1.03),.12,"92918a")
	for i=0,3 do
		local pos=V(x+1.07+i*1.14,4.8,z-.15)
		rod(g,"Oil tin",pos,pos+V(0,1.29,0),.82,({"904132","414e4c","80603c","48413c"})[i+1])
		rod(g,"Lid",pos+V(0,1.29,0),pos+V(0,1.42,0),.9,"807e73")
	end
end
for i,v in {{-718,-35.6},{-661,-70.52},{-624,-71},{-627,-70.64},{-622,-68.94},{-737,-92}} do
	local x,z=v[1],v[2]
	local c=V(x,1.2,z)
	rod(equipment,"Oil drum",c,c+V(0,4.21,0),2.57,({"4b5757","763828","445052"})[1+i%3]).CanCollide=true
	for _,y in {.09,1.42,2.94,4.18} do
		rod(equipment,"Hoop",c+V(0,y-.064,0),c+V(0,y+.064,0),2.68,iron)
	end
	rod(equipment,"Bung",c+V(.73,4.22,0),c+V(.73,4.37,0),.36,"877853")
end

-- Stock racks in the low wing and wheelsets staged outside for the shops.
local stores=chunk("Stores and axle yard")
for j=0,32 do
	local p=part(stores,"Rafter",-764+j*5.87,25.18,-85.91,.24,.56,19.51,"3d3936",wood)
	p.CFrame*=R(-math.atan(.2562),0,0)
end
local function wheelset(x,y,z,r,mat)
	local at=V(x,y,z)
	rod(stores,"Axle",at-V(0,0,4.63),at+V(0,0,4.63),.66,"544134")
	for _,k in {-1,1} do
		local function layer(name,a,b,d,col)
			return rod(stores,name,at+V(0,0,k*a),at+V(0,0,k*b),d,col)
		end
		layer("Flange",2.67,2.84,2*r,mat).CanCollide=true
		layer("Tyre",2.84,3.39,2*r-.31,"6d5747").CanCollide=true
		layer("Dish",3.39,3.46,2*r-.62,mat)
		layer("Hub",3.46,3.79,1.62,"4b3830")
		layer("Journal",3.79,4.61,.86,"826e58")
		layer("Cap",4.61,4.73,.73,iron)
		for j=0,2 do
			local center=at+V(.22*math.cos(2.094*j),.22*math.sin(2.094*j),4.73*k)
			rod(stores,"Nut",center,center+V(0,0,k*.08),.113,ash)
		end
	end
end
for _,x in {-660,-628} do
	for _,k in {-1,1} do
		part(stores,"Cradle",x,1.52,-101.15+k*3.13,25.8,.54,1.07,"53463b",wood,true)
		for _,s in {-1,1} do part(stores,"Chock",x+11.96*s,2.28,-101.15+k*3.13,.78,.98,.92,"654933",wood) end
	end
	for i=1,4 do wheelset(x+(i-2.5)*5.88,4.3,-101.15,2.66,({"4e382d","463932","614536","483c37"})[i]) end
end
local function crate(x,y,z,w,h,depth,col)
	part(stores,"Packing case",x,y+h/2,z,w,h,depth,col,Enum.Material.WoodPlanks,true)
	for _,k in {-1,1} do
		part(stores,"Batten",x+k*(w*.5-.39),y+h/2,z,.38,h-.16,depth+.24,"735338",wood)
		part(stores,"Band",x+k*(w*.5-.99),y+h/2,z,.13,h+.19,depth+.16,iron)
	end
end
local random=Random.new(475)
for i,x in {-742,-715,-688,-632,-602} do
	local z=-78.91
	for _,s in {-1,1} do
		for _,k in {-1,1} do
			part(stores,"Rack",x+s*10.5,7.26,z+k*1.96,.28,12.12,.31,"3c4a47",metal,true)
			bar(stores,"Brace",V(x+s*10.5,1.69,z+k*1.87),V(x+s*10.5,12.7,z-k*1.87),.11,.16,iron)
		end
	end
	for j=0,2 do
		local y=1.78+4.61*j
		part(stores,"Shelf",x,y,z,21.03,.32,3.54,"665545",wood,true)
		for _,s in {-1,1} do part(stores,"Beam",x,y,z+1.91*s,20.68,.49,.25,"815132") end
		if j==2 or (i==2 and j==0) then
			for k=-2,2 do
				local start=V(x-9.37,y+.48,z+.65*k)
				rod(stores,"Bar stock",start,start+V(random:NextNumber(13,19),0,0),.63,({"494240","65554a","704a33"})[(k+2)%3+1])
			end
		else
			for k=-1,1 do
				if random:NextNumber()>.24 then
					crate(x+k*6.54,y+.16,z,random:NextNumber(4,6.18),random:NextNumber(2.25,3.9),3.18,({"99704d","85623e","78553c"})[random:NextInteger(1,3)])
				end
			end
		end
	end
end
for i,x in {-723,-666,-659,-620} do
	crate(x,1.2,-92,6.44,4.1,4.97,"976f49")
	if i==2 or i==4 then crate(x,5.42,-92,5.7,2.76,3.64,"805e42") end
end
for i,x in {-663,-656} do wheelset(x,3.92,-82.65,2.72,"463b32") end

-- The deck ends short of the old west loading opening.
local ramp=part(shop,"Stores apron",-771.35,.625,-84,10.8,1.35,14.1,"948b7c",Enum.Material.Concrete,true)
ramp.CFrame*=R(0,0,math.rad(-2.74))
-- The west crew landing is bedded in concrete.
part(shop,"Landing",-769.19,.66,-67.67,4.33,1.48,17.55,"817e71",cast,true)
local walk=part(shop,"Approach",-774.21,.938,-67.67,5.73,.94,17.79,"857f72",cast,true)
walk.CFrame*=R(0,0,math.rad(-.45))
-- Slab joints and dark flangeways over the old approach bed. These surfaces
-- are visual only, so the running wheels still contact only the original rails.
for _,z in {-23.345,-48.345} do
	for i=0,4 do
		local x=-773.75-i*7.98
		local color=({"77736d","716e69","736f69"})[i%3+1]
		part(shop,"Infill",x,.63,z,7.914,.76,5.08,color,cast)
		for _,k in {-1,1} do
			part(shop,"Shoulder",x,.645,z+k*5.948,7.914,.82,4.217,color,cast)
			part(shop,"Flangeway",x,.408,z+k*2.76,7.81,.35,.39,ink,cast)
		end
	end
end
for j=0,4 do
	part(shop,"Centre walk",-773.75-j*7.98,1.209,-35.845,7.915,1.16,6.19,"847e73",cast,true)
end
for _,k in {-1,1} do
	part(shop,"Channel",-789.7,1.828,-35.845+k*2.75,39.51,.092,.22,"494440")
end
-- Form a single reusable oblong link. Cut the opening before scaling to wire size.
local Chain=require(game.ReplicatedStorage.EngineHouseChain:Clone())
local function steelLink()
	local work=new("Folder","Hoist tooling",workspace)
	local function blank(y,depth,height,width,cylinder)
		local p=part(work,"Blank",0,900+y,0,depth,height,width,"989895")
		if cylinder then p.Shape=Enum.PartType.Cylinder end
		return p
	end
	local ok,link=pcall(function()
		local box=Enum.CollisionFidelity.Box
		local lod=Enum.RenderFidelity.Automatic
		local body=blank(0,.176,.91,1.35):UnionAsync({
			blank(.455,.176,1.35,1.35,true),blank(-.455,.176,1.35,1.35,true)
		},box,lod)
		body.Parent=work
		local ring=body:SubtractAsync({blank(0,.6,.91,.77),
			blank(.455,.6,.77,.77,true),blank(-.455,.6,.77,.77,true)},box,lod)
		ring.Parent=work
		local cheeks={}
		for _,side in {-1,1} do
			local p=blank(0,1.03,.29,.29,true)
			p.CFrame=C(0,900,side*.54)*R(0,0,math.pi/2)
			table.insert(cheeks,p)
		end
		return ring:UnionAsync(cheeks,box,lod)
	end)
	work:Destroy()
	assert(ok,tostring(link))
	link.Size=V(.026,.22,.126)
	link.SmoothingAngle=45
	link.UsePartColor=true
	link.Anchored=true
	link.CanCollide=false
	link.CanTouch=false
	link.CanQuery=false
	link.CastShadow=false
	link.Material=metal
	link.Reflectance=.075
	return link
end
local master=steelLink()
local steel={"858783","93948e","838482","989992","8b8c88","8f908d"}
local function handHoist(chain,x,d,az,y,top)
	local depth=1.32
	local axle=C(x+d*depth,y,az)*R(0,d==1 and 0 or math.pi,0)
	chain:SetAttribute("Axle",axle)
	chain:SetAttribute("Drop",y-3.44)
	local path=Chain.path(chain)
	local links=new("Folder","Links",chain)
	for i=1,path.count do
		local link=master:Clone()
		link.Name=tostring(i)
		link.Color=rgb(steel[1+(i*17+i%7)%#steel])
		link.CFrame=Chain.at(path,i,0)
		link.Parent=links
	end

	-- Pressed steel wall bracket, two chain guides, wheel, bearing and keyed shaft.
	local rotor=model(chain,"Rotor")
	local function block(name,a,b,c,w,h,l,col,parent)
		local p=part(parent or chain,name,0,0,0,w,h,l,col)
		p.CFrame=axle*C(a,b,c)
		return p
	end
	local function disc(name,a,b,c,w,diam,col,parent)
		local p=block(name,a,b,c,w,diam,diam,col,parent)
		p.Shape=Enum.PartType.Cylinder
		return p
	end
	local zinc="858781"
	block("Back plate",-.69,.09,0,.16,1.62,1.37,"646863")
	disc("Bearing support",-.42,.028,0,.36,.73,"4e514d")
	for _,s in {-1,1} do
		disc("Mount bolt",-.57,-.54,.49*s,.13,.12,"393c39")
		disc("Mount bolt",-.57,.71,.49*s,.13,.12,"393c39")
		disc("Flange",s*.126,0,0,.072,.848,"51534f",rotor)
		block("Chain guide",0,-.45,s*.47,.351,.31,.095,zinc)
		block("Folded guard",s*.218,.055,0,.072,1.04,1.20,zinc)
		for _,k in {-1,1} do
			disc("Bolt",.275,.38*k,.402*s,.091,.106,"40423d")
		end
	end
	block("Guard cap",0,.61,0,.54,.07,1.13,"73756f")
	disc("Pocket wheel",0,0,0,.194,.499,"393932",rotor)
	disc("Bearing",.287,0,0,.104,.402,"525350")
	disc("Bushing",.365,0,0,.07,.318,"a2a198")
	disc("Spindle",.48,0,0,.22,.228,"63594b",rotor)
	block("Key",.521,.119,0,.116,.048,.08,"98978e",rotor)
	block("Socket",.601,0,0,.028,.128,.128,"242623",rotor)
	rotor.WorldPivot=axle
	rod(chain,"Drive shaft",V(x+d*.64,y+.41,az),V(x+d*.64,top+.41,az),.17,iron)
end

local batches={}
local function opening(g,x,s,z,width,top,id,title,kind,controlSide)
	local door=model(nil,id)
	door.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
	table.insert(batches,door)
	local foot=if id=="WestCrew" then 1.47 elseif id=="WestStores" then 1.53 else 1.23
	local h=top-foot
	local half=width*.5
	local entry=kind=="Entry"
	local train=kind=="Rail"
	local rolling=train and s<0
	local pair=not entry and not rolling
	door:SetAttribute("Paired",pair)
	local n=pair and 2 or 1
	door:SetAttribute("Kind",kind)
	door:SetAttribute("Outward",s)
	door:SetAttribute("Title",title)
	door:SetAttribute("State","SHUT")
	local function interactive(p)
		p.Transparency=1
		p.CanQuery=true
		p.CastShadow=false
		local prompt=new("ProximityPrompt","ProximityPrompt",p)
		prompt.ObjectText=title
		prompt.ActionText="Open"
		prompt.RequiresLineOfSight=false
		prompt.MaxActivationDistance=6.5
		prompt.HoldDuration=0
		local click=new("ClickDetector","ClickDetector",p)
		click.MaxActivationDistance=prompt.MaxActivationDistance
	end
	-- Only a sound attachment. The controls themselves live on the moving hardware.
	local controller=part(door,"Mechanism",x,5.2,entry and z+half-.39 or pair and z or (id:sub(-4)=="Bay1" and -35.83 or -61.05),.1,.1,.1,iron)
	controller.Transparency=1
	if rolling then
		local animate=new("Script","AnimateHoist",door)
		animate.RunContext=Enum.RunContext.Client
		animate.Source='require(game:GetService("ReplicatedStorage"):WaitForChild("EngineHouseChain")).run(script.Parent)'
		door:SetAttribute("TakeUp",0)
		local az=controller.Position.Z
		for _,d in {-1,1} do
			local chain=model(door,d<0 and "WestChain" or "EastChain")
			local y=22.88
			handHoist(chain,x,d,az,y,top)
			for _,direction in {1,-1} do
				local up=direction>0
				local ax=x+d*1.32
				local at=az+direction*d*.23
				local catch=part(chain,up and "Open" or "Close",ax,5.35,at,.42,2.77,.8,ink)
				catch.Transparency=1
				catch.CastShadow=false
				local prompt=new("ProximityPrompt","Pull",catch)
				prompt.ActionText=up and "Raise" or "Lower"
				prompt.ObjectText=title.." chain"
				prompt.KeyboardKeyCode=up and Enum.KeyCode.E or Enum.KeyCode.F
				prompt.GamepadKeyCode=up and Enum.KeyCode.ButtonX or Enum.KeyCode.ButtonY
				prompt.UIOffset=Vector2.new(0,up and -44 or 44)
				prompt.MaxActivationDistance=8
				prompt.RequiresLineOfSight=true
				prompt.ClickablePrompt=true
				prompt.HoldDuration=4.65
				prompt.Enabled=up
			end
		end
	end
	local function audio(name,asset,volume,speed,loop)
		local player=new("AudioPlayer",name,controller)
		player.Asset="rbxassetid://"..asset
		player.Volume=volume
		player.PlaybackSpeed=speed
		player.Looping=loop
		local emitter=new("AudioEmitter",name.."Emitter",controller)
		emitter.AudioInteractionGroup="Strasburg.RailDrive"
		emitter:SetDistanceAttenuation({[0]=1,[6]=.8,[27]=.22,[52]=0})
		local wire=new("Wire","Wire",player)
		wire.SourceInstance,wire.TargetInstance=player,emitter
	end
	audio("Latch",6342656596,entry and .14 or .25,entry and 1.2 or .82,false)
	if rolling then audio("Hoist",91692145035233,.095,.82,true) end
	for _,k in {-1,1} do
		local edge=z+k*(half+.32)
		part(g,"Jamb",x,foot+h/2,edge,1.42,h,.48,rolling and ink or oxide,nil,true)
		if rolling then
			part(g,"Runner",x+s*.94,foot+h/2,edge,.43,h-.2,.67,"25292c")
			part(g,"Guide seal",x+s*.91,foot+h/2,z+k*(half-.02),.07,h-.38,.28,ink)
		end
	end
	part(g,"Head",x,top+.41,z,1.54,.68,width+1.1,rolling and ink or oxide,nil,true)
	if rolling then
		local axis=V(x+s*2.18,top+1.46,z)
		local function drum(name,offset,len,d,col)
			rod(g,name,axis+V(0,0,offset-len/2),axis+V(0,0,offset+len/2),d,col)
		end
		drum("Barrel hood",0,width+.64,2.87,"303338")
		for _,k in {-1,1} do
			drum("End cap",k*(half+.4),.18,3.01,"45474b")
			drum("Crimp",k*width*.29,.095,2.94,"25262a")
		end
		local box=z-controlSide*(half+1.43)
		part(g,"Gearcase",axis.X,axis.Y,box,3.53,3.5,1.6,"45484c")
		part(g,"Cover",axis.X+s*1.84,axis.Y,box,.16,3.24,1.41,"373a3e")
	end
	-- Hang timber leaves on the outside face of the jamb.
	x+=s*(rolling and .91 or (entry and .57 or .82))
	local barrier=part(door,"Barrier",x,foot+h/2,z,.38,h,width,ink,nil,true)
	barrier.Transparency=1
	barrier.CastShadow=false
	door:SetAttribute("Closed",barrier.CFrame)
	door:SetAttribute("Size",barrier.Size)
	local panels=new("Folder","Panels",door)
	for j=1,n do
		local section=model(panels,tostring(j))
		local y=foot+h/2
		local wide=if pair then half-.15 else width-.13
		local mid=if pair then z+(j-1.5)*half else z
		local center=V(x,y,mid)
		if rolling then
			local p=part(section,"Panel",x,y,mid,.22,h,wide,"3d4249")
			-- Fixed pitch, clipped at the hood. Just the curtain and shoe move.
			for _,face in {Enum.NormalId.Left,Enum.NormalId.Right} do
				local gui=new("SurfaceGui","Shutter",p)
				gui.Face=face
				gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
				gui.PixelsPerStud=30
				gui.LightInfluence=1
				gui.MaxDistance=450
				gui.ClipsDescendants=true
				local band=new("Frame","Interlocking steel",gui)
				band.AnchorPoint=Vector2.new(0,1)
				band.Position=UDim2.fromScale(0,1)
				band.Size=UDim2.new(1,0,0,90)
				band.BorderSizePixel=0
				band.BackgroundColor3=Color3.new(1,1,1)
				local grad=new("UIGradient","Rolled edge",band)
				grad.Rotation=90
				local keys={}
				for j=0,5 do
					for i,col in {"0f1419","515862","313741"} do
						table.insert(keys,ColorSequenceKeypoint.new((j+({0,.23,.81})[i])/6,rgb(col)))
					end
				end
				table.insert(keys,ColorSequenceKeypoint.new(1,rgb("0f1419")))
				grad.Color=ColorSequence.new(keys)
				for j=1,9 do
					local copy=band:Clone()
					copy.Position=UDim2.new(0,0,1,-j*90)
					copy.Parent=gui
				end
			end
			part(section,"Shoe",x,foot+.39,z,.52,.62,width-.32,"222529")
		else
			part(section,"Panel",x,y,mid,.26,h-.09,wide-.16,"d1bd94",wood)
			if id=="WestStores" then
				part(section,"Brush seal",x,foot-.12,mid,.09,.49,wide+.005,"2b2723")
			end
			local stile=if train then .79 else .49
			local span=wide-2*stile
			local riseY=h/2-stile*1.5
			for _,k in {-1,1} do
				part(section,"Stile",x,y,mid+k*(wide-stile)/2,.47,h-.25,stile,oxide,wood)
			end
			for k=-1,1 do
				part(section,"Rail",x,y+k*(h/2-stile/2-.13),mid,.44,stile,span,oxide,wood)
			end
			for _,k in {-1,1} do
				local at=center+V(0,k*h*.25,0)
				for _,dir in {-1,1} do
					local a=V(0,riseY/2,dir*span/2)
					local p=bar(section,"Diagonal",at-a,at+a,.37+dir*.032,stile*.77,oxide)
					p.Material=wood
				end
			end
			local hinge=j==1 and -1 or 1
			for _,level in {-.39,0,.39} do
				local pivot=V(x+s*.29,y+level*h,mid+hinge*(pair and half/2 or width/2))
				rod(section,"Pintle",pivot-V(0,.46,0),pivot+V(0,.46,0),.25,ink)
				part(section,"Strap hinge",x+s*.305,pivot.Y,pivot.Z-hinge*.82,.1,.24,1.66,ink)
			end
			if pair then
				-- Each leaf has its own handhold and a push target on the timber face.
				local at=mid-hinge*(wide/2-.94)
				for _,face in {-1,1} do
					local dx=x+.47*face
					rod(section,"Iron pull",V(dx,4.55,at),V(dx,5.67,at),.115,ink)
					for _,dy in {4.55,5.67} do
						rod(section,"Return",V(x+.105*face,dy,at),V(dx,dy,at),.13,iron)
						part(section,"Foot",x+.188*face,dy,at,.151,.32,.26,ink)
					end
				end
				local push=part(section,"Push",x,5.11,mid-hinge*wide*.16,1.82,6,wide*.63,ink)
				interactive(push)
				push.CanTouch=true
				push.ProximityPrompt.ActionText="Push open"
				push.ProximityPrompt.MaxActivationDistance=7.5
				push.ClickDetector.MaxActivationDistance=7.5
			end
		end
		if entry then
			for _,d in {-1,1} do
				part(section,"Escutcheon",x+d*.31,y-.69,z+half-.39,.12,1.22,.34,gold)
			end
			local push=part(section,"Push",x-s*.63,5.11,z,.82,6,width-.54,ink)
			push.CanTouch=true
			push.CastShadow=false
			push.Transparency=1
			local latch=model(section,"Lever")
			local spindle=C(x,y-.63,z+half-.39)
			local axle=part(latch,"Spindle",spindle.X,spindle.Y,spindle.Z,1,.23,.23,gold)
			axle.Shape=Enum.PartType.Cylinder
			for _,d in {-1,1} do
				local lever=part(latch,"Brass lever",x+d*.48,y-.63,spindle.Z-.42,.99,.17,.17,"cdac6b")
				lever.Shape=Enum.PartType.Cylinder
				lever.CFrame*=R(0,math.pi/2,0)
				part(latch,"Return",x+d*.41,y-.63,spindle.Z-.88,.24,.16,.16,gold)
			end
			interactive(part(latch,"Grip",x,y-.63,spindle.Z-.43,1.33,1.15,1.48,iron))
			latch.WorldPivot=spindle
			latch:SetAttribute("Offset",C(x,y,z):ToObjectSpace(spindle))
		end
		section.WorldPivot=C(center)
	end
	if pair then
		local second=barrier:Clone()
		second.Name="OtherLeaf"
		second.Parent=door
		for i,p in {barrier,second} do
			p.Size=V(.42,h-.12,half-.16)
			p.CFrame=panels[tostring(i)]:GetPivot()
		end
	end
end

for _,s in {-1,1} do
	local side=s<0 and "West" or "East"
	local x=s<0 and -767.12 or -573.12
	local g=chunk(side.." front")
	local function pier(a,b,bottom,top)
		masonry(g,x,(bottom+top)/2,(a+b)/2,1.08,top-bottom,b-a)
	end
	-- Each opening is independent. Only the west tracks connect to the yard ladder.
	local left=-95.82
	for _,v in {{-84,14.2,16.75,"Stores","Stores",-1},{-66.25,5.7,10.48,"Crew","Entry",1},
		{-48.32,20.5,26.45,"Bay2","Rail",-1},{-23.34,20.5,26.45,"Bay1","Rail",1}} do
		local z,w,y,key,kind,control=table.unpack(v)
		local a,b=z-w*.5,z+w*.5
		pier(left,a,-.95,23.51)
		if y<23.5 then pier(a,b,y,23.51) end
		if y>23.5 then
			pier(left,a,23.51,28.34)
			pier(a,b,y,28.34)
		end
		if left> -77 and y<23.5 then pier(left,b,23.51,28.34) end
		local title=side.." "..(kind=="Rail" and "bay "..key:sub(-1) or key:lower())
		opening(g,x,s,z,w,y,side..key,title,kind,control)
		left=b
	end
	pier(left,-8.7,-.95,28.34)
	masonry(g,x,25.925,-86.36,1.08,4.83,18.92,"WedgePart")
	local ridge=-36.46
	for _,k in {-1,1} do
		local length=k<0 and 40.44 or 27.76
		local wedge=part(g,"Gable",x,33.45,ridge+k*length/2,1.1,10.22,length,"c6b693",wood,true,"WedgePart")
		if k==1 then wedge.CFrame*=R(0,math.pi,0) end
		for j=1,math.floor(length/1.06)-1 do
			local h=10.22*(1-j*1.06/length)
			part(g,"Board seam",x+s*.632,28.34+h/2,ridge+k*j*1.06,.16,h,.091,"927f61",wood)
		end
	end
	for _,z in {-35.86,-71.6} do
		local y=z< -50 and 21.5 or 24.85
		local cf=C(x+s*1.73,y,z)*R(0,0,-s*.72)
		part(g,"Wall bracket",x+s*.98,y+.25,z,1.02,.33,.61,iron)
		local body=part(g,"Floodlight",0,0,0,.48,1.26,1.99,ink)
		body.CFrame=cf
		local lens=part(g,"Reflector",0,0,0,.08,.94,1.67,"ffe1af",Enum.Material.Neon)
		lens.CFrame=cf*C(s*.28,0,0)
		local light=new("SurfaceLight","Apron",lens)
		light.Face=s<0 and Enum.NormalId.Left or Enum.NormalId.Right
		light.Color=rgb("ffe0ab")
		light.Range=34
		light.Angle=96
		light.Brightness=1.45
	end
	local plaque=part(g,"Warning",x+s*.66,12.28,-35.86,.13,1.94,2.55,"e1dac1")
	label(plaque,s,"NO ADMITTANCE\n────────────\nEMPLOYEES ONLY",ink,Enum.Font.Oswald)
	part(g,"Disconnect",x+s*.94,5.36,-35.86,.74,2.11,1.34,"474d50")
	part(g,"Cabinet door",x+s*1.36,5.36,-35.86,.13,1.89,1.13,"53595c")
	for _,z in {-36.22,-35.62} do
		rod(g,"Conduit",V(x+s*.73,1,z),V(x+s*.73,4.42,z),.135,iron)
	end
	rod(g,"Feed",V(x+s*.68,6.31,-37.35),V(x+s*.68,25.92,-37.35),.14,iron)
	rod(g,"Feed elbow",V(x+s*.68,6.31,-37.35),V(x+s*.68,6.31,-35.86),.14,iron)
end

-- Local soot and oil on the actual surfaces. No coplanar overlay parts.
local wear=chunk("Weathering")
local noise=Random.new(765)
local function surface(p,face,w,h)
	local gui=new("SurfaceGui","Patina",wear)
	gui.Adornee=p
	gui.Face=face
	if face==Enum.NormalId.Top then w,h=h,w end
	gui.CanvasSize=Vector2.new(w*11,h*11)
	gui.LightInfluence=1
	gui.MaxDistance=310
	gui.ClipsDescendants=true
	return gui
end
local function mark(gui,u,v,w,h,opacity,col)
	if gui.Face==Enum.NormalId.Top then u,v,w,h=1-v,u,h,w end
	local spot=new("ImageLabel","Stain",gui)
	spot.AnchorPoint=Vector2.new(.5,.5)
	spot.Position=UDim2.fromScale(u,v)
	spot.Size=UDim2.fromScale(w,h)
	spot.BackgroundTransparency=1
	spot.Image="rbxasset://textures/particles/smoke_main.dds"
	spot.ImageColor3=rgb(col or "161313")
	spot.ImageTransparency=1-opacity
end
for _,g in chunks do
	for _,p in g:GetChildren() do
		if p.Name=="Roof deck" then
			local gui=surface(p,Enum.NormalId.Top,p.Size.X,p.Size.Z)
			for _,v in g:GetChildren() do
				if v.Name=="Curb" then
					local point=p.CFrame:PointToObjectSpace(v.Position)
					if math.abs(point.Z)<p.Size.Z*.5 then
						for i=1,3 do mark(gui,.5+point.X/p.Size.X,.5+point.Z/p.Size.Z,.09+i*.013,.62,.79) end
					end
				end
			end
		elseif p.Name=="Brickwork" and p:IsA("Part") then
			local long=p.Size.X>2
			local face=if long then (p.Position.Z<-50 and Enum.NormalId.Front or Enum.NormalId.Back)
				else (p.Position.X<-670 and Enum.NormalId.Left or Enum.NormalId.Right)
			local gui=surface(p,face,long and p.Size.X or p.Size.Z,p.Size.Y)
			local film=new("Frame","Soot",gui)
			film.BorderSizePixel=0
			film.Size=UDim2.fromScale(1,1)
			film.BackgroundColor3=rgb("38241c")
			film.BackgroundTransparency=.78
			if p.Size.X>100 then
				for j=1,24 do
					mark(gui,j/24,noise:NextNumber(.07,.96),.14,1.6,noise:NextNumber(.12,.39))
				end
			end
		end
	end
end
for _,p in M:GetChildren() do
	if p:IsA("Part") and near(p.Position.X,-669.8) and near(p.Position.Y,-4.5) and near(p.Size.X,194)
		and (near(p.Position.Z,-14.31) or near(p.Position.Z,-35.81) or near(p.Position.Z,-73.56)) then
		local gui=surface(p,Enum.NormalId.Top,194,p.Size.Z)
		for i=1,38 do
			local size=noise:NextNumber(4,19)
			local s=i%2==1 and 1 or -1
			local v=p.Size.Z>30 and .96 or .5+s*.4
			mark(gui,noise:NextNumber(),v+noise:NextNumber(-.15,.15),size/194,size*1.3/p.Size.Z,noise:NextNumber(.44,.95))
		end
		for i=1,23 do
			local size=noise:NextNumber(2,7)
			mark(gui,noise:NextNumber(),noise:NextNumber(),size/194,size*1.28/p.Size.Z,.94,"141110")
		end
	end
end

master:Destroy()
if not archive then
	archive=new("Folder","EngineHouseOriginal",SS)
	archive:SetAttribute("Lift",rise)
	new("ObjectValue","Shell",archive).Value=walls[1]
	for _,x in old do
		local ref=new("ObjectValue","OriginalParent",archive)
		ref.Value=x.Parent
		new("ObjectValue","Source",ref).Value=x
		x.Parent=archive
	end
	for _,x in roof do
		new("ObjectValue","Raised",archive).Value=x
		x:PivotTo(x:GetPivot()+V(0,rise,0))
	end
	for _,x in keep do
		new("ObjectValue","Post",archive).Value=x
		x.Size+=V(0,rise,0)
		x.Position+=V(0,rise/2,0)
	end
else
	house:Destroy()
end
if not archive:GetAttribute("Hangers") then
	for _,p in workspace:GetChildren() do
		if p:IsA("Part") and near(p.Size.Y,2.565) and p.Position.X>-770 and p.Position.X<-570
			and (near(p.Position.Z,-83.21) or near(p.Position.Z,-67.38)) and p.Position.Y>18 and p.Position.Y<24 then
			new("ObjectValue","Raised",archive).Value=p
			p.Position+=V(0,rise,0)
		end
	end
	archive:SetAttribute("Hangers",true)
end
-- Save the positions of the parked east exhibits and their associated work scenes.
if not archive:FindFirstChild("EastApron") then
	local moves={
		{workspace["SRC 7312"],8.75,-554.54},
		{workspace['SRC Vintage Set "Rutland 9194" Boxcar'],10.5,-541.34},
		{workspace['Coach No.65 "Walnut Hollow"'],10.5,-463.28},
		{workspace["Man Made Objects"].floodlight_generator_nolight_model,5,-565}
	}
	for _,item in workspace:GetChildren() do
		if item.Name=="Crew Workman Model #2" or item.Name=="Paint Brush" or item.Name=="metalladder001" then
			local p=item:GetPivot().Position
			if p.X>-505 and p.X< -429 and math.abs(p.Z+40)<2 then table.insert(moves,{item,10.5,p.X}) end
		end
	end
	for _,item in workspace["Man Made Objects"]:GetChildren() do
		if item:IsA("BasePart") and (item.Position-Vector3.new(-565.18,2.51,-71)).Magnitude<1.55 then
			table.insert(moves,{item,5,item.Position.X})
		end
	end
	assert(#moves==14,"Verify the east apron before moving its contents")
	for _,v in moves do assert(near(v[1]:GetPivot().X,v[3]),"Moved apron prop "..v[1].Name) end
	local record=new("Folder","EastApron",archive)
	for _,v in moves do
		local ref=new("ObjectValue","Position",record)
		ref.Value=v[1]
		local cf=v[1]:GetPivot()
		ref:SetAttribute("Original",cf)
		ref:SetAttribute("Shift",v[2])
		v[1]:PivotTo(cf+V(v[2],0,0))
	end
end
-- Square the rolling chest, its three loose tools, and the cart to the centre aisle.
if not archive:GetAttribute("Aisle") then
	local chest=workspace["roll cab"]
	local pivot=chest:GetBoundingBox()
	local change=C(pivot.X,pivot.Y,-35.84)*R(0,math.rad(-63.025),0)*C(-pivot.Position)
	local function move(x,cf)
		local ref=new("ObjectValue","AisleProp",archive)
		ref.Value=x
		ref:SetAttribute("Original",x:GetPivot())
		x:PivotTo(cf)
	end
	for _,p in M:GetChildren() do
		if not p:IsA("MeshPart") then continue end
		if (p.Position-pivot.Position).Magnitude<3 then
			move(p,change*p:GetPivot())
		elseif near(p.Position.X,-608.83) and near(p.Position.Z,-36.39) then
			move(p,C(p.Position.X,p.Position.Y,-35.84)*R(0,-math.pi/2,0)*p.PivotOffset)
		end
	end
	move(chest,change*chest:GetPivot())
	archive:SetAttribute("Aisle",true)
end
if not archive:FindFirstChild("RetiredGlazing") then
	local retired=new("Folder","RetiredGlazing",archive)
	for _,p in M:GetChildren() do
		if obsolete(p) then p.Parent=retired end
	end
end
if not archive:FindFirstChild("RetiredRoof") then
	local retired=new("Folder","RetiredRoof",archive)
	for _,v in archive:GetChildren() do
		if v.Name~="Raised" then continue end
		local p=v.Value
		if p:IsA("UnionOperation") and p.Size.X>195.6 and (near(p.Position.Y,33.518) or near(p.Position.Y,25.811))
			or p:IsA("Part") and p.Size.Magnitude>25 and p.Size.X<1 and p.Size.Z>25 and p.Parent==M
			or p:IsA("Part") and p.Parent==M and p.Size.X>195 and p.Size.Y<.5 then
			p.Parent=retired
		end
	end
end
-- Preserve the exact finish of retained pieces for the restore command.
local finishes=archive:FindFirstChild("Finishes") or new("Folder","Finishes",archive)
local saved={}
for _,ref in finishes:GetChildren() do saved[ref.Value]=true end
local function finish(p,col)
	if not saved[p] then
		local ref=new("ObjectValue","Finish",finishes)
		ref.Value=p
		ref:SetAttribute("Color",p.Color)
		if p:IsA("UnionOperation") then ref:SetAttribute("Solid",p.UsePartColor) end
		saved[p]=true
	end
	if p:IsA("UnionOperation") then p.UsePartColor=true end
	p.Color=rgb(col)
end
for _,ref in archive:GetChildren() do
	if ref.Name=="Post" then finish(ref.Value,"373737") end
	if ref.Name~="Raised" or not ref.Value:IsDescendantOf(workspace) then continue end
	local p=ref.Value
	if p:IsA("Model") then
		for _,beam in p:GetDescendants() do if beam:IsA("BasePart") then finish(beam,"312f2d") end end
	elseif p:IsDescendantOf(workspace.Lights) then
		if p:IsA("Part") then finish(p,"e9cf9f") end
	elseif p:IsA("UnionOperation") then
		finish(p,p.Size.Y>9 and p.Size.Y<12 and (p.Position.X < -700 and "555251" or "686763") or "3c3a39")
	end
end
for _,p in M:GetChildren() do
	if p:IsA("Part") and near(p.Position.X,-669.8) and near(p.Position.Y,-4.5) and near(p.Size.X,194)
		and (near(p.Position.Z,-14.31) or near(p.Position.Z,-35.81) or near(p.Position.Z,-73.56)) then
		finish(p,near(p.Position.Z,-35.81) and "48494b" or "515358")
	end
end
for _,cab in workspace:GetChildren() do
	if not cab:IsA("Model") or not cab.Name:match("^roll cab") then continue end
	local center=cab:GetBoundingBox()
	if center.X < -760 or center.X > -580 or center.Z < -77 or center.Z > -10 then continue end
	for _,p in cab:GetDescendants() do
		if p:IsA("BasePart") and p.Color:ToHex()=="c4281c" then finish(p,"792f26") end
	end
end
replacement.Parent=workspace
for _,group in chunks do group.Parent=replacement task.wait() end
for _,d in batches do d.Parent=doors task.wait() end
return ("Installed %d doors, %d descendants"):format(#batches,#replacement:GetDescendants())
