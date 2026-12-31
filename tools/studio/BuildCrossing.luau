-- Static fabrication in Edit. The original post frames fix the road bearings.
-- Local +X runs across the road. -Z faces the driver. All distances are studs.
local V, C, R = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local steel, dark, iron = rgb(184,184,176), rgb(31,32,34), rgb(93,90,82)
local white, red = rgb(236,234,221), rgb(190,43,41)
local metal, glass = Enum.Material.Metal, Enum.Material.Glass
-- The submitted Paradise Lane view predates the WCH replacement.
local earlyParadise={road="Paradise Lane",drive="RACO Hydraulic",heads={"Safetran","RACO"},bell="RACO",side="South",speed=.279,half=.565}
local roads = {
	{road="Paradise Lane", drive="WCH Style 4", heads={"WCH","WCH"}, bell="WCH II", side="South", speed=.32, half=.5},
	{road="Esbenshade Road", drive="WRRS 3564", heads={"WRRS","WRRS"}, bell="WRRS", side="North", speed=.29, half=.56},
	{road="Cherry Hill Road", drive="RACO Hydraulic", heads={"RACO","RACO"}, bell="Griswold", side="North", speed=.27, half=.59},
	{road="Black Horse Road", drive="WRRS / US&S 10", heads={"WABCO","WRRS"}, bell="WRRS", side="South", speed=.31, half=.54},
}

local function create(kind, parent, name)
	local obj = Instance.new(kind)
	obj.Name = name
	obj.Parent = parent
	return obj
end

local function part(parent, name, frame, size, color, material, shape)
	local p = Instance.new("Part")
	p.Name, p.Anchored = name, true
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.Material, p.Color = material or metal, color
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Size, p.CFrame = size, frame
	p.CastShadow = size.X * size.Y * size.Z > .75
	p.Parent = parent
	return p
end

local function disc(parent, name, frame, width, depth, color, material)
	return part(parent, name, frame * R(0,math.pi/2,0), V(depth,width,width), color, material, Enum.PartType.Cylinder)
end

local function post(parent, name, frame, width, height, color)
	return part(parent, name, frame * R(0,0,math.pi/2), V(height,width,width), color, metal, Enum.PartType.Cylinder)
end

local function face(parent, side, resolution, range)
	local gui = create("SurfaceGui",parent,"Enamel")
	gui.Face, gui.CanvasSize = side, resolution
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.LightInfluence, gui.MaxDistance = .65, range
	return gui
end


local brushed = rgb(151,151,144)
local oxide = rgb(110,75,53)
local zinc = rgb(197,198,191)
local tau = math.pi*2
local plastic = Enum.Material.SmoothPlastic
local cyl = Enum.PartType.Cylinder
local function rod(parent,name,a,b,width,color)
	local x = (b-a).Unit
	local ref = if math.abs(x.Y)>.96 then Vector3.zAxis else Vector3.yAxis
	local cf = CFrame.fromMatrix((a+b)/2,x,ref:Cross(x).Unit)
	return part(parent,name,cf,V((b-a).Magnitude,width,width),color,metal,cyl)
end

-- Make the pressings once, close to the origin. Repeated units share geometry.
local solids = {}
local geometry = game:GetService("GeometryService")
local options = {SplitApart=false,CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Automatic}
local function cut(main,tools)
	local result = geometry:SubtractAsync(main,tools,options)[1]
	assert(result,"Missing casting")
	result.UsePartColor = true
	result.Anchored = true
	result.CanCollide,result.CanTouch,result.CanQuery = false,false,false
	result.CFrame = C()
	return result
end

local function stamp(parent,name,cf,size,color,key,factory)
	if not solids[key] then solids[key]=factory() end
	local p=solids[key]:Clone()
	p.Name,p.Size,p.CFrame,p.Color,p.Material = name,size,cf,color,metal
	p.Parent = parent
	return p
end

local function cutter(cf,size)
	return part(nil,"Tool",cf,size,white)
end

