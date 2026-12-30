-- Replicated stroke timing, train-relative choreography and close-up effects.
local tags=game:GetService("CollectionService")
local run=game:GetService("RunService")
local player=game.Players.LocalPlayer
local path=require(game.ReplicatedStorage:WaitForChild("FiremanPath765"))
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local ease=path.ease
local engines={}
local function rig(root)
    local joints,rest={},{}
    for _,joint in root.Parent:GetDescendants() do
        if (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) and joint.Part1 then
            joints[joint.Part1.Name]=joint
            rest[joint]=joint.Transform
        end
    end
    -- Keep each actual rig's bind offsets, including scaled R15 bundles.
    local function pose(torso,tool,weight,grasp,walk,phase,lean,drop)
        local function place(parent,j,rotation)
            if not j then return parent end
            local cf=C(parent*j.C0.Position)*rotation*C(-j.C1.Position)
            local transform=j.C0:Inverse()*parent:ToObjectSpace(cf)*j.C1
            j.Transform=rest[j]:Lerp(transform,weight)
            return cf
        end
        local base=place(CFrame.identity,joints.LowerTorso or joints.Torso,A(-lean*.29,0,0))
        local chest=place(base,joints.UpperTorso,A(-lean,.043*walk*math.sin(phase),0))
        place(chest,joints.Head,A(-lean*.57-.09*grasp,0,0))
        for _,s in {-1,1} do
            local side=if s<0 then "Left" else "Right"
            local stride=s*math.sin(phase)*walk
            local lift=math.max(0,s*math.cos(phase))*walk
            local h,k,f=joints[side.."UpperLeg"],joints[side.."LowerLeg"],joints[side.."Foot"]
            local knee=math.acos(math.clamp(1-drop*.43,0,1))+.31*lift
            local leg=place(base,h or joints[side.." Leg"],A(knee+stride*.47,0,s*.075))
            leg=place(leg,k,A(-knee+stride*.38,0,s*.065))
            place(leg,f,A(-lift*.39,0,0))

            local a,b,w=joints[side.."UpperArm"] or joints[side.." Arm"],joints[side.."LowerArm"],joints[side.."Hand"]
            if not a then continue end
            local shoulder=chest*a.C0.Position
            local idle=A(-.39*stride+.09,0,s*.12)
            local target=torso:PointToObjectSpace(tool*V(if s>0 then -.91 else .78,.02,0))
            local reach=target-shoulder
            if reach.Magnitude<.001 then continue end
            local function aim(offset,dir)
                if dir.Magnitude<.001 or offset.Magnitude<.001 then return idle end
                return idle:Lerp(CFrame.fromRotationBetweenVectors(offset.Unit,dir.Unit),grasp)
            end
            if not b or not w then
                place(chest,a,aim(-Vector3.yAxis,reach))
                continue
            end
            local upper=b.C0.Position-a.C1.Position
            local lower=w.C0.Position-b.C1.Position
            local u,v=upper.Magnitude,lower.Magnitude+w.C1.Position.Magnitude
            local line=reach.Unit
            local pole=V(s*.87,-1,.72)
            pole-=line*pole:Dot(line)
            if pole.Magnitude<.001 then pole=Vector3.xAxis end
            local d=math.clamp(reach.Magnitude,math.abs(u-v)+.001,u+v)
            local proj=(u*u-v*v+d*d)/(2*d)
            local elbow=line*proj+pole.Unit*math.sqrt(math.max(0,u*u-proj*proj))
            local arm=place(chest,a,aim(upper,elbow))
            local rot=aim(lower,reach-elbow)
            local fore=place(arm,b,rot)
            place(fore,w,rot)
        end
    end
    return pose,function()
        for j,cf in rest do if j.Parent then j.Transform=cf end end
    end
end

local function prop(from,folder)
    local p=from:Clone()
    p:ClearAllChildren()
    p.Transparency=0
    p.LocalTransparencyModifier=0
    p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
    p.Anchored=true
    p.Parent=folder
    return p
end
local function spot(folder)
    local p=Instance.new("Part")
    p.Anchored=true
    p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
    p.Size=V(.08,.08,.08)
    p.Transparency=1
    p.Parent=folder
    return p
end
local function sound(p,id,volume,pitch)
    local s=Instance.new("Sound")
    s.SoundId="rbxassetid://"..id
    s.RollOffMinDistance,s.RollOffMaxDistance=5,46
    s.Volume,s.PlaybackSpeed=volume,pitch
    s.Parent=p
    return s
