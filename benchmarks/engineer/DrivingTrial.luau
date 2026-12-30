local m=workspace:FindFirstChild("90 (Engineer V2)") if not m then return "missing" end local p=m:FindFirstChild("GOING",true) local seat=p.Parent.Drive local pl=game.Players:GetPlayers()[1] local samples={} local vi,peak={},{} local names={}
for _,snd in p:GetDescendants() do if snd:IsA("Sound") and (snd.SoundId:find("125639236332936") or snd.Name=="BrakePipeExhaust" or snd.Name=="SafetyValveHiss") then table.insert(names,snd) end end
local function command(th,br,z) seat.Controller:FireServer(if th>0 then {Action="Power",Value=1} elseif br==1 then {Action="Brake",Value=1} else {Action="RevUp"}) end
local function bell() seat.Controller:FireServer({Signal="B"}) end
bell() task.wait(.18) command(0,0) task.wait(.32)
local t=os.clock() local stop local last=-1 local rang=false
local axle=seat.DriverAxle.Value
command(1,0)
repeat
local now=os.clock()-t
local speed=math.abs(p.AssemblyLinearVelocity:Dot(p.CFrame.LookVector))*.49716
if not rang and now>2 then bell() rang=true end
if not stop and (speed>=49.8 or now>36) then stop=now command(0,1) end
for _,snd in names do if snd.IsPlaying then
local a=vi[snd.Name] or {100,0,0,0} vi[snd.Name]=a
a[1]=math.min(a[1],snd.TimePosition) a[2]=math.max(a[2],snd.TimePosition)
a[3]=math.max(a[3],snd.PlaybackLoudness) a[4]+=1 end end
if now-last>.25 then
table.insert(samples,{math.round(now*100)/100,math.round(p.Position.X*10)/10,math.round(speed*10)/10,math.round(math.abs(axle.AssemblyAngularVelocity:Dot(axle.CFrame.RightVector))*3.2*4.9716)/10,seat:GetAttribute("Slipping"),seat:GetAttribute("Sliding"),seat:GetAttribute("Brake"),seat:GetAttribute("BoilerPSI"),seat:GetAttribute("WaterGlass"),seat:GetAttribute("Heat"),seat:GetAttribute("SafetyValves"),math.round(p.Position.Y*10)/10}) last=now end
task.wait(.035)
until (stop and now-stop>1 and speed<.2) or now>82 or math.abs(p.Position.Z)>8
return game.HttpService:JSONEncode({rows=samples,brakeTime=stop,voices=vi})
