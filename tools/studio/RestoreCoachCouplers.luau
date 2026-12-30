-- Run in Studio Edit on the working library only.
local stock=game.ServerStorage.RailroadStock
local repaired,converted,disabled=0,0,0
for _,m in stock:GetChildren() do
	if m:FindFirstChild("Drive",true) then continue end
	for _,port in m:GetDescendants() do
		if port.Name~="Connect" or not port:IsA("BasePart") or port:GetAttribute("StockCoupler") then continue end
		if m:GetAttribute("StockId")=="stock-046" and not port:FindFirstChild("Attachment") then
			for _,peer in m:GetChildren() do
				if peer.Name=="Connect" and peer~=port and peer:FindFirstChild("Attachment") then
					for _,obj in peer:GetChildren() do
						if obj:IsA("Attachment") or obj:IsA("ClickDetector") or obj:IsA("Sound") then obj:Clone().Parent=port end
					end
				end
			end
		end
		local own=assert(port:FindFirstChild("Attachment"))
		local rope=port:FindFirstChild("RopeConstraint")
		if not rope then
			assert(m:GetAttribute("StockId")=="stock-089" or m:GetAttribute("StockId")=="stock-046")
			rope=Instance.new("RopeConstraint")
			rope.Attachment0,rope.Attachment1=own,own
			rope.Length=if m:GetAttribute("StockId")=="stock-046" then .996 else 1.05
			rope.Visible=true
			rope.Thickness=.2
			rope.Parent=port
			repaired+=1
		end
		assert(rope.Attachment0==own and port:FindFirstChildOfClass("ClickDetector"))
		for _,v in port:GetChildren() do
			if v:IsA("Script") and (v.Source:find("RopeConstraint") or v.Source:find("onTouched")) then
				v.Enabled=false
				disabled+=1
			end
		end
		port:SetAttribute("StockCoupler",true)
		converted+=1
	end
end
return {added=repaired,converted=converted,disabled=disabled}
