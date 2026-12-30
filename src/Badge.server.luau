local Players = game:GetService("Players")
local badges = game:GetService("BadgeService")
local id = script:GetAttribute("BadgeId")
local awarded = {}

Players.PlayerRemoving:Connect(function(player)
	awarded[player] = nil
end)

script.Parent.Touched:Connect(function(part)
	local player = Players:GetPlayerFromCharacter(part.Parent)
	if not player or awarded[player] or game:GetService("RunService"):IsStudio() then return end
	awarded[player] = true
	local ok, result = pcall(function()
		return badges:UserHasBadgeAsync(player.UserId, id) or badges:AwardBadgeAsync(player.UserId, id)
	end)
	if not ok or not result then
		task.delay(10, function() awarded[player] = nil end)
	end
end)
