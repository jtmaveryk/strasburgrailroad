-- Run in Studio's client Command Bar while seated in a fresh Present Day No. 90.
-- Open the rear shed door first and keep the reverse route clear through X = -1100.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsClient())
local player = game.Players.LocalPlayer
local driver = player.PlayerGui.Car.Frame.Seat.Value
local train = workspace["SRC 90 Present Day"]
assert(driver:IsDescendantOf(train) and driver.Occupant == player.Character.Humanoid)
local chassis = train:FindFirstChild("GOING", true)
local motor = train:FindFirstChild("VS2Motor", true)
local rows = {}

local function gear(notch, seconds)
    driver.Controller:FireServer({Th = notch / 8, Rev = -1, Br = 1})
    local start = os.clock()
    local samples, stalled, slow, total, verticalSum = 0, 0, 0, 0, 0
    local minimum = math.huge
    -- Each notch adds 2.25 rad/s on the 3.2 stud drivers. Skip the initial transition.
    while os.clock() - start < seconds do
        task.wait()
        if os.clock() - start < 0.6 then continue end
        local velocity = chassis.AssemblyLinearVelocity
        local speed = -velocity.X
        local spin = motor.Attachment1.Parent.AssemblyAngularVelocity.Z
        samples += 1
        if math.abs(spin) < 0.3 then stalled += 1 end
        if speed < notch * 7.2 * 0.7 then slow += 1 end
        total += speed
        minimum = math.min(minimum, speed)
        verticalSum += velocity.Y ^ 2
    end
    assert(samples > 0, "No steady-state samples")
    table.insert(rows, string.format("g%d x%.0f avg%.2f min%.2f vertRMS%.3f stalled%d slow%d n%d",
        notch, chassis.Position.X, total / samples, minimum, math.sqrt(verticalSum / samples), stalled, slow, samples))
end

local ok, err = pcall(function()
    gear(1, 1)
    gear(2, 1)
    gear(3, 1)
    gear(4, 9)
    gear(2, 6)
    gear(1, 4)
end)
if driver.Parent then driver.Controller:FireServer({Th = 0, Rev = -1, Br = 1}) end
assert(ok, err)
print(table.concat(rows, "\n"))
