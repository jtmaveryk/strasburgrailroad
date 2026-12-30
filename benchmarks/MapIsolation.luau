-- Studio Play Client only, with no spawned trains. Run one SITE at a time in a fresh session.
-- For more views change SITE or DIR below. Run a smaller batch by shortening FACTORS.
-- Example second run: SITE = "gift shop", DIR = "+X", FACTORS = {"trees", "lights"}.
-- Use the same graphics level, viewport, FOV, clock, streaming radii and visible foliage.
-- Start near the engine yard using FleetSetup if comparing to the route sweep.
-- Each test changes just one factor between two optimized ("current") samples at the same viewpoint.
-- Second pass reverses the test order. A rejected override is recorded under skipped, never counted as zero.
-- In pairs, a positive *Saved or fpsGain favors the current map. Use only stable pairs and compare both runs.
-- samples[i].passes are separate end-of-window snapshots. Missing passes are unknown. Don't sum them into Stats.
-- Check failure, partial, skipped and restoreErrors first. testIndex is one-based, flanked by current samples.
-- settings counts actual Precise meshes and tagged/lit/shadowed lights. distant uses 250 studs (lights 450).
-- Closer CPU/GPU changes than the two flanking samples' variation are inconclusive.
-- This compares render settings only. It leaves physics, decorations, other lights and display trains alone.
local SITE = "engines"
local DIR = nil -- optional "+X", "-X", "+Z", "-Z"
local FACTORS = {"track", "trees", "lights"}

local sites = {
	spawn = {630,28,26,"-X"}, station = {255,11,-39,"-X"}, ["gift shop"] = {-403,11,-80,"+X"},
	engines = {-726,15,-73,"+X"}, freight = {-949,11,68,"+X"}, hoppers = {-1970,12,110,"+X"},
	["red caboose"] = {-3933,35,65,"+Z"}, Esbenshade = {-10014,35,-13,"+X"},
	Leamans = {-19803,14,5564,"+X"}, Paradise = {-17195,21,9062,"+X"}, turntable = {954,24,-335,"-X"},
}
local dirs = {["+X"]=Vector3.xAxis, ["-X"]=-Vector3.xAxis, ["+Z"]=Vector3.zAxis, ["-Z"]=-Vector3.zAxis}
local site = assert(sites[SITE], "Unknown SITE")
local direction = DIR or site[4]
local dir = assert(dirs[direction], "Unknown DIR")
local eye = Vector3.new(site[1], site[2], site[3])
local target = CFrame.lookAlong(eye, dir - Vector3.yAxis*0.04)
local rs = game:GetService("RunService")
assert(rs:IsClient() and rs:IsRunning() and rs:IsStudio(), "Use Studio Play Client only")
local player = game.Players.LocalPlayer
local character = assert(player.Character, "Wait for the character")
local root = character:WaitForChild("HumanoidRootPart", 5)
local humanoid = character:FindFirstChildOfClass("Humanoid")
assert(root and humanoid and not humanoid.SeatPart, "Use an unseated character")
for _, model in workspace:GetChildren() do
	assert(not model:GetAttribute("StockId"), "Start a clean playtest without spawned stock")
end

local stats = game.Stats
local camera = workspace.CurrentCamera
local analysis = game:GetService("SceneAnalysisService")
local lighting = game:GetService("Lighting")
local content = game:GetService("ContentProvider")
local tag = "RailDownlight"
local auto, precise = Enum.RenderFidelity.Automatic, Enum.RenderFidelity.Precise
local saved = {camera.CFrame, camera.Focus, camera.CameraType, root.CFrame, root.Anchored}
local output = {
	site=SITE, dir=direction, viewport=tostring(camera.ViewportSize), fov=camera.FieldOfView,
	stream=workspace.StreamingEnabled, minRadius=workspace.StreamingMinRadius, targetRadius=workspace.StreamingTargetRadius,
	samples={}, pairs={}, skipped={}, restoreErrors={}, ignoredCanopies=0,
}
local started = os.clock()
local groups = {track={}, trees={}, lights={}}
local changed, connections = {}, {}
local drift = 0
local function safe(label, fn)
	local ok, err = pcall(fn)
	if not ok then
		local list = output.restoreErrors
		if #list < 8 then table.insert(list, label .. " " .. tostring(err)) end
	end
