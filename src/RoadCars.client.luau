local tags=game:GetService("CollectionService")
local lighting=game:GetService("Lighting")
local cars={}
-- Each lens is positioned on the textured lamp in local mesh space.
-- Measurements are x, y, depth from centre, width, height and outward yaw.
local profiles={
    [450980811]={forward=-1,length=21.37,head={2.94,-.24,9.98,.63,.65,3},tail={2.65,-.03,10.18,1.06,.31,3}},
    [451304415]={forward=-1,length=19.61,head={2.74,-.03,9.02,.53,.52,6},tail={2.59,-.12,9.33,.85,.19,4}},
    [451311635]={forward=1,length=18.76,head={2.76,.09,8.76,.56,.56,2},tail={2.42,-.14,8.99,1.12,.29,4}},
    [451327777]={forward=1,length=21.20,head={2.67,.17,9.91,.54,.33,1},tail={2.63,-.43,10.19,.77,.31,2}},
    [451521202]={forward=1,length=16.79,head={1.9,-.22,8.06,.61,.62,1},tail={2.98,-.58,8.05,.40,.39,3}},
    [453074009]={forward=-1,length=17.76,head={2.14,-.12,8.13,.96,.31,18},tail={2.65,.13,8.07,1.02,.33,18}},
}
local function lamp(car,profile,side,rear)
    local v=if rear then profile.tail else profile.head
    local f=if rear then -profile.forward else profile.forward
    local scale=car.Size.Z/profile.length
    local point=Vector3.new(side*v[1],v[2],f*v[3])*scale
    local color=if rear then Color3.fromRGB(255,46,24) else Color3.fromRGB(255,232,189)
    local lens=Instance.new("Part")
    lens.Name=if rear then "Tail lens" else "Headlamp lens"
    lens.CanCollide,lens.CanTouch,lens.CanQuery,lens.CastShadow=false,false,false,false
    lens.Massless=true
    lens.Size=Vector3.new(v[4],v[5],.19)*scale
    lens.Material=Enum.Material.Neon
    lens.Color=if rear then Color3.fromRGB(175,31,19) else Color3.fromRGB(247,221,171)
    lens.CFrame=car.CFrame*CFrame.lookAlong(point,Vector3.new(side*math.tan(math.rad(v[6])),0,f))
    local glass=Instance.new("SpecialMesh")
    glass.MeshType=Enum.MeshType.Sphere
    glass.Parent=lens
    local weld=Instance.new("WeldConstraint")
    weld.Part0,weld.Part1,weld.Parent=car,lens,lens
    lens.Parent=car

    -- Project from just ahead of the bumper, independent of the lens rake.
    local a=Instance.new("Attachment")
    a.Name=if rear then "Tail" else "Low beam"
    local axis=if rear then Vector3.new(0,-.18,f) else Vector3.new(side*.04,-.115,f)
    a.CFrame=CFrame.lookAlong(Vector3.new(point.X,point.Y,f*(car.Size.Z*.5+.04)),axis)
    a.Parent=car
    local beam=Instance.new("SpotLight")
    beam.Color=color
    beam.Range=if rear then 7 else 58
    beam.Angle=if rear then 105 else 36
    beam.Face=Enum.NormalId.Front
    beam.Shadows=not rear
    beam.Enabled=false
    beam.Parent=a
    return {a=a,lens=lens,beam=beam,rear=rear}
end

-- Crossfade the steady section of each recording to keep the loop boundary
-- out of earshot. No sound instances are needed outside listening range.
local function engine(car,s)
    local motor=Instance.new("Attachment")
    motor.Name,motor.Position="Engine bay",Vector3.new(0,0,s.profile.forward*car.Size.Z*.32)
    motor.Parent=car
    local sound=Instance.new("Sound")
    sound.Name="Engine idle"
    sound.SoundId=if s.compact then "rbxassetid://96359002227227" else "rbxassetid://95945029272557"
    sound.Volume=0
    sound.RollOffMode=Enum.RollOffMode.InverseTapered
    sound.RollOffMinDistance,sound.RollOffMaxDistance=6,55
    local eq=Instance.new("EqualizerSoundEffect")
    eq.LowGain,eq.MidGain,eq.HighGain=1,-2,-8
    eq.Parent=sound
    sound.Parent=motor
    local second=sound:Clone()
    second.Parent=motor
    s.motor,s.sound,s.nextSound=motor,sound,second
    s.level,s.rpm=0,s.pitch