-- Plates have their broad face in XY. Four clipped corners and a rolled edge.
local function casting(parent,name,cf,size,color)
	return stamp(parent,name,cf,size,color,"case",function()
		local cutters={}
		for _,x in {-1,1} do
			for _,y in {-1,1} do
				table.insert(cutters,cutter(C(x*1.31,y*1.31,0)*R(0,0,math.pi/4),V(1,1,4)))
			end
			for _,z in {-1,1} do
				table.insert(cutters,cutter(C(x*1.33,0,z*1.33)*R(0,math.pi/4,0),V(1,4,1)))
				table.insert(cutters,cutter(C(0,x*1.33,z*1.33)*R(math.pi/4,0,0),V(4,1,1)))
			end
		end
		return cut(cutter(C(),V(2,2,2)),cutters)
	end)
end

local function hood()
	-- Cylinder axis X. The lower edge sweeps up towards the mouth.
	local tube = part(nil,"Shade",C(),V(2,2,2),dark,metal,cyl)
	local inside = part(nil,"Bore",C(),V(3,1.91,1.91),dark,metal,cyl)
	return cut(tube,{inside,cutter(C(0,-1.035,0),V(4,2,4)),
		cutter(C(1.13,-.72,0)*R(0,0,.76),V(3.5,2,4))})
end

local function hex(parent,cf,d,color)
	return stamp(parent,"Nut",cf,V(d,d*.866,d*.64),color,"nut",function()
		local cutters={}
		for j = 0,5 do
			local t = R(0,0,(j+.5)*tau/6)
			table.insert(cutters,cutter(t*C(1.866,0,0),V(2,4,4)))
		end
		return cut(cutter(C(),V(2.2,2.2,1)),cutters)
	end)
end

local function label(parent,legend,ratio,font,color,range)
	local gui = face(parent,Enum.NormalId.Front,Vector2.new(ratio*96,96),range)
	local text = create("TextLabel",gui,"Lettering")
	text.Size,text.Position = UDim2.fromScale(.98,.96),UDim2.fromScale(.01,.02)
	text.BackgroundTransparency,text.TextScaled = 1,true
	text.Text,text.Font,text.TextColor3 = legend,font,color
	return text
end

local function crossbuck(mast,cf)
	local sign=create("Model",mast,"Crossbuck")
	for _,side in {-1,1} do
		local mount=cf*C(0,side*.92,.47)
		post(sign,"Strap",mount,.875,.135,brushed)
		part(sign,"Cleat",mount*C(0,0,-.23),V(.85,.43,.224),brushed)
	end
	for _,dir in {1,-1} do
		local f=cf*C(0,0,dir*.065)*R(0,0,math.rad(45*dir))
		local board=part(sign,"Enamel",f,V(7.95,1.38,.105),white,plastic)
		for _,y in {-1,1} do
			part(sign,"Returned edge",f*C(0,y*.68,.034),V(7.95,.036,.163),brushed)
		end
		if dir==1 then
			for _,signX in {-1,1} do
				local tag=part(sign,"Legend",f*C(2.331*signX,0,-.054),V(3.075,1.355,.02),white,plastic)
				local lettering = label(tag,if signX==1 then "R A I L" else "R O A D",2.83,Enum.Font.Highway,dark,620)
				lettering.Size,lettering.Position=UDim2.fromScale(.99,1.16),UDim2.fromScale(.005,-.08)
			end
		else
			local lettering = label(board,"C R O S S I N G",5.55,Enum.Font.Highway,dark,620)
			lettering.Size,lettering.Position=UDim2.fromScale(.99,1.16),UDim2.fromScale(.005,-.08)
			for _,y in {-1,1} do hex(sign,f*C(0,y*.576,-.099),.116,iron) end
		end
	end
end

local function lens(parent,cf,diam,phase,filament,spill)
	local lens=disc(parent,"Lens",cf,diam,.109,rgb(49,6,10),glass)
	lens:SetAttribute("LampPhase",phase)
	if filament then lens:SetAttribute("Filament",true) end
	lens.Reflectance=.015
	if spill then
		local light=create("SpotLight",lens,"Spill")
		light.Face,light.Enabled,light.Shadows=Enum.NormalId.Right,false,false
		light.Color,light.Brightness,light.Range,light.Angle=rgb(255,56,29),if parent.Name=="RACO flashers" or parent.Name=="Safetran flashers" then .88 else 1.6,22,89
	end
	return lens
end