end

-- Record each object before the first write. Try every restoration even if one fails.
local function restore()
	for _, entry in changed do
		local obj = entry.obj
		if entry.fidelity then
			safe("RenderFidelity", function()
				if obj.RenderFidelity ~= entry.fidelity then obj.RenderFidelity = entry.fidelity end
				assert(obj.RenderFidelity == entry.fidelity)
			end)
		else
			safe("Brightness", function()
				obj.Brightness = entry.brightness
				assert(math.abs(obj.Brightness - entry.brightness) < 0.001)
			end)
			safe("Shadows", function()
				obj.Shadows = entry.shadows
				assert(obj.Shadows == entry.shadows)
			end)
			safe("RailDownlight", function()
				if not obj:HasTag(tag) then obj:AddTag(tag) end
				assert(obj:HasTag(tag))
			end)
		end
	end
	if #output.restoreErrors == 0 then table.clear(changed) end
end

local function remember(group, part)
	if part.RenderFidelity == auto then
		table.insert(groups[group], {obj=part, fidelity=part.RenderFidelity})
	end
end

local function railFolder(folder)
	for _, obj in folder:GetDescendants() do
		if obj:IsA("MeshPart") and obj.Anchored and
			((obj.Name == "MeshRail" and obj.MeshId == "rbxassetid://622973432")
			or (obj.Name == "Ties" and obj.MeshId == "rbxassetid://869752370")) then
			remember("track", obj)
		end
	end
end

local function treePart(obj)
	return obj:IsA("MeshPart") and obj.Anchored and obj.Name == "MeshPart" and
		(obj.MeshId == "rbxassetid://682945142" or obj.MeshId == "rbxassetid://682946819")
end

