local players = game:GetService("Players")
local chatService = game:GetService("TextChatService")

local tags = {
	[254] = {"PRESIDENT","255, 157, 20"},
	[255] = {"GROUP HOLDER","255, 157, 20"},
	[253] = {"VICE PRESIDENT","255, 157, 20"},
	[252] = {"EXECUTIVE BOARD","255,0,0"},
	[250] = {"DEVELOPMENT LEAD","85, 0, 127"},
	[249] = {"DEVELOPMENT TEAM","160, 255, 116"},
	[248] = {"ADMIN","117, 0, 0"},
	[240] = {"HONORABLE MEMBER","160, 255, 116"},
}
chatService.OnIncomingMessage = function(message)
	local source = message.TextSource
	local player = source and players:GetPlayerByUserId(source.UserId)
	local tag = player and tags[player:GetAttribute("RailroadRank")]
	if not tag then return nil end
	local props = Instance.new("TextChatMessageProperties")
	props.PrefixText = string.format("<font color='rgb(%s)'>%s</font> %s", tag[2], tag[1], message.PrefixText)
	return props
end