end
local function puff(parent,fire)
    local p=Instance.new("ParticleEmitter")
    p.Enabled=false
    p.LockedToPart=true
    p.Rate=0
    p.Lifetime=NumberRange.new(.24,.68)
    p.Speed=if fire then NumberRange.new(2,4.3) else NumberRange.new(.6,1.7)
    p.Acceleration=if fire then V(1,-5,0) else V(0,.2,0)
    p.SpreadAngle=Vector2.new(52,49)
    p.Rotation=NumberRange.new(-180,180)
    p.RotSpeed=NumberRange.new(-90,90)
    p.LightEmission=if fire then 1 else 0
    p.LightInfluence=if fire then 0 else .9
    p.Texture=if fire then "rbxasset://textures/particles/sparkles_main.dds" else "rbxasset://textures/particles/smoke_main.dds"
    p.Color=if fire then ColorSequence.new(Color3.fromRGB(255,205,78),Color3.fromRGB(247,53,9)) else ColorSequence.new(Color3.fromRGB(53,48,46))
    p.Size=if fire then NumberSequence.new(.11,.026) else NumberSequence.new(.18,.89)
    p.Transparency=NumberSequence.new(if fire then .08 else .76,1)
    p.Parent=parent
    return p
end

local function cycle(m,drive,job,root,rack,floor)
    local home,height,standing=job:GetAttribute("Home"),job:GetAttribute("Height"),job:GetAttribute("OnFoot")
    local start=job:GetAttribute("Start")
    local mine=job:GetAttribute("User")==player.UserId
    local folder=Instance.new("Folder")
    folder.Name="Coal flight"
    folder.Parent=workspace
    local tool=prop(rack,folder)
    local load=prop(m.Tender.NKP_ShovelLoad,folder)
    load.Transparency=1
    local stage,throat=spot(folder),spot(folder)
    local dust,sparks=puff(stage,false),puff(throat,true)
    local scrape=sound(stage,108038688892923,.3,.75)
    local clink=sound(stage,130691232996943,.23,1.33)
    local clatter=sound(throat,86933073785588,.21,.84)
    local light=Instance.new("PointLight")
    light.Color=Color3.fromRGB(255,129,45)
    light.Range=4
    light.Brightness=0
    light.Parent=throat
    local pose,reset=rig(root)
    local old=rack.LocalTransparencyModifier
    rack.LocalTransparencyModifier=1
    local hit,scooped,stowed,last,flight=false,false,false,nil,{}
    local saved
    local function camera(t,origin,body)
        if not mine then return end
        local cam=workspace.CurrentCamera
        if not cam then return end
        if not saved then
            if cam.CameraType==Enum.CameraType.Scriptable then return end
            saved={cf=origin:ToObjectSpace(cam.CFrame),focus=origin:ToObjectSpace(cam.Focus),fov=cam.FieldOfView,kind=cam.CameraType}
            cam.CameraType=Enum.CameraType.Scriptable
        end
        local turn=ease(3.67,5.99,t)*(1-ease(6.78,9.25,t))
        local near=ease(1.24,2.93,t)*(1-ease(3.52,4.75,t))+ease(8,9.19,t)*(1-ease(9.72,10.93,t))
        -- Curve through the open center of the rear wall before swinging
        -- out over the apron. A straight pan clips the engineer's doorpost.
        local eye=V(-87.55,16.51,3.55):Lerp(V(-92.65,16.51,5.25),near)
        eye=(eye-V(0,0,2.2*math.sin(near*math.pi))):Lerp(V(-85.99,15.86,3.31),turn)
        local aim=body.Position:Lerp(V(-94.05,13.02,-.28),.56*near)
        aim=aim:Lerp(V(-81.49,13.91,0),turn*.52)
        local zoom=if standing then ease(1.48,2.27,t)*(1-ease(9.67,10.48,t)) else ease(-.1,.89,t)*(1-ease(11.02,12,t))
        cam.CFrame=origin*saved.cf:Lerp(CFrame.lookAt(eye,aim),zoom)
        cam.Focus=origin*saved.focus:Lerp(C(aim),zoom)
        cam.FieldOfView=saved.fov+(70-saved.fov)*zoom
    end
    local function scatter()
        local rng=Random.new(765)
        local _,release=path.pose(path.cast,home,height,standing)
        for i=1,23 do
            local p=spot(folder)
            p.Transparency=0
            p.Material=Enum.Material.Slate
            p.Color=Color3.fromRGB(30,28,27)
            local radius=rng:NextNumber(.061,.174)
            p.Size=V(1,.78,1.33)*radius
            p.Shape=if i%3==0 then Enum.PartType.Ball else Enum.PartType.Block
            table.insert(flight,{part=p,from=release*V(rng:NextNumber(1.47,2.36),.147,rng:NextNumber(-.27,.27)),
                to=V(rng:NextNumber(-79.6,-77.49),12.78,rng:NextNumber(-.73,.73)),
                duration=rng:NextNumber(.247,.352),spin=rng:NextNumber(-18,18)})
        end
    end
    local function frame()
        local t=workspace:GetServerTimeNow()-start
        local origin=floor.CFrame*floor:GetAttribute("Survey")
        local gate=origin:ToObjectSpace(rack.CFrame)*rack:GetAttribute("Grip"):Inverse()
        local block=job:GetAttribute("Blocked") or job:GetAttribute("Delivered")==0
        local body,shaft,weight,grasp,walk,phase,lean,drop=path.pose(t,home,height,standing,gate,block)
        last=origin
        camera(t,origin,body)
        tool.CFrame=origin*shaft*tool:GetAttribute("Piece")
        load.CFrame=origin*shaft*load:GetAttribute("Piece")
        pose(body,shaft,weight,grasp,walk,phase,lean,drop)
        stage.CFrame=origin*gate*C(-93.25,12.23,0)
        throat.CFrame=origin*C(-80.09,13.22,0)
        if not scooped and t>=path.scoop then
            scooped=true
            if t<path.scoop+.32 then dust:Emit(17) scrape:Play() end
        end
        load.Transparency=if t>=path.scoop and t<(if block then 9.39 else path.cast) then 0 else 1
        local dt=t-path.cast
        if dt>=0 and dt<.36 and not block then
            if #flight==0 then scatter() end
            for _,chip in flight do
                local f=math.min(dt/chip.duration,1)
                local p=chip.from:Lerp(chip.to,f)+V(0,1.65*f*(1-f),0)
                chip.part.CFrame=origin*C(p)*A(dt*chip.spin,f*3,5*f)
                chip.part.Transparency=ease(.84,1,f)
            end
        elseif #flight>0 then
            for _,chip in flight do chip.part:Destroy() end
            table.clear(flight)
        end
        local age=t-path.impact
        if age>=0 and not hit and not block then
            hit=true
            if age<.38 then
                clatter:Play()
                if drive:GetAttribute("FireLit") then sparks:Emit(39) end
            end
        end
        if hit and drive:GetAttribute("FireLit") then
            light.Brightness=2.3*ease(0,.066,age)*(1-ease(.066,.61,age))
        end
        if t>=path.rack and not stowed then
            stowed=true
            if t<path.rack+.26 then clink:Play() end
        end
    end
    local function finish()
        reset()
        folder:Destroy()
        if rack.Parent then rack.LocalTransparencyModifier=old end
        local cam=workspace.CurrentCamera
        if last and saved and cam then
            cam.FieldOfView=saved.fov
            if cam.CameraType==Enum.CameraType.Scriptable then
                cam.CFrame,cam.Focus=last*saved.cf,last*saved.focus
                cam.CameraType=saved.kind
            end
        end
    end
    return {job=job,frame=frame,finish=finish,root=root,rack=rack}