local function inventory()
	for _, folder in workspace:GetChildren() do
		if folder.Name == "Track" or folder.Name == "Cagney Track" then railFolder(folder) end
	end
	local scenery = workspace:FindFirstChild("Scenery")
	if scenery then
		for _, obj in scenery:GetChildren() do
			if obj.Name == "Track" then railFolder(obj) end
			if not obj:IsA("Model") or obj.Name ~= "Model" then continue end
			local parts = obj:GetChildren()
			if #parts ~= 2 or not treePart(parts[1]) or not treePart(parts[2])
				or parts[1].MeshId == parts[2].MeshId or obj:FindFirstChildWhichIsA("LuaSourceContainer", true) then continue end
			for _, part in parts do
				-- Tagged foliage was already optimized before the paired-tree pass.
				if part:HasTag("RouteFoliage") then output.ignoredCanopies += 1
				else remember("trees", part) end
			end
		end
	end
	-- The same controller tag is also used by the fleet. Accept only MapDetail's map branches.
	local function lamps(folder)
		for _, light in folder:GetDescendants() do
			if not light:IsA("Light") or not light:HasTag(tag) or not light.Enabled then continue end
			local host = light:FindFirstAncestorWhichIsA("BasePart")
			local full = light:GetAttribute("NearBrightness")
			if not host or type(full) ~= "number" then continue end
			table.insert(groups.lights, {obj=light, host=host, full=full,
				nearShadow=light:GetAttribute("NearShadows")==true,
				brightness=light.Brightness, shadows=light.Shadows})
		end
	end
	for _, folder in workspace:GetChildren() do
		if folder.Name == "Station Light" or folder.Name == "Lights" then lamps(folder) end
	end
	if scenery then
		for _, folder in scenery:GetChildren() do
			if folder.Name == "Vehicle Shop" or folder.Name == "Candle" then lamps(folder) end
		end
	end
	output.cohort = {}
	for name, entries in groups do
		local far, visible = 0, 0
		for _, e in entries do
			local part = e.host or e.obj
			local distance = (eye-part.Position).Magnitude
			if distance > (if name=="lights" then 450 else 250) then far += 1 end
			local _, onScreen = camera:WorldToViewportPoint(part.Position)
			if onScreen then visible += 1 end
		end
		output.cohort[name] = {count=#entries, distant=far, centersInView=visible}
	end
end

local function override(factor)
	for _, entry in groups[factor] do
		assert(entry.obj:IsDescendantOf(workspace), "streamed out")
		table.insert(changed, entry)
		if factor == "lights" then
			entry.obj:RemoveTag(tag)
		else
			entry.obj.RenderFidelity = precise
			assert(entry.obj.RenderFidelity == precise, "fidelity write ignored")
		end
	end
	if factor == "lights" then
		rs.RenderStepped:Wait() -- let the controller detach before writing the light state
		for _, entry in changed do
			local light = entry.obj
			assert(not light:HasTag(tag), "light tag retained")
			light.Brightness = entry.full
			light.Shadows = entry.nearShadow
		end
	end
end

-- Count actual settings after settling and again after sampling, outside the timed frame loop.
local function readback(mode)
	local check = {trackPrecise=0, treesPrecise=0, tagged=0, lit=0, shadows=0,
		brightness=0, reduced=0, mismatches=0, missing=0}
	for name, list in groups do
		for _, e in list do
			local obj = e.obj
			if not obj:IsDescendantOf(workspace) then check.missing += 1 continue end
			if name == "lights" then
				local tagged = obj:HasTag(tag)
				if tagged then check.tagged += 1 end
				if obj.Enabled and obj.Brightness > 0 then check.lit += 1 end
				if obj.Shadows then check.shadows += 1 end
				check.brightness += obj.Brightness
				if math.abs(obj.Brightness-e.full) > 0.001 or obj.Shadows ~= e.nearShadow then check.reduced += 1 end
				local expected = if mode == name then e.full else e.brightness
				local shadow = if mode == name then e.nearShadow else e.shadows
				if not obj.Enabled or tagged ~= (mode ~= name) or math.abs(obj.Brightness-expected) > 0.001
					or obj.Shadows ~= shadow then check.mismatches += 1 end
			else
				if obj.RenderFidelity == precise then check[name.."Precise"] += 1 end
				if obj.RenderFidelity ~= (if name == mode then precise else e.fidelity) then check.mismatches += 1 end
			end
		end
	end
	return check
end

local function sample(mode)
	task.wait(0.7)
	local before = readback(mode)
	local frames, cpu, gpu, draws, tris = {}, {}, {}, {}, {}
	local elapsed = 0
	local beginStamp = drift
	rs.RenderStepped:Wait()
	repeat
		local dt = rs.RenderStepped:Wait()
		elapsed += dt
		table.insert(frames, dt * 1000)
		table.insert(cpu, stats.RenderCPUFrameTime * 1000)
		table.insert(gpu, stats.RenderGPUFrameTime * 1000)
		table.insert(draws, stats.SceneDrawcallCount)
		table.insert(tris, stats.SceneTriangleCount)
	until elapsed >= 1.05
	for _, series in {frames, cpu, gpu, draws, tris} do table.sort(series) end
	local n = #frames
	local mid = math.ceil(n/2)
	local row = {
		mode=mode, frames=n, fps=n/elapsed, median=frames[mid], p95=frames[math.ceil(0.95*n)], worst=frames[n],
		cpu=cpu[mid], gpu=gpu[mid], draw=draws[mid], tri=tris[mid], clock=lighting.ClockTime,
		beforeMismatch=before.mismatches+before.missing, settings=readback(mode), beginStamp=beginStamp, stamp=drift,
		pending=content.RequestQueueSize, parts=stats.PrimitivesCount, world=#workspace:GetDescendants(),
		viewMoved=(workspace.CurrentCamera ~= camera or (eye-camera.CFrame.Position).Magnitude > 0.1
			or camera.CFrame.LookVector:Dot(target.LookVector) < 0.99999
			or (root.Position-(eye-4*Vector3.yAxis)).Magnitude > 0.1
			or camera.FieldOfView ~= output.fov or tostring(camera.ViewportSize) ~= output.viewport),
	}
	local ok, passes = pcall(function() return analysis:GetTriangleCompositionAsync() end)
	if ok and passes and passes.Children then
		row.passes = {}
		for _, pass in passes.Children do
			row.passes[pass.Name] = {pass.Sizes.Drawcalls, pass.Sizes.Triangles}
		end
	else
		output.passError = tostring(passes)
	end
	table.insert(output.samples, row)
	return row
end

local function compare(left, test, right)
	local reasons = {}
	local function fail(msg) table.insert(reasons, msg) end
	if left.beginStamp ~= right.stamp then fail("streamed or changed parts/lights") end
	if math.abs(right.tri - left.tri) > math.max(left.tri*0.01, 100) then fail("current triangles drifted >1%") end
	if math.abs(right.draw - left.draw) > math.max(left.draw*0.02, 8) then fail("current draws drifted >2%") end
	if test.mode == "lights" and left.settings.reduced == 0 then fail("no lights affected") end
	for _, row in {left, test, right} do
		if row.viewMoved then fail("camera, viewport or character moved") break end
		if row.beforeMismatch + row.settings.mismatches + row.settings.missing > 0 then fail("readback mismatch") break end
		if math.abs(row.clock-left.clock) > 0.05 then fail("time of day changed") break end
		if row.draw == output.skyDraw and row.tri == output.skyTri then fail("renderer counters frozen") break end
	end
	local pair = {factor=test.mode, testIndex=#output.samples-1, stable=#reasons == 0, reasons=reasons}
	if pair.stable then
		for _, key in {"cpu", "gpu", "median", "p95", "tri", "draw"} do
			pair[key.."Saved"] = test[key] - (left[key]+right[key])/2
		end
		pair.fpsGain = (left.fps+right.fps)/2 - test.fps
		pair.triDrift = math.abs(right.tri-left.tri)
		pair.drawDrift = math.abs(right.draw-left.draw)
	end
	table.insert(output.pairs, pair)
end

local ok, err = pcall(function()
	camera.CameraType = Enum.CameraType.Scriptable
	root.Anchored = true
	if workspace.StreamingEnabled then player:RequestStreamAroundAsync(eye, 6) end
	root.CFrame = CFrame.new(eye - Vector3.yAxis*4)
	camera.CFrame = CFrame.lookAlong(eye, Vector3.new(0, 1, -0.1))
	camera.Focus = CFrame.new(eye + Vector3.yAxis*55)
	task.wait(0.5)
	output.skyDraw, output.skyTri = stats.SceneDrawcallCount, stats.SceneTriangleCount
	camera.CFrame, camera.Focus = target, CFrame.new(eye+dir*55)
	task.wait(1.4)
	local function monitor(obj)
		if obj:IsA("BasePart") or obj:IsA("Light") then drift += 1 end
	end
	table.insert(connections, workspace.DescendantAdded:Connect(monitor))
	table.insert(connections, workspace.DescendantRemoving:Connect(monitor))
	local quiet = 0
	for _ = 1, 12 do
		local stamp = drift
		task.wait(0.3)
		quiet = if stamp == drift then quiet + 1 else 0
		if quiet >= 2 then break end
	end
	assert(quiet >= 2, "Streaming did not settle. Re-run this location.")
	inventory()
	local left = sample("current")
	assert(left.draw ~= output.skyDraw or left.tri ~= output.skyTri, "Frozen render counters. Keep the viewport visible.")
	for pass = 1, 2 do
		for index = 1, #FACTORS do
			local order = if pass == 1 then index else #FACTORS + 1 - index
			local factor = FACTORS[order]
			assert(groups[factor], "Unknown factor "..tostring(factor))
			if output.skipped[factor] then continue end
			if #groups[factor] == 0 then output.skipped[factor] = "No eligible streamed instances" continue end
			if os.clock()-started > 42 then output.partial = true return end
			local accepted, problem = pcall(override, factor)
			local test
			if accepted then test = sample(factor) else output.skipped[factor] = tostring(problem) end
			restore()
			assert(#output.restoreErrors == 0, "Restoration failed. End this playtest.")
			local right = sample("current")
			if test then compare(left, test, right) end
			left = right
		end
	end
end)

for _, connection in connections do connection:Disconnect() end
restore()
if workspace.StreamingEnabled then
	safe("return stream", function() player:RequestStreamAroundAsync(saved[4].Position, 6) end)
end
safe("root", function() root.CFrame = saved[4] end)
safe("anchor", function() root.Anchored = saved[5] end)
safe("camera", function() camera.CFrame = saved[1] end)
safe("focus", function() camera.Focus = saved[2] end)
safe("camera type", function() camera.CameraType = saved[3] end)
if not ok then output.failure = tostring(err) end
output.seconds = os.clock()-started
return game:GetService("HttpService"):JSONEncode(output)