local function signals(mast,cf,make,motel)
	local heads=create("Model",mast,make.." flashers")
	local raco,wch = make=="RACO",make=="WCH"
	local case = if motel then rgb(36,36,38) elseif raco then rgb(42,45,49) elseif wch or make=="WABCO" then brushed else zinc
	local plate = if make=="WRRS" then rgb(46,46,45) else dark
	local yoke = if raco then brushed elseif wch then rgb(153,143,117) else steel
	local hub=cf*C(0,1.36,0)
	post(heads,"Clamp",hub,.93,.73,yoke)
	for _,z in {-1,1} do
		local depth=if raco then .895 else 1.13
		local stem=hub*C(0,0,depth*z)
		disc(heads,"Conduit",hub*C(0,0,.66*z),.34,1.39,yoke)
		casting(heads,"Junction",stem,V(if raco then 1.39 else .74,.71,.56),yoke)
		hex(heads,stem*C(0,0,.323*z),.138,iron)
		for _,side in {-1,1} do
			local x = side*(if raco then 2.328 else 2.32)
			local elbow=stem*C(x,0,0)
			rod(heads,"Cast arm",stem.Position,elbow.Position,.256,yoke)
			post(heads,"Drop",elbow*C(0,-.34,0),.264,.7,yoke)
			part(heads,"Elbow",elbow,V(.34,.34,.34),yoke,metal,Enum.PartType.Ball)
			post(heads,"Union",elbow*C(0,-.4,0),.425,.32,case)
			local f=cf*C(x,0,depth*z)*R(0,(if z<0 then 0 else math.pi)+(if motel and z<0 then -.125 else 0),0)*R(if raco then -.115 else -.044,0,0)
			part(heads,"Reflector bowl",f*C(0,0,.09),V(1.6,1.6,1.12),case,metal,Enum.PartType.Ball)
			disc(heads,"Casting",f*C(0,0,-.056),1.67,.48,case)
			disc(heads,"Rear flange",f*C(0,0,.21),1.73,.084,case)
			disc(heads,"Back of target",f*C(0,0,-.36),3.28,.062,if motel or wch or make=="WABCO" then plate else case)
			disc(heads,"Target",f*C(0,0,-.406),3.28,.046,plate,plastic)
			disc(heads,"Lens seat",f*C(0,0,-.475),1.52,.14,if wch then brushed else rgb(20,20,22))
			local phase = if side*z<0 then 1 else 2
			lens(heads,f*C(0,0,-.561),1.314,phase,not wch,z<0)
			local length=if wch then 1.71 elseif raco then 2.03 else 1.62
			stamp(heads,"Rolled hood",f*C(0,.354,-.52-length/2)*R(0,math.pi/2,0),
				V(length,.756,1.48),rgb(25,26,28),"hood",hood)
			for _,xoffset in {-1,1} do hex(heads,f*C(xoffset*.78,.035,-.465),.095,brushed) end
			hex(heads,f*C(0,-.81,-.461),.095,steel)
		end
	end
end

local function bell(mast,cf,make,sample)
	local bell=create("Model",mast,make.." mechanical bell")
	local f=cf*R(0,-math.pi/2,0)
	local dome=if make=="WCH II" then rgb(115,102,79) else rgb(64,61,59)
	post(bell,"Socket",cf,.99,.61,steel)
	disc(bell,"Body",f*C(0,1.03,0),1.74,.98,steel)
	disc(bell,"Gasket",f*C(0,1.03,.496),1.78,.063,iron)
	disc(bell,"Hinged lid",f*C(0,1.03,.564),1.82,.112,zinc)
	disc(bell,"Gong rim",f*C(0,1.03,-.509),1.88,.177,dome)
	local gong=part(bell,"Gong",f*C(0,1.03,-.588),V(1.866,1.866,.746),dome,metal,Enum.PartType.Ball)
	hex(bell,f*C(0,1.03,-.991),.209,brushed)
	post(bell,"Lid hinge",f*C(.88,1.04,.49),.165,.565,brushed)
	part(bell,"Latch",f*C(-.88,1.05,.525),V(.25,.206,.29),iron)
	local chime=create("Sound",gong,"MechanicalBell")
	chime.SoundId,chime.Looped=sample.SoundId,true
	chime.PlaybackSpeed=sample.PlaybackSpeed
	chime.RollOffMode,chime.RollOffMinDistance,chime.RollOffMaxDistance=Enum.RollOffMode.InverseTapered,38,460
	chime.Volume=math.clamp(sample.Volume*1.65,.45,1.15)
	chime:SetAttribute("Level",chime.Volume)
