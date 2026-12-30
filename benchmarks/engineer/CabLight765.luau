-- Isolate the 765 cab controls in Studio Edit with a private camera and fake input.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local model=game.ServerStorage.RailroadStock["765"]
local src=game.ServerStorage.EngineerV2Cab.Source
local keys=game.StarterPlayer.StarterPlayerScripts.StockKeys.Source
assert(keys:find("if key == Enum.KeyCode.H then",1,true) and not keys:find("Enum.KeyCode.N",1,true))
assert(src:find('map[Enum.KeyCode.C]="View"',1,true) and src:find('map[Enum.KeyCode.K]',1,true))
local function segment(a,b) return src:sub(assert(src:find(a,1,true)),assert(src:find(b,1,true))-1) end
local ui=segment("local function rgb(","local function aux(")
local switches=segment("local switches={}","local nextVisual,shownSpeed")
ui=ui:gsub("if callback then o.Activated:Connect%(callback%) end",[[if name=="CabLight" then click=callback end]])
switches=switches:gsub('Seat.Controller:FireServer%({Switch="CabLight"}%)','taps+=1')
local test=assert(loadstring([[
return function(model,fireman,remote)
 local Seat=model["GUI Drive"].Drive
 local crewSeat=if fireman then Seat.Parent.FiremanSeat else Seat
 local click,taps=nil,0
 local input={InputBegan={Connect=function() return {} end},GetFocusedTextBox=function() return nil end}
 local player={GetAttribute=function() return false end}
 local menu={}
 local CamToggle=false
 local active=function() return true end
 local gui=Instance.new("ScreenGui")
 local root=Instance.new("Frame",gui)
 local fire=Instance.new("Frame",gui)
 local eng=Instance.new("Frame",gui)
 local firingTitle=Instance.new("TextLabel",fire)
 local bindings={}
 local frame
 local game={GetService=function() return {PreRender={Connect=function(_,cb) frame=cb return {} end}} end}
 local cam=Instance.new("Camera")
 local workspace={CurrentCamera=cam}
 local lighting765=true
]]..ui..switches..[[
 assert(not switches[Enum.KeyCode.K] and not switches[Enum.KeyCode.C] and not switches[Enum.KeyCode.H])
 assert(switches[Enum.KeyCode.F].name=="FiredoorOpen")
 if not fireman then assert(switches[Enum.KeyCode.L].name=="Headlight" and switches[Enum.KeyCode.M].name=="MarsLight") end
 if remote then
  assert(not gui:FindFirstChild("CabLight",true) and not frame)
 else
  local eye=crewSeat.CFrame*CFrame.new(crewSeat:GetAttribute("CabEye"))
  local target=model[if fireman then "CabGlobe1" else "CabGlobe2"]
  cam.CameraType=Enum.CameraType.Scriptable
  cam.CFrame=CFrame.lookAt(eye.Position,target.Position)
  frame()
  assert(not gui.CabLight.Visible)
  click()
  assert(taps==0)
  CamToggle=true
  frame()
  assert(gui.CabLight.Visible,"cab light missing in cab view")
  local button=gui.CabLight
  assert(button.Text=="" and button.BackgroundTransparency==1 and button.Size==UDim2.fromOffset(46,46))
  assert(button.Ring.Size==UDim2.fromOffset(10,10) and button.Ring:FindFirstChildOfClass("UIStroke"))
  assert(not button.GripValue.Visible)
  click()
  assert(taps==1)
  menu.MenuIsOpen=true
  frame()
  click()
  assert(not button.Visible and taps==1)
  menu.MenuIsOpen=false
  cam.CFrame=eye*CFrame.Angles(-.16,0,0)
  frame()
  assert(not gui.CabLight.Visible)
  CamToggle=false
  frame()
  assert(not gui.CabLight.Visible)
 end
 gui:Destroy()
 cam:Destroy()
end
]]))()
test(model,true,false)
test(model,false,false)
test(model,false,true)
return "765 cab light available in crew first-person views only. H/L/M, C/K and F checked."
