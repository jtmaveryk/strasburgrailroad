-- All four driver pairs and the Baker gear follow the same quartered crank.
local tween=game:GetService("TweenService")
local tags=game:GetService("CollectionService")
local engines={}
local S=6.4*12/56
local R,T,base=69/24,17/12,27.604166667
local valveHeight=5.15
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local function at(x,z) return V(-x*S,z*S,0) end
local sin,cos,sqrt=math.sin,math.cos,math.sqrt
-- Same pin geometry as baker.py. Solve the two coupled loops without
-- stretching links, including the valve spindle's horizontal slide.
local function baker(rod,k,u,v,head,g)
    local ex,ez=base+.94*v-.22*u,R-.94*u-.22*v
    local px,pz=20.42-1.8*sin(g),5.46+1.8*cos(g)
    local a,b=0,0
    local tx,tz,mx,mz,lx,lz,sb,cb
    for i=1,7 do
        local sa,ca=sin(a),cos(a)
        sb,cb=sin(b),cos(b)
        tx,tz=19.18+1.24*cb,7.26+1.24*sb
        mx,mz=tx+1.53*sa,tz-1.53*ca
        lx,lz=tx+3.04*sa,tz-3.04*ca
        local dx,dz,fx,fz=lx-ex,lz-ez,mx-px,mz-pz
        local f=(dx*dx+dz*dz-7.32^2)/2
        local h=(fx*fx+fz*fz-1.53^2)/2
        if math.abs(f)+math.abs(h)<1e-9 then break end
        local p,q=3.04*(dx*ca+dz*sa),1.24*(dz*cb-dx*sb)
        local r,s=1.53*(fx*ca+fz*sa),1.24*(fz*cb-fx*sb)
        local det=p*s-q*r
        a-=(s*f-q*h)/det
        b-=(p*h-r*f)/det
    end
    local qx,qz=19.18+1.94*sb,7.26-1.94*cb
    local c=0
    local cx,cz,ux,uz,sc
    for i=1,7 do
        local cc=cos(c)
        sc=sin(c)
        cz=valveHeight+.35*cc
        local span=sqrt(5.42^2-(qz-cz)^2)
        cx=qx-span
        ux,uz=cx+2.58*sc,cz-2.58*cc
        local dx,dz=ux-head,uz-2.74
        local err=dx*dx+dz*dz-2.8^2
        if math.abs(err)<1e-9 then break end
        c-=err/2/(dx*(2.58*cc+(qz-cz)*.35*sc/span)+dz*2.23*sc)
    end
    local valve=cx+.35*sc
    rod("Yoke"..k,20.42,5.46,px,pz)
    rod("Swing"..k,px,pz,mx,mz)
    rod("Link"..k,tx,tz,lx,lz)
    rod("Crank"..k,19.18,7.26,tx,tz)
    rod("Ecc"..k,lx,lz,ex,ez)
    rod("Radius"..k,qx,qz,cx,cz)
    rod("Valve"..k,valve-3.5,valveHeight,valve,valveHeight)
    rod("Union"..k,head,2.74,ux,uz)
    rod("Lever"..k,ux,uz,cx,cz)
end
-- Keep both ends seated. Intersect the two fixed chord lengths at the
-- hanging bend, carrying its original outward offset through each turn.
local function water(first,last,relative)
    local a,b=first.C0.Position,last.C0.Position
    local u,v=first:GetAttribute("ToBend"),last:GetAttribute("ToBend")
    local endPos=relative*last:GetAttribute("Socket")
    local span=endPos-a
    local d=span.Magnitude
    if d<.001 then return end
    local axis=span/d
    local offset=(d*d+u:Dot(u)-v:Dot(v))/(2*d)
    local rest=(b-a).Unit
    local pole=CFrame.fromRotationBetweenVectors(rest,axis)*(u-rest*u:Dot(rest)).Unit
    local bend=axis*offset+pole*sqrt(math.max(0,u:Dot(u)-offset*offset))
    first.Transform=CFrame.fromRotationBetweenVectors(u,bend)
    last.Transform=C(endPos-b)*CFrame.fromRotationBetweenVectors(v,bend-span)
end
local function doors(pose,f)
    pose("FireLever",A(-1.105*f,0,0))
    pose("FireLeft",A(.586*f,0,0))
    pose("FireRight",A(-.586*f,0,0))