end

local function pedestal(mast,f,profile)
	local pad=casting(mast,"Concrete plinth",f*C(0,-.65,0),V(3.1,2.2,3.1),rgb(157,149,134))
	pad.Material,pad.CanCollide,pad.CanQuery=Enum.Material.Concrete,true,true
	casting(mast,"Foot plate",f*C(0,.55,0),V(2.19,.213,2.19),steel)
	local box=f*C(0,1.38,-.45)
	casting(mast,"Terminal box",box,V(1.25,1.49,1.07),steel)
	casting(mast,"Terminal lid",box*C(0,0,-.546),V(1.3,1.53,.163),zinc)
	local id=part(mast,"Casting mark",box*C(0,0,-.639),V(.84,.52,.043),steel)
	label(id,profile.drive:split(" ")[1],1.66,Enum.Font.Highway,iron,52)
	for _,x in {-1,1} do
		for _,z in {-1,1} do
			local loc=f*C(.882*x,.703,.876*z)
			post(mast,"Washer",loc,.314,.086,iron)
			hex(mast,loc*C(0,.098,0)*R(math.pi/2,0,0),.239,zinc)
		end
	end
	post(mast,"Lower collar",f*C(0,1.34,0),1.12,1.37,steel)
	post(mast,"Shoulder",f*C(0,2.02,0),1.19,.17,brushed)
end

local function mechanism(mast,base,index,profile)
	local raco,wch=profile.drive=="RACO Hydraulic",profile.drive=="WCH Style 4"
	local length=if raco then 1.837 elseif wch then 2.51 else 2.86
	local height=if raco then 4.93 elseif wch then 3.55 else 3.64
	local depth=if raco then 2.05 else 2.78
	local paint=if wch then steel elseif raco then rgb(166,173,174) else brushed
	local center=base*C(if raco then -.314 else 0,(if raco then .735 else .976)-height/2,0)
	local drive=casting(mast,"Drive",center,V(length,height,depth),paint)
	drive:SetAttribute("Mechanism",profile.drive)
	-- Covers open away from the pole. The journal is near the top of the box.
	local lid=center*C(-length/2,0,0)*R(0,math.pi/2,0)
	casting(mast,"Door seal",lid,V(depth*.979,height*.979,.135),iron)
	casting(mast,"Access door",lid*C(0,0,-.148),V(depth*1.022,height,.268),paint)
	casting(mast,"Rain lip",center*C(0,height/2+.05,0),V(length+.22,.124,depth+.19),zinc)
	local badge=part(mast,"Identification",lid*C(0,-.376,-.306),V(depth*.51,.72,.055),brushed)
	label(badge,profile.drive:split(" ")[1],1.89,Enum.Font.Highway,iron,61)
	if raco then
		for _,z in {-1,1} do
			local latch=center*C(-.85,.74,z*(depth/2+.082))
			part(mast,"Latch plate",latch,V(.82,.146,.147),zinc)
			hex(mast,latch*C(.264,0,z*.118),.187,iron)
			post(mast,"Lock pin",latch*C(-.232,-.192,0),.093,.432,oxide)
		end
		for _,y in {-1,1} do
			casting(mast,"Vent",lid*C(0,1.9*y,-.325),V(.77,.32,.28),steel)
			part(mast,"Vent slit",lid*C(0,1.9*y-.16,-.381),V(.691,.059,.124),dark)
		end
	end
	part(mast,"Hasp",lid*C(0,.991,-.379),V(.159,.828,.155),steel)
	hex(mast,lid*C(0,1.38,-.491),.172,iron)
	casting(mast,"Lock",lid*C(0,.475,-.468),V(.28,.318,.174),oxide)
	for _,y in {-.78,.63} do
		local f=center*C(0,y,0)
		part(mast,"Mast bracket",f*C(length/2+.18,0,0),V(.786,.395,1.62),brushed)
		post(mast,"Split clamp",f*C(center:PointToObjectSpace(mast.Mast.Position).X,0,0),.977,.348,steel)
		for _,z in {-1,1} do
			hex(mast,f*C(-.83,y,z*(depth/2+.056)),.138,iron)
		end
	end
	if not raco then
		local below=center*C(0,-height/2,0)
		for _,z in {-1,1} do
			local seam=center*C(0,-.81,z*(depth/2+.055))
			casting(mast,"Inspection cover",seam,V(length*.79,1.399,.122),steel)
			for _,x in {-1,1} do hex(mast,seam*C(x*.806,-.41,z*.091),.127,iron) end
		end
		casting(mast,"Motor",below*C(.13,-.511,0),V(1.43,1.265,1.44),brushed)
		for _,z in {-1,1} do
			post(mast,"Motor stud",below*C(-.779,-.55,z*.64),.112,1.32,iron)
		end
	end
	local conduit=base:PointToObjectSpace(mast["Terminal box"].Position)
	local start=base*V(.05,-height+.65,-.65)
	local finish=base*(conduit+V(0,.633,0))
	local mid=(start+finish)/2+base.RightVector*(if raco then -1.229 else .16)
	local p=start
	for i=1,6 do
		local t=i/6
		local q=start:Lerp(mid,t):Lerp(mid:Lerp(finish,t),t)
		rod(mast,"Conduit",p,q,.255,iron)
		p=q
	end
	return drive,depth/2+.312
