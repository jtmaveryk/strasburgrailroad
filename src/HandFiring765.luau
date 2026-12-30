-- Server-side control of the 765 hand shovel. Each locomotive has one tool.
local Path=require(game.ReplicatedStorage:WaitForChild("FiremanPath765"))
local Run=game:GetService("RunService")
local Hand={}
function Hand.bind(model,drive,transfer)
    local chair=drive.Parent.FiremanSeat
    local floor=model["Cab floor"]
    local rack=model.Tender.NKP_Shovel
    local ask=Instance.new("RemoteEvent")
    ask.Name="HandFire"
    ask.Parent=chair
    local busy=false
    local function allowed(who)
        local rank=who:GetAttribute("RailroadRank")
        local minimum=drive:GetAttribute("MinimumEngineerRank")
        return not minimum or (typeof(rank)=="number" and rank>=minimum)
    end
    local function begin(who,fromGate)
        if busy or model.Parent~=workspace or not allowed(who) then return end
        local char=who.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local h=char and char:FindFirstChildOfClass("Humanoid")
        if not h or not root or h.Health<=0 or root.Anchored then return end
        local seated=chair.Occupant==h and h.SeatPart==chair
        local origin=floor.CFrame*floor:GetAttribute("Survey")
        local here=origin:ToObjectSpace(root.CFrame)
        local link=chair:FindFirstChild("SeatWeld")
        if seated then
            if not link or link.Part0~=chair or link.Part1~=root then return end
        else
            if not fromGate or chair.Occupant or h.SeatPart or h.Sit or h.PlatformStand or
                here.X< -93.85 or here.X> -89.1 or math.abs(here.Z)>2.8 or math.abs(here.Y-14)>1.75 or
                (root.Position-rack.Position).Magnitude>5.4 then return end
        end
        local amount,why=transfer(false)
        if amount==0 then ask:FireClient(who,why) return end
        busy=true
        local auto=h.AutoRotate
        local stand=h.PlatformStand
        if not seated then
            h.AutoRotate=false
            h.PlatformStand=true
            link=Instance.new("Weld")
            link.Name="FootplateBrace"
            link.Part0,link.Part1=floor,root
            link.C0=floor.CFrame:ToObjectSpace(root.CFrame)
            link.Parent=floor
        end
        local rest=link.C0
        local home=origin:ToObjectSpace(link.Part0.CFrame*rest*link.C1:Inverse())
        local height=math.clamp(root.Size.Y/2+h.HipHeight+(if h.RigType==Enum.HumanoidRigType.R6 then 2 else 0),2.45,3.65)
        local t0=workspace:GetServerTimeNow()+.18
        local job=Instance.new("ObjectValue")
        job.Name="FiringStroke"
        job.Value=link
        job:SetAttribute("Start",t0)
        job:SetAttribute("Home",home)
        job:SetAttribute("Height",height)
        job:SetAttribute("OnFoot",not seated)
        job:SetAttribute("User",who.UserId)
        job.Parent=drive
        local opened,cast,closed,own=false,false,false,false
        local heartbeat,leaving
        local function close()
            if own and drive.Parent then drive:SetAttribute("FiredoorOpen",false) end
            own=false
        end
        local function finish()
            if not busy then return end
            busy=false
            heartbeat:Disconnect()
            leaving:Disconnect()
            close()
            job:Destroy()
            if seated then
                if link.Parent then link.C0=rest end
            else
                link:Destroy()
                if h.Parent then h.PlatformStand=stand h.AutoRotate=auto end
            end
        end
        local function step()
            if not link.Parent or not root.Parent or not drive.Parent or model.Parent~=workspace or
                not rack.Parent or h.Health<=0 or who.Character~=char or not allowed(who) or
                (seated and (chair.Occupant~=h or h.SeatPart~=chair)) or
                (not seated and (h.SeatPart or not h.PlatformStand or chair.Occupant)) then finish() return end
            local t=workspace:GetServerTimeNow()-t0
            local offset=floor.CFrame*floor:GetAttribute("Survey")
            local gate=offset:ToObjectSpace(rack.CFrame)*rack:GetAttribute("Grip"):Inverse()
            local body=Path.pose(t,home,height,not seated,gate,job:GetAttribute("Blocked"))
            link.C0=link.Part0.CFrame:ToObjectSpace(offset*body)*link.C1
            if not opened and t>=Path.open then
                opened=true
                own=not drive:GetAttribute("FiredoorOpen")
                if own then drive:SetAttribute("FiredoorOpen",true) end
            end
            if opened and not closed and not drive:GetAttribute("FiredoorOpen") then
                own=false
                if not cast then job:SetAttribute("Blocked",true) end
            end
            if not cast and t>=Path.cast then
                cast=true
                local delivered=0
                if not job:GetAttribute("Blocked") and drive:GetAttribute("FiredoorOpen") then
                    delivered=transfer(true)
                end
                job:SetAttribute("Delivered",delivered)
                if delivered>0 then
                    drive:SetAttribute("HandLoadLb",delivered)
                    drive:SetAttribute("ShovelCount",(drive:GetAttribute("ShovelCount") or 0)+1)
                    drive:SetAttribute("LastHandFire",t0+Path.impact)
                end
            end
            if not closed and t>=Path.close then closed=true close() end
            if t>=Path.finish then finish() end
        end
        heartbeat=Run.Heartbeat:Connect(function()
            local ok,err=pcall(step)
            if not ok then finish() warn("765 shovel",err) end
        end)
        leaving=model.Destroying:Connect(finish)
    end
    ask.OnServerEvent:Connect(function(player) begin(player,false) end)
    rack.ClickDetector.MouseClick:Connect(function(player) begin(player,true) end)
end
return Hand