end
local function optics(m,h)
    local lens=m.Mars
    return {steady=h.Headlamp.Headlamp,search=lens.NKP_Mars.MarsBeam.MarsBeam,
        reflector=lens.MarsGlow,bulb=lens.MarsCore,glass={m.HeadGlass1,m.HeadGlass2},
        cores={m.HeadCore1,m.HeadCore2},globes={m.CabGlobe1,m.CabGlobe2}}
end
local function illuminate(o,head,mars,cab,axis)
    -- Direct glare peaks as the reflector crosses the viewer's sightline.
    if head==o.head and mars==o.mars and cab==o.cab and math.abs(axis-o.axis)<.004 then return end
    o.head,o.mars,o.cab,o.axis=head,mars,cab,axis
    o.steady.Enabled=head>.01
    o.steady.Brightness=6.3*head
    o.search.Enabled=mars>.01
    o.search.Brightness=9.5*mars
    for i,glass in o.glass do
        glass.Transparency=1-.72*head
        o.cores[i].Transparency=1-head
        o.cores[i].Color=Color3.fromRGB(255,241,194)
    end
    o.reflector.Transparency=1-mars*(.035+.68*axis)
    o.bulb.Transparency=1-mars*(.66+.34*axis)
    o.bulb.Color=Color3.fromRGB(255,226+26*axis,172+61*axis)
    for _,p in o.globes do
        p.Transparency=1-cab
        p.CabLamp.Enabled=cab>.01
        p.CabLamp.Brightness=.86*cab
    end
end
local function sweep(phase,amount)
    return A(0,.145*sin(phase)*amount,.069*sin(phase*2)*amount)
end
local function furnace(m)
    if not m:GetAttribute("NKP765Furnace") then return end
    local bed=m.NKP_Firebed
    return {sparks={},bed=bed,light=bed.Coals,jets={m.NKP_Flame1,m.NKP_Flame2,m.NKP_Flame3}}
end
-- Keep the cinders local to the grate so they follow the locomotive through curves.
-- Reuse a small pool, with a separate lifespan, launch point and trajectory for each spark.
local function cinders(f,time,rate,air)
    if rate<=.12 then
        for _,p in f.sparks do p.Transparency=1 end
        return
    end
    for i=1,18 do
        local p=f.sparks[i]
        if not p then
            p=Instance.new("Part")
            p.Name="Cinder"
            p.Size=Vector3.new(.012,.018+.005*(i%4),.012)
            p.Shape=Enum.PartType.Ball
            p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=false,false,false,false
            p.Massless=true
            p.Material=Enum.Material.Neon
            p.CFrame=f.bed.CFrame
            local w=Instance.new("Weld")
            w.Part0,w.Part1=f.bed,p
            w.Parent=p
            p.Parent=f.bed
            f.sparks[i]=p
        end
        local clock=time/(.51+.39*((i*.671)%1))+i*.618
        local age=clock%1
        local seed=i*59+math.floor(clock)%4096
        local lift=(.52+.45*rate)*(.61+.36*((seed*.319)%1))
        local u=age/lift
        if u>=1 or (seed*.7931)%1>rate*.91 then
            p.Transparency=1
        else
            local start=if f.bed.Size.X>5 then -2.61+4.5*((seed*.463)%1) else -.69+.86*((seed*.463)%1)
            local x=start+(.13+.32*air)*u*u
            local y=.15+.098*start+(.51+.66*rate)*(1.44*u-.44*u*u)
            local z=-.89+1.78*((seed*.2721)%1)+.086*u*sin(seed+u*6)
            p.Weld.C0=CFrame.new(x,y,z)*CFrame.Angles(.5*cos(seed+u*6),0,-.64*u)
            p.Transparency=.04+.96*u^3
            p.Color=Color3.new(1,.8-.66*u,.28*(1-u)^2)
        end
    end