end

local function bands(beam,slope,count)
	for _,side in {Enum.NormalId.Front,Enum.NormalId.Back} do
		local gui=face(beam,side,Vector2.new(1536,math.round(1536*beam.Size.Y/beam.Size.X)),1200)
		gui.LightInfluence=.86
		for i=0,count-1 do
			local tape=create("Frame",gui,"Retroreflector")
			tape.BackgroundColor3,tape.BorderSizePixel=red,0
			tape.Size=UDim2.fromScale(if slope==0 then .51/count else 1/count,.934)
			tape.Position=UDim2.fromScale((i+(if slope==0 then .22 else 0))/count,.033)
			if slope~=0 then
				local g=create("UIGradient",tape,"Cut")
				g.Rotation=if side==Enum.NormalId.Front then slope else -slope
				local key=NumberSequenceKeypoint.new
				g.Transparency=NumberSequence.new({key(0,1),key(.075,1),key(.085,0),key(.915,0),key(.925,1),key(1,1)})
			end
		end
	end
end

-- The photographs show a long plain heel, then five slashed reflective panels.
-- Fit both faces to each section so the stripes remain visible from the track.
local function diagonalTape(arm,frame,len,nearMotel)
	local stations=if nearMotel then {.305,.471,.635,.795,.948} else {.298,.469,.636,.797,.941}
	for i,station in stations do
		local thick=i<=2
		local size=V(len*(if nearMotel then .098 else .111),if thick then .645 else .567,if thick then .282 else .218)
		local panel=stamp(arm,"Reflective band",frame*C(len*station,0,0),size,red,"slash",function()
			local tilt=R(0,0,math.rad(34))
			local tools={}
			for _,s in {-1,1} do
				table.insert(tools,cutter(C(s*1.08,0,0)*tilt*C(s*2,0,0),V(4,6,2)))
			end
			return cut(cutter(C(),V(3,.72,1)),tools)
		end)
		panel.Material=plastic
	end
end