end
local function mix(car,s,running,eye)
    local audible=running and (eye-car.Position).Magnitude<64
    if not s.motor then
        if not audible then return end
        engine(car,s)
    end
    local speed=if car:GetAttribute("Traffic") then math.clamp(car.AssemblyLinearVelocity.Magnitude/45,0,1) else 0
    local volume=if s.compact then .108 else .082
    s.level=math.lerp(s.level,if audible then volume*(1+speed*.47) else 0,.22)
    if not audible and s.level<.002 then
        s.motor:Destroy()
        s.motor,s.sound,s.nextSound=nil,nil,nil
        return
    end
    local a,b=s.sound,s.nextSound
    local drift=.009*math.noise(os.clock()*.7,s.pitch*100)
    s.rpm=math.lerp(s.rpm,s.pitch+speed*.36+drift,.16)
    a.PlaybackSpeed,b.PlaybackSpeed=s.rpm,s.rpm
    if not a.IsLoaded then return end
    if not a.IsPlaying then
        a.TimePosition=.25+s.phase
        a:Play()
    end
    local blend=math.clamp((a.TimePosition-a.TimeLength+1.05)/.72,0,1)
    if blend>0 and not b.IsPlaying then
        b.TimePosition=.23
        b:Play()
    end
    a.Volume=s.level*math.sqrt(1-blend)
    b.Volume=s.level*math.sqrt(blend)
    if blend>=1 then
        a:Stop()
        s.sound,s.nextSound=b,a
    end
end
local function start(car,s)
    s.lights={}
    for _,side in {-1,1} do
        table.insert(s.lights,lamp(car,s.profile,side,false))
        table.insert(s.lights,lamp(car,s.profile,side,true))
    end
end
local function stop(s)
    if s.lights then
        for _,l in s.lights do l.a:Destroy() l.lens:Destroy() end
        s.lights=nil
    end
    if s.motor then
        s.motor:Destroy()
        s.motor,s.sound,s.nextSound=nil,nil,nil
    end
end
local function add(car)
    if cars[car] or not car:IsDescendantOf(workspace) then return end
    local id=tonumber(car.MeshId:match("%d+$"))
    if not profiles[id] then return end
    local compact=id==453074009 or id==451304415
    local seed=math.abs(math.sin(car.Position.X*2.23+car.Position.Z))
    cars[car]={profile=profiles[id],compact=compact,pitch=(if compact then .95 else .87)+seed*.078,phase=seed*3}
end
tags:GetInstanceAddedSignal("RoadCar"):Connect(add)
tags:GetInstanceRemovedSignal("RoadCar"):Connect(function(car)
    if cars[car] then stop(cars[car]) cars[car]=nil end
end)
for _,car in tags:GetTagged("RoadCar") do add(car) end
local function update(car,s,eye,night)
    local dist=(eye-car.Position).Magnitude
    local running=car:GetAttribute("Traffic") or car:GetAttribute("Idling")
    if dist>600 then stop(s) return end
    mix(car,s,running,eye)
    if not running then
        if not s.motor then stop(s) end
        if s.lights then
            for _,l in s.lights do l.beam.Enabled=false l.lens.Transparency=1 end
        end
        return
    end
    if not s.lights then start(car,s) end
    for _,l in s.lights do
        l.lens.Transparency=if night then .16 else .52
        l.beam.Enabled=dist<(if l.rear then 95 else 225)
        l.beam.Brightness=(if l.rear then .27 else 2.35)*(if night then 1 else .25)
    end
end
while true do
    local camera=workspace.CurrentCamera
    if camera then
        local night=lighting:GetSunDirection().Y<0
        for car,s in cars do update(car,s,camera.CFrame.Position,night) end
    end
    task.wait(.085)
end