end
local function stoke(f,spill,s,time,opening,dist)
    -- StockEngineer integrates combustion even with the firedoor shut.
    -- Only the light escaping into the cab depends on the opening.
    if time<(f.next or 0) then return end
    f.next=time+(if dist<65 then 1/32 elseif dist<180 then .09 else .45)
    if dist>=180 then
        cinders(f,time,0,0)
        spill.Enabled=false
        f.light.Enabled=false
        return
    end
    local fuel=(s:GetAttribute("Firebed") or 62)/100
    local heat=(s:GetAttribute("Heat") or 0)/100
    local fire=s:GetAttribute("FireLit") and math.min(1,fuel*4) or 0
    local draft=(s:GetAttribute("Draft") or 0)/100
    local effort=(s:GetAttribute("Effort") or 0)/20
    local air=math.clamp(.68*draft+.24*effort+(s:GetAttribute("Blower") and .16 or 0),0,1)
    -- The stack draws harder on each exhaust beat. Blend the beats together at speed.
    local clock,epoch=s:GetAttribute("ExhaustClock"),s:GetAttribute("BeatOrigin")
    local draw=0
    if clock and epoch and clock.Z>0 then
        local phase=clock.Y+(time-epoch-clock.X)*clock.Z
        draw=effort*math.max(0,1-clock.Z/10)*math.cos(2*math.pi*phase)
    end
    -- A fresh charge knocks down the flame briefly, then the draft catches.
    local last=s:GetAttribute("LastHandFire")
    local elapsed=if last then workspace:GetServerTimeNow()-last else 9
    local flash=if elapsed>=0 and elapsed<3 then -.25*math.exp(-elapsed*10)+.23*math.sin(elapsed*2.4)*math.exp(-elapsed) else 0
    local rate=math.clamp(fire*(.115+.31*air+.72*heat+.065*draw+flash),0,1)
    local t=time%4096
    local pulse=math.noise(t*4.5,1.7,0)+.36*draw
    local ember=math.clamp((.17*fire+heat^.68)*(1+.095*pulse),0,1)
    if f.cold and ember==0 then return end
    f.cold=ember==0
    cinders(f,time,if dist<65 then rate else 0,air)
    local visible=ember>.001
    f.light.Enabled=visible
    spill.Enabled=visible
    f.light.Brightness=ember*(2.15+rate*1.3+.42*pulse)
    spill.Brightness=ember*(.064+1.84*opening)*(1+.16*pulse)
    f.bed.Color=Color3.new(.074+.926*math.min(1,ember*1.9),.06+.94*ember,.05+.95*ember*ember)
    for i,jet in f.jets do
        if rate<.001 then
            jet.Transparency=1
        else
            local wave=math.noise(t*(3.7+.32*i),i*8.2,13)+.22*sin(t*12+i*3.9)
            local scale=math.clamp(.20+.75*rate+(.16+.21*air)*wave,.18,1.12)
            local weld=jet:FindFirstChild("FireDraft")
            if weld then
                local swirl=math.noise(t*2.9,i*5.19,3)
                weld.C1=CFrame.Angles((.09+.17*air)*swirl,0,.104*air+.08*wave)
            end
            jet.Size=jet:GetAttribute("FullSize")*Vector3.new(1,scale,.975+.036*wave)
            jet.Transparency=math.clamp(1-rate*1.12+.25*wave,.145,.97)
            jet.Color=Color3.new(.64+.36*ember,.24+.76*ember,.14+.86*ember)
        end
    end
end
-- The articulated tender changes both the length and direction of the cab gap.
-- Bend one skinned pair of chains locally. No physical joint spans the drawbar.
local function safetyChains(m)
    local part=m:FindFirstChild("NKP_SafetyChain")
    if not part or not part:GetAttribute("LatchL") then return end
    local spans={part=part}
    for _,key in {"L","R"} do
        local a,b=part:GetAttribute("Cab"..key),part:GetAttribute("Rest"..key)
        local span={start=a,rest=b-a,socket=part:GetAttribute("Latch"..key),pivots={}}
        for i=0,8 do
            local bone=part:FindFirstChild("Span"..key..i)
            if not bone then return end
            local t=i/8
            local drop=4*t*(1-t)
            local slope=4*(2*t-1)
            local rest=a+(b-a)*t-V(0,.519*drop,0)
            span.pivots[i+1]={bone=bone,t=t,drop=drop,slope=slope,origin=C(-rest),
                tangent=(b-a+V(0,.519*slope,0)).Unit}
        end
        table.insert(spans,span)
    end
    return spans
end
local function drape(chains,tender)
    local relative=chains.part.CFrame:ToObjectSpace(tender.CFrame)
    for _,span in ipairs(chains) do
        local axis=relative*span.socket-span.start
        local length=axis.Magnitude
        if length<.01 or length>9 or (span.last and (axis-span.last).Magnitude<.002) then continue end
        span.last=axis
        local sag=math.clamp(.519+(span.rest.Magnitude-length)*.365,.13,.97)
        for _,p in span.pivots do
            local center=span.start+axis*p.t-V(0,sag*p.drop,0)
            local tangent=(axis+V(0,sag*p.slope,0)).Unit
            p.bone.Transform=C(center)*CFrame.fromRotationBetweenVectors(p.tangent,tangent)*p.origin
        end
    end