local function gate(mast,base,index,profile,north,travel)
	local drive,offset=mechanism(mast,base,index,profile)
	local raco,wch=profile.drive=="RACO Hydraulic",profile.drive=="WCH Style 4"
	local open=if raco then 86 elseif wch then 87 else 85
	local f=base*R(0,0,math.rad(open))
	local arm=create("Model",mast,"CrossingArms")
	local shaft=disc(arm,"Shaft",f,.56,offset*2+.44,iron)
	arm.PrimaryPart=shaft
	local drop=if raco then 5.196 elseif wch then 3.34 else 3.23
	local start=if raco then 3.157 elseif wch then 2.47 else 2.41
	-- All of the fork and counterweight dimensions are expressed with the arm down.
	for _,sign in {-1,1} do
		local bracket=f*C(0,0,sign*offset)
		local function link(x1,y1,x2,y2,w)
			local angle=math.atan2(y2-y1,x2-x1)
			local length=math.sqrt((x2-x1)^2+(y2-y1)^2)
			casting(arm,"Lift fork",bracket*C((x1+x2)/2,(y1+y2)/2,0)*R(0,0,angle),V(length+.25,w,.22),if raco then steel else zinc)
		end
		if raco then
			link(0,0,start-.436,-drop+.87,.932)
			link(start-.436,-drop+.943,start-.195,-drop+.309,.949)
			link(start-.233,-drop+.36,start+.571,-drop+.36,.356)
			local knee=bracket*C(start-.354,-drop+.684,0)*R(0,0,-1.21)
			part(arm,"Fold",knee,V(.091,.934,.248),brushed)
			hex(arm,bracket*C(start+.326,-drop+.349,sign*.17),.168,iron)
		else
			link(0,0,start-.894,-drop+.204,if wch then 1.087 else .948)
			link(start-.982,-drop,start+.431,-drop,.949)
			for _,dx in {-.686,.184} do
				hex(arm,bracket*C(start+dx,-drop,sign*.168),.177,iron)
			end
			link(-2.71,.16,0,0,.63)
			if not wch or sign>0 then
				local weight=bracket*C(-2.855,.18,sign*.206)
				casting(arm,"Counterweight",weight,V(2.04,1.272,.437),brushed)
				part(arm,"Retaining strap",weight*C(0,0,sign*.223),V(.204,1.366,.081),steel)
			end
		end
		disc(arm,"Boss",bracket,1.1,.247,zinc)
		disc(arm,"Hub",bracket*C(0,0,sign*.16),.718,.227,if raco then rgb(73,56,48) else steel)
		hex(arm,bracket*C(0,0,sign*.321),.265,iron)
	end
	local root=f*C(start,-drop,0)
	if raco then
		casting(arm,"Cross pin",root*C(.153,.336,0),V(.814,.312,2*offset+.185),steel)
		casting(arm,"Ferrule",root*C(.406,0,0),V(.996,.812,.617),brushed)
		for _,x in {.13,.721} do
			disc(arm,"Pin",root*C(x,0,0),.146,.825,iron)
		end
	else
		casting(arm,"Arm carrier",root,V(.62,.588,2*offset+.088),brushed)
	end
	local diagonal=profile==earlyParadise or (raco and not north)
	local slope=if index==4 then -20 else 0
	local len=travel-start
	local joint=start+len*(if profile==earlyParadise then .552 elseif diagonal then .55 elseif raco then .43 else .54)
	local beam=part(arm,"ArmSegment",f*C((start+joint)/2,-drop,0),V(joint-start,.727,.267),white,plastic)
	local tip=part(arm,"Extension",f*C((joint+travel)/2,-drop,0),V(travel-joint,.635,.203),white,plastic)
	beam.CanCollide,beam.CanQuery,tip.CanCollide,tip.CanQuery=true,true,true,true
	if diagonal then
		diagonalTape(arm,root,len,profile==earlyParadise)
	else
		bands(beam,slope,if raco then 2 else 3)
		bands(tip,slope,3)
	end
	for _,x in (if raco then {joint} else {start+1.195,joint}) do
		local sleeve=f*C(x,-drop,0)
		local width=if x==joint then (if raco then .653 else 1.334) else 2.565
		part(arm,"Splice",sleeve,V(width,.778,.328),if raco then white elseif x==joint then zinc else steel)
		for _,dx in {-1,1} do
			for _,y in {-.278,.278} do
				disc(arm,"Through bolt",sleeve*C(dx*(width*.5-.184),y,0),.119,.401,iron)
			end
		end
	end
	part(arm,"Harness",f*C((start+travel)/2,-drop+.28,.155),V(len-.3,.069,.076),dark)
	local markers=if diagonal then {.354,.676,.946} else {.292,.612,1-1.396/len}
	for phase,station in markers do
		local x=start+len*station
		local mount=f*C(x,-drop+.765,0)
		part(arm,"Stem",mount*C(0,-.42,0),V(.225,.582,.226),iron)
		part(arm,"Saddle",mount*C(0,-.575,0),V(if raco then .374 else .532,if raco then .17 else .256,.385),brushed)
		disc(arm,"Marker",mount,.565,.33,dark)
		for _,z in {-1,1} do
			local light=lens(arm,mount*C(0,0,z*.203),if raco then .409 else .495,phase,false,false)
			if raco then light:SetAttribute("SmallMarker",true) end
		end
	end
	for _,p in arm:GetChildren() do
		if p~=shaft then
			p.Massless=true
			local weld=create("WeldConstraint",shaft,"Arm weld")
			weld.Part0,weld.Part1=shaft,p
		end
		p.Anchored=false
	end
	local a,b=create("Attachment",drive,"Journal"),create("Attachment",shaft,"Spindle")
	a.CFrame=drive.CFrame:ToObjectSpace(base*R(0,-math.pi/2,0))
	b.CFrame=R(0,-math.pi,0)
	local h=create("HingeConstraint",drive,"Servo")
	h.Attachment0,h.Attachment1=a,b
	h.LowerAngle,h.UpperAngle,h.LimitsEnabled=0,open,true
	h.AngularSpeed,h.ServoMaxTorque,h.TargetAngle=profile.speed,35000,open
	h.AngularResponsiveness=6
	h.ActuatorType=Enum.ActuatorType.Servo
