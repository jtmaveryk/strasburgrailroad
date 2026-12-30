-- Run in Studio Edit. Only the clone sees the simulated server, trains and clock.
assert(game:GetService("RunService"):IsStudio())
local function checkServer(id, ownerId, shouldExpire)
	local copy = game.ServerScriptService.StockRetirement:Clone()
	copy:SetAttribute("ServerId", id)
	copy:SetAttribute("OwnerId", ownerId)
	Instance.new("BindableEvent", copy).Name = "Leaving"
	Instance.new("Folder", copy).Name = "Yard"
	copy.Source = [[
local os = {clock = function() return 0 end}
local task = {spawn = function() end} -- advance by calling sweep directly
local workspace = script.Yard
local players = {PlayerRemoving = script.Leaving.Event, GetPlayers = function() return {} end}
local game = {
	PrivateServerId = script:GetAttribute("ServerId"),
	PrivateServerOwnerId = script:GetAttribute("OwnerId"),
	GetService = function(_, name) assert(name == "Players") return players end,
}
]] .. copy.Source
	local ok, err = pcall(function()
		local retirement = require(copy)
		local parked = Instance.new("Model", copy.Yard)
		local driven = Instance.new("Model", copy.Yard)
		local player = {UserId = 42}
		retirement.track(parked, player)
		retirement.track(driven, {UserId = 43})
		driven:SetAttribute("RemoteEngineer", 43)
		retirement.sweep(0)
		copy.Leaving:Fire(player)
		task.wait()
		driven:SetAttribute("RemoteEngineer", nil)
		retirement.sweep(10)
		retirement.sweep(899)
		assert(parked.Parent and driven.Parent, "Early expiry")
		retirement.sweep(900)
		assert((parked.Parent == nil) == shouldExpire and driven.Parent, "Owner departure")
		retirement.sweep(910)
		assert((driven.Parent == nil) == shouldExpire, "Idle expiry")
		retirement.sweep(86400)
		assert(#copy.Yard:GetChildren() == (if shouldExpire then 0 else 2), "Long idle")
	end)
	copy:Destroy()
	assert(ok, err)
end

checkServer("", 0, true)
checkServer("private", 42, false)
checkServer("reserved", 0, false)
return "Passed public, private and reserved server cleanup checks"
