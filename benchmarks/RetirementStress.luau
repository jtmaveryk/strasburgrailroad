-- Run in Studio Server Play from the command bar or execute_luau with source access.
-- Only the cloned module sees this roster and clock. No players or existing trains are edited.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer(), "Studio Server Play only")

local report = { passed = false, checks = {}, sweeps = 0, maxDeleted = 0, virtualSeconds = 0 }
local cleanup = {}
local function disposable(obj)
	table.insert(cleanup, obj)
	return obj
end

local function check(name, condition)
	report.checks[name] = not not condition
	assert(condition, name .. " at t=" .. report.virtualSeconds)
end

local function test()
	local copy = disposable(game.ServerScriptService.StockRetirement:Clone())
	copy.Name = "RetirementStressSandbox"
	Instance.new("BindableEvent", copy).Name = "FixtureLeaving"
	-- Run the production body unchanged. Replace only its clock, scheduler and player service.
	copy.Source = [[
local stamp, roster = 0, {}
local os = {clock = function() return stamp end}
local task = {spawn = function() end} -- sweeps are manual
local players = {PlayerRemoving = script.FixtureLeaving.Event, GetPlayers = function() return roster end}
local game = {PrivateServerId = "", GetService = function(_, name) assert(name == "Players", name) return players end}
local function loadRetirement()
]] .. copy.Source .. [[

end
return {api = loadRetirement(), roster = roster, setTime = function(t) stamp = t end}
]]
	local sandbox = require(copy)
	local retirement = sandbox.api
	local function advance(t)
		assert(t >= report.virtualSeconds, "Clock must not go backwards")
		report.virtualSeconds = t
		sandbox.setTime(t)
	end

	local origin = Vector3.new(0, 3000, 500)
	local away = origin + Vector3.new(0, 25, 0)
	local function model(name)
		local m = disposable(Instance.new("Model"))
		m.Name = "RetirementStress_" .. name
		return m
	end
	local function part(m, name, pos, size, class)
		local p = Instance.new(class or "Part")
		p.Name, p.Anchored, p.Size, p.Position = name, true, size, pos
		p.Parent = m
		return p
	end
	local function standingPlayer(id)
		local char = model("Walker" .. id)
		local root = part(char, "HumanoidRootPart", away + Vector3.xAxis * id * 4, Vector3.one)
		root.CanCollide = false
		char.Parent = workspace
		local player = {UserId = id, Character = char}
		table.insert(sandbox.roster, player)
		return player, root
	end
	local owner, walker = standingPlayer(1)
	local guest, walker2 = standingPlayer(2)

	local trains = {}
	local function train(name, offset)
		local m = model(name)
		local deck = part(m, "Connect", origin + Vector3.xAxis * offset, Vector3.new(12, 1, 8))
		Instance.new("Attachment", deck)
		m.Parent = workspace
		table.insert(trains, m)
		return m, deck
	end
	local a, deckA = train("A", 0)
	local b, deckB = train("B", 30)
	local c, deckC = train("C", 60)
	local first = part(a, "First", origin + Vector3.new(-3, 1, 0), Vector3.new(3, 1, 3), "Seat")
	local second = part(a, "Second", origin + Vector3.new(3, 1, 0), Vector3.new(3, 1, 3), "VehicleSeat")
	for _, m in trains do retirement.track(m, owner) end

	local function count()
		local n = 0
		for _, m in trains do
			assert(retirement.tracked(m) == (m.Parent == workspace), "Registry mismatch for " .. m.Name)
			if m.Parent == workspace then n += 1 end
		end
		return n
	end
	local function step(t)
		advance(t)
		local before = count()
		local examined = retirement.sweep(t)
		local deleted = before - count()
		report.sweeps += 1
		report.maxDeleted = math.max(report.maxDeleted, deleted)
		assert(deleted >= 0 and deleted <= 1, "Deletion budget exceeded at t=" .. t)
		return examined
	end

	-- A real, disposable humanoid exercises Occupant signals independently of the walking probes.
	local npc = model("Rider")
	local root = part(npc, "HumanoidRootPart", away, Vector3.new(2, 2, 1))
	root.CanCollide = false
	npc.PrimaryPart = root
	local function body(name, offset)
		local limb = part(npc, name, away + Vector3.yAxis * offset, Vector3.new(2, 1, 1))
		limb.Anchored, limb.CanCollide = false, false
		local joint = Instance.new("WeldConstraint")
		joint.Part0, joint.Part1, joint.Parent = root, limb, root
	end
	body("Torso", 0)
	body("Head", 1.5)
	local human = Instance.new("Humanoid")
	human.RequiresNeck = false
	human.Parent = npc
	npc.Parent = workspace
	local function awaitSeat(name, ready)
		local deadline = os.clock() + 3
		repeat run.Heartbeat:Wait() until ready() or os.clock() >= deadline
		run.Heartbeat:Wait() -- let deferred Occupant listeners see the current virtual time
		check(name, ready())
	end
	local function sit(t, seat)
		advance(t)
		npc:PivotTo(seat.CFrame + Vector3.yAxis * 3)
		root.Anchored = false
		seat:Sit(human)
		awaitSeat("board" .. seat.Name, function() return seat.Occupant == human end)
	end
	local function leave(t, seat)
		advance(t)
		-- Scripted NPCs can immediately reseat while their torso still touches the seat.
		-- Release the fixture weld and move clear before yielding to deferred listeners.
		local weld = seat:FindFirstChild("SeatWeld")
		local ours = weld and weld:IsA("JointInstance") and
			((weld.Part0 and weld.Part0:IsDescendantOf(npc)) or (weld.Part1 and weld.Part1:IsDescendantOf(npc)))
		seat.Disabled = true
		human.Sit = false
		if ours and weld.Parent == seat then weld:Destroy() end
		root.Anchored = true
		npc:PivotTo(CFrame.new(away))
		awaitSeat("exit" .. seat.Name, function()
			return not seat.Occupant and not seat:FindFirstChild("SeatWeld")
		end)
	end

	check("neverBoarded", not step(1000) and count() == 3)
	sit(1010, first)
	leave(1020, first)
	check("beforeFirstExpiry", not step(1919) and a.Parent == workspace)
	sit(1919, second) -- same train, different seat avoids Roblox's same-seat cooldown
	check("occupiedAtFirstDeadline", not step(1920) and a.Parent == workspace)
	leave(2000, second)

	local function stand()
		walker.Position = deckB.Position + Vector3.yAxis * 3
		walker2.Position = deckC.Position + Vector3.yAxis * 3
		run.Heartbeat:Wait()
	end
	local function walkAway()
		walker.Position = away + Vector3.xAxis * 4
		walker2.Position = away + Vector3.xAxis * 8
		run.Heartbeat:Wait()
	end
	stand()
	step(2050)
	walkAway()
	step(2060)
	check("reboardingReset", not step(2899) and count() == 3)

	local rope = Instance.new("RopeConstraint")
	rope.Length = 35
	rope.Attachment0, rope.Attachment1 = deckB.Attachment, deckA.Attachment
	rope.Parent = deckB -- no outgoing constraint on A
	run.Heartbeat:Wait()
	check("incomingRope", step(2900) and count() == 3)
	rope:Destroy()
	run.Heartbeat:Wait()
	deckA.Anchored = false
	deckA.AssemblyLinearVelocity = Vector3.xAxis * 8
	check("moving", deckA.AssemblyLinearVelocity.Magnitude > 1 and step(2905) and count() == 3)
	deckA.AssemblyLinearVelocity = Vector3.zero
	deckA.AssemblyAngularVelocity = Vector3.yAxis * 2
	check("rotating", deckA.AssemblyAngularVelocity.Magnitude > 1 and step(2910) and count() == 3)
	deckA.AssemblyAngularVelocity = Vector3.zero
	deckA.Anchored = true
	check("independentExpiry", step(2915) and not a.Parent and b.Parent and c.Parent)
	check("ownerRemained", sandbox.roster[1] == owner and sandbox.roster[2] == guest)

	stand()
	check("standingAtDeadline", not step(2960) and count() == 2)
	walkAway()
	step(3000)
	check("standingReset", not step(3899) and count() == 2)
	check("oneAtDeadline", step(3900) and count() == 1)
	check("secondNextSweep", step(3900) and count() == 0)
	check("emptyRegistry", not step(3900))
end

local ok, err = pcall(test)
if not ok then report.failure = tostring(err) end
local errors = {}
for i = #cleanup, 1, -1 do
	local removed, reason = pcall(function() cleanup[i]:Destroy() end)
	if not removed then table.insert(errors, tostring(reason)) end
end
report.cleaned = #errors == 0
if not report.cleaned then report.cleanupErrors = errors end
report.passed = ok and report.cleaned
return game:GetService("HttpService"):JSONEncode(report)
