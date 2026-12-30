-- Server Play fixture. Stub player, touch and purchase events. Never contact MarketplaceService.
local rs=game:GetService("RunService")
assert(game.PlaceId==5690559708 and rs:IsStudio() and rs:IsRunning() and rs:IsServer())
local module=Instance.new("ModuleScript")
module.Name="CoachDoorFixture"
local holder=Instance.new("Folder",module)
holder.Name="Accessories"
local result={}
local ok,message=pcall(function()
	local source=game.ServerScriptService.RailroadTickets.Source
	for _,name in {"Presidents_Car_Ticket","First_Class_Ticket"} do
		local tool=game.ServerStorage[name]
		assert(tool:IsA("Tool") and not tool.RequiresHandle and not tool.CanBeDropped)
		tool:Clone().Parent=holder
	end
	local body=assert(source:match("(local passes = .*)"))
	assert(not body:find("MarketplaceService",1,true))
	local n
	body,n=body:gsub('local tags = game:GetService%("CollectionService"%)',"local tags = fixtureTags")
	assert(n==1)
	body,n=body:gsub('door%.Touched:Connect','door.touches:Connect')
	assert(n==1)
	local testHeader=[==[
local function event()
	local t={}
	function t:Connect(f) self.callback=f return {Disconnect=function() self.callback=nil end} end
	function t:fire(...) if self.callback then self.callback(...) end end
	return t
end
local storage=script.Accessories
local pack=Instance.new("Folder",script)
local character={moves=0}
local human={Health=100}
function character:FindFirstChildOfClass(key) if key=="Humanoid" then return human end end
function character:FindFirstChild() return nil end
function character:MoveTo(pt) self.moves+=1 self.last=pt end
local player={UserId=71,Character=character,CharacterAdded=event()}
function player:WaitForChild(name) assert(name=="Backpack") return pack end
local Players={PlayerAdded=event(),PlayerRemoving=event()}
function Players:GetPlayers() return {player} end
function Players:GetPlayerFromCharacter(c) return if c==character then player else nil end
local market={calls=0,PromptGamePassPurchaseFinished=event()}
function market:UserOwnsGamePassAsync(id,pass)
	assert(id==71)
	self.calls+=1
	return pass==12050469
end
local function doorFor(pass)
	local door={touches=event(),Position=Vector3.new(0,4,0),Size=Vector3.new(5,8,1),CFrame=CFrame.identity}
	function door:IsA(k) return k=="BasePart" end
	function door:IsDescendantOf(k) return k==workspace end
	function door:GetAttribute(k) if k=="TicketPass" then return pass end end
	return door
end
local first,pres=doorFor(12050582),doorFor(12050469)
local add,remove=event(),event()
local fixtureTags={}
function fixtureTags:GetTagged(tag) assert(tag=="RailTicketDoor") return {pres} end
function fixtureTags:GetInstanceAddedSignal(tag) return add end
function fixtureTags:GetInstanceRemovedSignal(tag) return remove end
]==]
	local testFooter=[==[
task.wait(.1)
assert(market.calls==2 and #pack:GetChildren()==1 and pack:FindFirstChild("Presidents_Car_Ticket"),"Initial grant")
player.CharacterAdded:fire()
task.wait()
assert(#pack:GetChildren()==1,"Duplicate ticket")
add:fire(first)
local part={Parent=character,Position=Vector3.new(0,0,-1)}
first.touches:fire(part)
assert(character.moves==0,"Non-owner permitted")
pres.touches:fire(part)
pres.touches:fire(part)
assert(character.moves==1 and character.last.Z==3,"Forward pass or debounce")
market.PromptGamePassPurchaseFinished:fire(player,12050582,false)
assert(#pack:GetChildren()==1,"Canceled purchase")
market.PromptGamePassPurchaseFinished:fire(player,12050582,true)
assert(#pack:GetChildren()==2 and pack:FindFirstChild("First_Class_Ticket"),"Second pass")
human.SeatPart={}
first.touches:fire(part)
assert(character.moves==1,"Seated player moved")
human.SeatPart=nil
part.Position=Vector3.new(0,0,1)
first.touches:fire(part)
assert(character.moves==2 and character.last.Z==-3,"Return pass")
remove:fire(first)
assert(first.touches.callback==nil,"Door connection retained")
Players.PlayerRemoving:fire(player)
assert(not owned[player] and market.calls==2,"Unnecessary ownership queries")
return {moves=character.moves,calls=market.calls,tickets=#pack:GetChildren(),checks=10}
]==]
	module.Source=testHeader.."\n"..body.."\n"..testFooter
	result=require(module)
end)
module:Destroy()
result.passed=ok
if not ok then result.failure=tostring(message) end
return game.HttpService:JSONEncode(result)