end
local function watch(m)
    if not m:IsDescendantOf(workspace) then return end
    engines[m]={}
end
local function stop(entry)
    if entry.active then entry.active.finish() entry.active=nil end
end
tags:GetInstanceAddedSignal("Berkshire765"):Connect(watch)
tags:GetInstanceRemovedSignal("Berkshire765"):Connect(function(m)
    if engines[m] then stop(engines[m]) engines[m]=nil end
end)
for _,m in tags:GetTagged("Berkshire765") do watch(m) end
local function update(m,en)
    local drive=en.drive
    if not drive or not drive.Parent then
        local group=m:FindFirstChild("GUI Drive")
        drive=group and group:FindFirstChild("Drive")
        en.drive=drive
    end
    local job=drive and drive:FindFirstChild("FiringStroke")
    local tender=m:FindFirstChild("Tender")
    local rack=tender and tender:FindFirstChild("NKP_Shovel")
    if drive and rack then
        local empty=drive:GetAttribute("CoalPounds")==0
        if en.empty~=empty or en.rack~=rack then
            en.empty,en.rack=empty,rack
            for _,name in {"NKP_Coal","NKP_BunkerCrown","NKP_GateCoal"} do
                local p=tender:FindFirstChild(name)
                if p then p.LocalTransparencyModifier=if empty then 1 else 0 end
            end
        end
    end
    local root=job and job.Value and job.Value.Part1
    if en.active and (job~=en.active.job or rack~=en.active.rack or root~=en.active.root or not root.Parent) then stop(en) end
    if not job or not root or not rack or job==en.failed then return end
    if not en.active then
        local floor=m:FindFirstChild("Cab floor")
        if not floor or not tender:FindFirstChild("NKP_ShovelLoad") or not job:GetAttribute("Home") then return end
        if (workspace.CurrentCamera.CFrame.Position-root.Position).Magnitude>200 and root.Parent~=player.Character then return end
        en.active=cycle(m,drive,job,root,rack,floor)
    end
    en.active.frame()
end
run.PreSimulation:Connect(function()
    for m,en in engines do
        local ok,err=pcall(update,m,en)
        if not ok then
            en.failed=en.drive and en.drive:FindFirstChild("FiringStroke")
            stop(en)
            warn("765 firing animation",err)
        end
    end
end)