end
local function register(m)
    if not m:IsDescendantOf(workspace) then return end
    local h=m:FindFirstChild("AHandle")
    local seat=m:FindFirstChild("Drive",true)
    local link=seat and seat:FindFirstChild("DriverAxle")
    if not h or not link then return end
    local joints={}
    for _,p in h:GetChildren() do
        if p:IsA("Motor6D") then joints[p.Name]=p end
    end
    local tender=m:FindFirstChild("Tender")
    local guided=m:FindFirstChild("RailEngine")
    local rolling={}
    if guided then
        for _,joint in m:GetDescendants() do
            if joint:IsA("Motor6D") and joint.Name=="RailAxle" then
                rolling[joint]=joint:GetAttribute("Radius")
            end
        end
    end
    engines[m]={optics=if m:GetAttribute("NKP765Controls") then optics(m,h) else nil,
        furnace=furnace(m),chains=safetyChains(m),
        guided=guided,rolling=rolling,radius=m:GetAttribute("DriverRadius"),root=h,tender=tender and tender.PrimaryPart,seat=seat,link=link,j=joints,glow=h:FindFirstChild("FireboxGlow",true)}
end
local function position(e,time,dist)
    local h,s,j=e.root,e.seat,e.j
    local axle=e.link.Value
    if not axle or not j.Driver0 then return end
    local dt=math.clamp(time-(e.last or time-1/60),0,.12)
    e.last=time
    local theta
    if e.guided then
        local odometer=e.guided:GetAttribute("Odometer")
        if not odometer then return end
        local speed=s:GetAttribute("RailSpeed") or 0
        local previous=e.phase
        if not previous or dist>650 or math.abs(previous.X-odometer.X)>15 then
            e.phase=odometer
        else
            local predicted=previous+V(speed,odometer.Z,0)*dt
            local alpha=1-math.exp(-dt*(if speed==0 then 24 else 3.8))
            e.phase=predicted:Lerp(odometer,alpha)
            if speed==0 and (e.phase-odometer).Magnitude<.002 then e.phase=odometer end
        end
        theta=e.phase.Y/e.radius
        for joint,radius in e.rolling do joint.Transform=A(0,0,-e.phase.X/radius) end
    else
        local up=h.CFrame:VectorToObjectSpace(axle.CFrame.UpVector)
        theta=math.atan2(up.X,up.Y)
    end
    -- Retarget in place so a second notch or a mid-stroke reversal keeps
    -- the velocity of the handle. The reach rod and valve yokes use that
    -- same interpolated gear position, including when the train is still.
    local function follow(key,target,period)
        local current=e[key]
        if current==nil then current=target end
        local vkey=key.."Velocity"
        if current~=target then
            local value,velocity=tween:SmoothDamp(current,target,e[vkey] or 0,period,nil,dt)
            if math.abs(value-target)<.0001 and math.abs(velocity)<.002 then value,velocity=target,0 end
            e[key],e[vkey]=value,velocity
        else
            e[key],e[vkey]=target,0
        end
        return e[key]
    end
    local function pose(k,t)
        local m=j[k]
        if m then m.Transform=t end
    end
    local rotation=A(0,0,-theta)
    if e.tender and j.WaterInR and j.WaterOutR and j.WaterInL and j.WaterOutL then
        local relative=h.CFrame:ToObjectSpace(e.tender.CFrame)
        water(j.WaterInR,j.WaterOutR,relative)
        water(j.WaterInL,j.WaterOutL,relative)
        if e.chains and dist<180 then drape(e.chains,e.tender) end
    end
    for i=0,3 do pose("Driver"..i,rotation) end
    local function rod(k,x,z,a,b)
        local motor=j[k]
        if not motor then return end
        local start=motor:GetAttribute("Start")
        motor.Transform=C(at(x-start.X,z-start.Y))*A(0,0,start.Z-math.atan2(b-z,a-x))
    end
    local g=.21*follow("gear",math.clamp((s:GetAttribute("Direction") or 0)*(s:GetAttribute("CutoffPct") or 0)/75,-1,1),.17)
    local rx,rz=20.42-2.412*sin(g),5.46+2.412*cos(g)
    local endX=rx+sqrt(4.12^2+.019^2-(rz-7.853)^2)
    rod("Reach",rx,rz,endX,7.853)
    pose("ReverserRam",C(at(endX-24.54,0)))
    for _,k in {"R","L"} do
        local t=theta+(if k=="L" then -math.pi else -math.pi/2)
        local u,v=math.cos(t),math.sin(t)
        local x,z=base+T*u,R+T*v
        local head=x-sqrt(11.12^2-(T*v)^2)
        pose("Side"..k,C(at(T*(u+(if k=="L" then 1 else 0)),T*(v+(if k=="R" then 1 else 0)))))
        pose("Cross"..k,C(at(head-j["Cross"..k]:GetAttribute("Home"),0)))
        rod("Main"..k,head,R,x,z)
        baker(rod,k,u,v,head,g)
    end
    local calling=s:GetAttribute("WhistleActive")
    local pull=if calling then s:GetAttribute("WhistlePull") or 1 else 0
    local travel=s:GetAttribute("WhistleThrow") or .34
    pose("WhistleLever",A(0,0,-travel*math.clamp(follow("pull",pull,if calling then .085 else .125),0,1)))
    local opening=follow("door",if s:GetAttribute("FiredoorOpen") then 1 else 0,.135)
    local o=e.optics
    if o then
        doors(pose,opening)
        -- Use the same server clock for the gimbal and its narrow moving spotlight.
        local head=follow("head",if s:GetAttribute("Headlight") then 1 else 0,.077)
        local mars=follow("mars",if s:GetAttribute("MarsLight") then 1 else 0,.081)
        local cab=follow("cab",if s:GetAttribute("CabLight") then 1 else 0,.068)
        local swing=sweep((time-(s:GetAttribute("MarsStart") or 0))*5.3,mars)
        pose("Mars",swing)
        local axis=0
        if mars>0 and j.Mars then
            local aim=h.CFrame*j.Mars.C0*swing
            local eye=workspace.CurrentCamera.CFrame.Position-aim.Position
            local alignment=aim.RightVector:Dot(eye)/math.max(eye.Magnitude,.001)
            axis=math.clamp(alignment,0,1)^285
        end
        illuminate(o,head,mars,cab,axis)
    else
        pose("Mars",sweep(time*5.3,if s:GetAttribute("Ready") then 1 else 0))
    end
    local phase=(time-(s:GetAttribute("BellStart") or 0)-.06)*math.pi*7/2.53
    local ringing=s:GetAttribute("BellActive")
    local swing=C()
    local hinge=C(0,.158*S,0)
    pose("Bell",swing)
    pose("Clapper",hinge*A(0,0,if ringing then -.442*math.cos(phase)^2 else 0)*hinge:Inverse())
    if e.furnace then stoke(e.furnace,e.glow,s,time,opening,dist) end
    if dist>180 then return end
    local function get(a) return s:GetAttribute(a) or 0 end
    local mph=math.abs(s:GetAttribute("RailSpeed") or h.AssemblyLinearVelocity:Dot(s.CFrame.LookVector))*56/12/6.4*3600/5280
    local psi,air,pipe=get("BoilerPSI")/300,get("AirPSI")/160,get("BrakePipePSI")/160
    for i,value in {psi,air,pipe,mph/100,air,pipe,psi} do
        -- Looking forward from the crew side: +Z is the right of the dial.
        pose("Needle"..(i-1),A((follow("dial"..i,math.clamp(value,0,1),.11)-.5)*math.pi*1.5,0,0))
    end
    pose("Throttle",A(0,0,-follow("throttle",get("Regulator"),.105)*.086))
    pose("Reverse",A(0,0,-.31*g/.21))
    pose("AutoBrake",A(0,-.22*follow("service",get("Brake"),.12),0))
    pose("IndBrake",A(0,-.105*follow("engineBrake",get("Independent"),.10),0))
end
tags:GetInstanceAddedSignal("Berkshire765"):Connect(register)
tags:GetInstanceRemovedSignal("Berkshire765"):Connect(function(m) engines[m]=nil end)
for _,m in tags:GetTagged("Berkshire765") do register(m) end
game:GetService("RunService").PreSimulation:Connect(function()
    local camera=workspace.CurrentCamera
    if not camera then return end
    local now=workspace:GetServerTimeNow()
    for m,e in engines do
        local dist=(camera.CFrame.Position-e.root.Position).Magnitude
        if dist<850 and (dist<240 or now>=(e.next or 0)) then
            position(e,now,dist)
            e.next=now+.05
        end
    end
end)