end

-- Road deck and terrain heights measured separately from the existing post frames.
local datum = {
	{{6.43,5.21},{6,4.59}},
	{{5.84,5.26},{4.98,4.23}},
	{{6.8,6.42},{6.53,5.4}},
	{{6.7,7.12},{6.63,6.09}},
}
local numbers={"856-455W","856-457K","856-459Y","856-460T"}
local function identification(mast,cf,index)
	casting(mast,"Crossing ID",cf,V(1.817,1.405,.089),white)
	local blue=casting(mast,"Blue enamel",cf*C(0,0,-.049),V(1.729,1.325,.038),rgb(37,127,183))
	local gui=face(blue,Enum.NormalId.Front,Vector2.new(390,290),130)
	local function line(text,y,h)
		local row=create("TextLabel",gui,"Legend")
		row.Text,row.BackgroundTransparency,row.TextColor3=text,1,white
		row.Font,row.TextScaled=Enum.Font.Highway,true
		row.Size,row.Position=UDim2.fromScale(.907,h),UDim2.fromScale(.046,y)
	end
	line("STRASBURG RAIL ROAD",.052,.235)
	line(string.upper(roads[index].road),.296,.243)
	line(numbers[index],.545,.369)
	for _,x in {-1,1} do hex(mast,cf*C(x*.8,0,-.085),.074,zinc) end
end

-- Separate signpost on the motel approach, clear of the moving forks.
local function trackWarning(mast,base,lamps,ground)
	local x,z=.032,-2.162
	local y=lamps-4.033
	local stand=create("Model",mast,"Do not stop on tracks")
	local back=base*C(x,y,z)
	local height=y+2.12+ground
	part(stand,"Channel",base*C(x,height/2-ground,z+.154),V(.23,height,.18),brushed)
	for _,side in {-1,1} do
		part(stand,"Return",base*C(x+side*.119,height/2-ground,z+.224),V(.037,height,.122),steel)
	end
	for i=0,8 do
		disc(stand,"Perforation",back*C(0,-2.71-i*.39,.054),.076,.026,iron)
	end
	local blank=casting(stand,"Aluminum",back,V(4.194,4.976,.095),white)
	blank.Material=plastic
	local gui=face(blank,Enum.NormalId.Front,Vector2.new(360,426),520)
	gui.LightInfluence=.86
	local border=create("Frame",gui,"Black keyline")
	border.Position,border.Size=UDim2.fromOffset(14,14),UDim2.fromOffset(332,398)
	border.BackgroundTransparency=1
	create("UICorner",border,"Radius").CornerRadius=UDim.new(0,19)
	local outline=create("UIStroke",border,"Outline")
	outline.Color,outline.Thickness=dark,8
	for i,legend in {"DO NOT","STOP","ON","TRACKS"} do
		local line=create("TextLabel",gui,"Line "..i)
		line.BackgroundTransparency,line.TextScaled=1,true
		line.Font,line.TextColor3,line.Text=Enum.Font.Highway,dark,legend
		line.Size,line.Position=UDim2.fromOffset(315,95),UDim2.fromOffset(23,23+(i-1)*95)
	end
	for _,dy in {-2.09,2.09} do hex(stand,back*C(0,dy,-.081),.102,brushed) end
end

local function fabricate(display,base,index,sound,profile)
	local raco=profile.drive=="RACO Hydraulic"
	local wch=profile.drive=="WCH Style 4"
	local north=base.LookVector.Z>0
	local side=if north then "North" else "South"
	local pos=if north then 1 else 2
	local heights=datum[index][pos]
	local foot=base*C(0,-heights[1],0)
	local mast=create("Model",display,side)
	local lamps=if raco then 8.955 else 8.92
	local cross=lamps+(if wch then 5.65 else 6.32)
	local cap=cross+(if wch and north then 6.88 else 3.63)
	local diameter=if raco then .625 else .785
	local pole=post(mast,"Mast",base*C(0,(cap-heights[1]+.48)/2,0),diameter,cap+heights[1]-.48,if raco then brushed else steel)
	pole.CanCollide,pole.CanQuery=true,true
	pedestal(mast,foot,profile)
	for _,y in {lamps-1.61,lamps+2.56,cross+2.11} do
		post(mast,"Band",base*C(0,y,0),diameter+.054,.086,iron)
	end
	signals(mast,base*C(0,lamps,0)*R(0,if profile==earlyParadise then (if north then .136 else -.265) else 0,0),profile.heads[pos],profile==earlyParadise)
	crossbuck(mast,base*C(0,cross,-.48))
	if profile==earlyParadise and not north then
		trackWarning(mast,base,lamps,heights[1])
		identification(mast,base*C(0,lamps-2.04,.54)*R(0,math.pi,0),index)
	else
		identification(mast,base*C(0,lamps-2.04,-.54),index)
	end
	if side==profile.side then
		bell(mast,base*C(0,cap,0),profile.bell,sound)
	else
		post(mast,"Finial",base*C(0,cap,0),diameter+.14,.21,brushed)
	end
	if wch and north then
		for _,z in {-1,1} do
			part(mast,"Keeper guide",base*C(2,cap-1.47,z*.38)*R(0,z*.083,0),V(4.46,.29,.12),zinc)
		end
	end
	local driveX=if raco then -.974 else -1.93
	-- Height of the drive shaft above each road deck.
	local driveY=(if raco then 9.74 elseif index==1 then 8.35 else 8.24)-heights[2]
	gate(mast,base*C(driveX,driveY,0),index,profile,north,if index==4 then 25.9 elseif profile==earlyParadise and not north then 29.75 elseif raco then 28.79 else 28.32)
end

local function build(original,index,paradiseEra)
	local profile = if index==1 and paradiseEra~="WCH" then earlyParadise else roads[index]
	local result = Instance.new("Model")
	result.Name = original.Name
	result:SetAttribute("Road",profile.road)
	result:AddTag("StrasburgCrossing")
	local display = create("Model",result,"Signals")
	display.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	display:SetAttribute("Revision",if profile==earlyParadise or index==3 then 3 else 2)
	if index==1 then display:SetAttribute("Equipment",if profile==earlyParadise then "Pre-2015" else "WCH") end
	display:SetAttribute("HalfPeriod",profile.half)
	display:SetAttribute("Phase",0)
	display:SetAttribute("Ring",false)
	display:AddTag("CrossingDisplay")
	local sound = original["GS Type 2 E-BEll"].Sounder.Sound
	local center = Vector3.zero
	for _,item in original:GetChildren() do
		if item.Name == "Activate" or item.Name == "Deactivate" or item.Name == "ControlBox" then
			local copy = item:Clone()
			for _,v in copy:GetDescendants() do
				if v:IsA("LuaSourceContainer") and not v.Enabled then v:Destroy() end
			end
			copy.Parent = result
		elseif item.Name == "Post" then
			local base = item:GetPivot()*C(0,-5.2,0)
			center += base.Position/2
			fabricate(display,base,index,sound,profile)
		end
	end
	assert(display:FindFirstChild("North") and display:FindFirstChild("South"))
	display:SetAttribute("Center",center)
	local box = result.ControlBox
	box.IsOn.Value, box.FlasherCircuit.Value = false,false
	box.Configuration.GateLowerDelay.Value = 3
	box.Configuration.ActiveUntilGateRaised.Value = true
	box.SignalValues.Signal1.Value = 1
	for _,v in box.CrossingValues:GetChildren() do v.Value = v.Name=="GateRaised" end
	result.WorldPivot = original:GetPivot()
	return result
end

return build
