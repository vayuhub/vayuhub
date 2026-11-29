-- Blox Fruits Auto Chest + Mod Menu (VayuHub v7)
-- Executor script (Delta/Solara/Xeno/Fluxus etc.)

-- Wait for game to finish loading
if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")

local Player = Players.LocalPlayer
local getgenv = getgenv or function() return _G end

-- Blox Fruits native Notification Module
local NotificationModule = nil
pcall(function()
    NotificationModule = require(ReplicatedStorage:WaitForChild("Notification", 3))
end)

-- Auto Team Selection (Marines)
local function autoSelectTeam()
    pcall(function()
        local commF = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_")
        if commF then
            commF:InvokeServer("SetTeam", "Marines")
        end
    end)
end
task.spawn(autoSelectTeam)

-- Global counters & item helpers
local chestsCollected = 0

local function hasSpecificItem(itemName)
    for _, container in ipairs({ Player:FindFirstChild("Backpack"), Player.Character }) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item.Name == itemName then
                    return true
                end
            end
        end
    end
    return false
end

--================ CONFIG ================--
local Config = {
    TweenSpeed = 310,          -- studs/sec, safe max for Blox Fruits anti-cheat (no rubberband)
    TeleportSpeed = 315,      -- manual teleport buttons safe speed (no rollback)
    ChestOpenWait = 0.4,       -- wait after reaching chest
    AfterChestWait = 0.5,      -- wait before next chest
    NoChestWait = 2.5,         -- wait before server hop when no chest found
    IslandCheckWait = 0.8,     -- wait after moving to island anchor
    LongDistance = 600,        -- isse zyada door ho toh fast travel (far chest)
    ProbeDistance = 700,       -- island anchor ke around itne studs check karega
    AnchorMergeDistance = 700, -- isse kam door wali location ko duplicate maanega
    ProbeSpeed = 310,          -- island probe tween speed (safe = anti-cheat safe)
    FarTravelSpeed = 315,      -- bahut door ke chest tak ki max tween speed (anti-cheat safe)
    ChestArriveDistance = 120, -- itne se zyada door ho toh chest claim skip
    MaxChestAttempts = 1,      -- Har chest ko sirf 1 hi baar try karega (no double jump)
    FarmButtonName = "Auto Chest Farm",
    AutoHopDelay = 90,         -- 90 seconds baad 1 baar server hop karega
    MaxHopAttempts = 10,       -- hop fail hone par max 10 tries karega
    HopRetryDelay = 5,         -- teleport fail hone par 5 seconds baad retry karega
}

--================ TARGET ITEMS ================--
local TargetItems = {
    ["Fist of Darkness"] = true,
    ["God's Chalice"] = true,
    ["Gods Chalice"] = true,
    ["HolyGrail"] = true,
    ["Holy Grail"] = true,
    ["Sweet Chalice"] = true,
}

--================ SEA / PLACE IDS ================--
local SeaByPlace = {
    [2753915549] = 1,
    [4442272183] = 2,
    [7449423635] = 3,
    [85211729168715] = 1,
    [79091703265657] = 2,
    [100117331123089] = 3,
}
local CanonicalPlaceIDs = {
    [1] = 2753915549,  -- Sea 1 (First Sea / Main)
    [2] = 4442272183,  -- Sea 2 (Second Sea / Dressrosa)
    [3] = 7449423635,  -- Sea 3 (Third Sea / Zou)
}
local TravelRemote = {
    [1] = "TravelMain",
    [2] = "TravelDressrosa",
    [3] = "TravelZou",
}

--================ COORDINATES (from public scripts/wiki) ================--
local DarkArenaCF = CFrame.new(3464.7700195313, 13.375151634216, -3368.90234375) -- Dark Area / Dark Arena island (Sea 2)
local CastleOnSeaCF = CFrame.new(-5498.0458984375, 313.79473876953, -2860.6022949219)
local HotAndColdCF = CFrame.new(-5600, 80, -5100) -- Hot and Cold island (Secret Laboratory / FOD)

local SafeZones = {
    [1] = {
        { Name = "Pirate Starter", CFrame = CFrame.new(979.79895019531, 16.516613006592, 1429.0466308594) },
        { Name = "Marine Starter", CFrame = CFrame.new(-2566.4296875, 6.8556680679321, 2045.2561035156) },
    },
    [2] = {
        { Name = "Cafe", CFrame = CFrame.new(-380.47927856445, 77.220390319824, 255.82550048828) },
    },
    [3] = {
        { Name = "Port Town Docks", CFrame = CFrame.new(-290.7376708984375, 6.729952812194824, 5343.5537109375) },
        { Name = "Castle on the Sea", CFrame = CastleOnSeaCF },
    },
}

local IslandRoutes = {
    [1] = {
        { Name = "WindMill", CFrame = CFrame.new(979.79895019531, 16.516613006592, 1429.0466308594) },
        { Name = "Marine", CFrame = CFrame.new(-2566.4296875, 6.8556680679321, 2045.2561035156) },
        { Name = "Middle Town", CFrame = CFrame.new(-690.33081054688, 15.09425163269, 1582.2380371094) },
        { Name = "Jungle", CFrame = CFrame.new(-1612.7957763672, 36.852081298828, 149.12843322754) },
        { Name = "Pirate Village", CFrame = CFrame.new(-1181.3093261719, 4.7514905929565, 3803.5456542969) },
        { Name = "Desert", CFrame = CFrame.new(944.15789794922, 20.919729232788, 4373.3002929688) },
        { Name = "Snow Island", CFrame = CFrame.new(1347.8067626953, 104.66806030273, -1319.7370605469) },
        { Name = "MarineFord", CFrame = CFrame.new(-4914.8212890625, 50.963626861572, 4281.0278320313) },
        { Name = "Colosseum", CFrame = CFrame.new(-1427.6203613281, 7.2881078720093, -2792.7722167969) },
        { Name = "Sky Island 1", CFrame = CFrame.new(-4869.1025390625, 733.46051025391, -2667.0180664063) },
        { Name = "Prison", CFrame = CFrame.new(4875.330078125, 5.6519818305969, 734.85021972656) },
        { Name = "Magma Village", CFrame = CFrame.new(-5247.7163085938, 12.883934020996, 8504.96875) },
        { Name = "Fountain City", CFrame = CFrame.new(5127.1284179688, 59.501365661621, 4105.4458007813) },
        { Name = "Mob Island", CFrame = CFrame.new(-2850.20068, 7.39224768, 5354.99268) },
    },
    [2] = {
        { Name = "The Cafe", CFrame = CFrame.new(-380.47927856445, 77.220390319824, 255.82550048828) },
        { Name = "Frist Spot", CFrame = CFrame.new(-11.311455726624, 29.276733398438, 2771.5224609375) },
        { Name = "Dark Arena", CFrame = DarkArenaCF },
        { Name = "Flamingo Mansion", CFrame = CFrame.new(-483.73370361328, 332.0383605957, 595.32708740234) },
        { Name = "Flamingo Room", CFrame = CFrame.new(2284.4140625, 15.152037620544, 875.72534179688) },
        { Name = "Green Zone", CFrame = CFrame.new(-2448.5300292969, 73.016105651855, -3210.6306152344) },
        { Name = "Hot and Cold", CFrame = HotAndColdCF },
        { Name = "Factory", CFrame = CFrame.new(424.12698364258, 211.16171264648, -427.54049682617) },
        { Name = "Colosseum", CFrame = CFrame.new(-1503.6224365234, 219.7956237793, 1369.3101806641) },
        { Name = "Zombie Island", CFrame = CFrame.new(-5622.033203125, 492.19604492188, -781.78552246094) },
        { Name = "Two Snow Mountain", CFrame = CFrame.new(753.14288330078, 408.23559570313, -5274.6147460938) },
        { Name = "Punk Hazard", CFrame = CFrame.new(-6127.654296875, 15.951762199402, -5040.2861328125) },
        { Name = "Ice Castle", CFrame = CFrame.new(6148.4116210938, 294.38687133789, -6741.1166992188) },
        { Name = "Forgotten Island", CFrame = CFrame.new(-3032.7641601563, 317.89672851563, -10075.373046875) },
        { Name = "Ussop Island", CFrame = CFrame.new(4816.8618164063, 8.4599885940552, 2863.8195800781) },
    },
    [3] = {
        { Name = "Port Town", CFrame = CFrame.new(-290.7376708984375, 6.729952812194824, 5343.5537109375) },
        { Name = "Great Tree", CFrame = CFrame.new(2681.2736816406, 1682.8092041016, -7190.9853515625) },
        { Name = "Castle on the Sea", CFrame = CastleOnSeaCF },
        { Name = "Hydra Island", CFrame = CFrame.new(5228.8842773438, 604.23400878906, 345.0400390625) },
        { Name = "Floating Turtle", CFrame = CFrame.new(-13274.528320313, 531.82073974609, -7579.22265625) },
        { Name = "Mansion", CFrame = CFrame.new(-12471.169921875, 374.94024658203, -7551.677734375) },
        { Name = "Haunted Castle", CFrame = CFrame.new(-9515.3720703125, 164.00624084473, 5786.0610351562) },
        { Name = "Ice Cream Island", CFrame = CFrame.new(-902.56817626953, 79.93204498291, -10988.84765625) },
        { Name = "Peanut Island", CFrame = CFrame.new(-2062.7475585938, 50.473892211914, -10232.568359375) },
        { Name = "Cake Island", CFrame = CFrame.new(-1884.7747802734375, 19.327526092529297, -11666.8974609375) },
        { Name = "Noname Island", CFrame = CFrame.new(231.742981, 25.3354111, -12199.0537) },
    },
}

--================ PROBE POINTS (9 per island: center + 3x3 grid) ================--
local D = Config.ProbeDistance
local ProbeOffsets = {
    Vector3.new(0, 0, 0),
    Vector3.new(D, 0, 0),
    Vector3.new(-D, 0, 0),
    Vector3.new(0, 0, D),
    Vector3.new(0, 0, -D),
    Vector3.new(D, 0, D),
    Vector3.new(-D, 0, D),
    Vector3.new(D, 0, -D),
    Vector3.new(-D, 0, -D),
}

--================ STATE ================--
local farming = false
local visitedChests = {}
local visitedPositions = {}
local chestAttempts = {}
local islandAnchors = {}
local islandIndex = 1
local probeIndex = 1
local islandTourDone = false
local activeTween = nil
local statusLabel = nil
local farmButton = nil
local serverAgeLabel = nil

--================ HELPERS ================--
local function getHRP()
    local char = Player.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function currentSea()
    if SeaByPlace[game.PlaceId] then
        return SeaByPlace[game.PlaceId]
    end
    -- Fallback via workspace objects/locations
    local origin = Workspace:FindFirstChild("_WorldOrigin")
    local locations = origin and origin:FindFirstChild("Locations")
    if locations then
        if locations:FindFirstChild("The Cafe") or locations:FindFirstChild("Green Zone") or locations:FindFirstChild("Dark Area") or locations:FindFirstChild("Factory") then
            return 2
        elseif locations:FindFirstChild("Castle on the Sea") or locations:FindFirstChild("Floating Turtle") or locations:FindFirstChild("Hydra Island") or locations:FindFirstChild("Port Town") then
            return 3
        elseif locations:FindFirstChild("Jungle") or locations:FindFirstChild("WindMill") or locations:FindFirstChild("Middle Town") then
            return 1
        end
    end
    return 1
end

local function getTargetPlaceId()
    local s = currentSea()
    if s and CanonicalPlaceIDs[s] then
        return CanonicalPlaceIDs[s]
    end
    return game.PlaceId
end

local function updateStatus(text)
    if statusLabel then
        statusLabel.Text = text
    end
end

local function notify(text)
    updateStatus(text)
    task.spawn(function()
        local shown = false
        if NotificationModule then
            pcall(function()
                NotificationModule.new("<Color=Cyan>" .. tostring(text) .. "<Color=/>"):Display()
                shown = true
            end)
        end
        if not shown then
            pcall(function()
                game:GetService("StarterGui"):SetCore("SendNotification", {
                    Title = "VayuHub",
                    Text = tostring(text):gsub("<[^>]+>", ""),
                    Duration = 3,
                })
            end)
        end
    end)
end

local probeAnchorPrev = nil
local function setProbeAnchor(state)
    local hrp = getHRP()
    if not hrp then return end
    if state then
        if probeAnchorPrev == nil then
            probeAnchorPrev = hrp.Anchored
        end
        hrp.Anchored = true
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    else
        if probeAnchorPrev ~= nil then
            hrp.Anchored = probeAnchorPrev
            probeAnchorPrev = nil
        else
            hrp.Anchored = false
        end
        hrp.AssemblyLinearVelocity = Vector3.zero
    end
end

local function hasTargetItem()
    local containers = { Player:FindFirstChild("Backpack"), Player.Character }
    for _, container in ipairs(containers) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if TargetItems[item.Name] then
                    return item.Name
                end
            end
        end
    end
    return nil
end

local function stopFarmForItem(itemName)
    farming = false
    if activeTween then
        pcall(function() activeTween:Cancel() end)
        activeTween = nil
    end
    setProbeAnchor(false)
    if farmButton then
        farmButton.Text = "Auto Chest Farm: OFF"
        farmButton.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
    end
    if itemName == "God's Chalice" or itemName == "Gods Chalice" or itemName == "HolyGrail" or itemName == "Holy Grail" then
        notify("Ngừng lại vì có Chén Thánh! (" .. itemName .. " found)")
    else
        notify("Got " .. itemName .. " - chest farm stopped, going safe zone")
    end
    task.spawn(function()
        task.wait(0.4)
        local cf = nearestSafeZoneCF()
        if cf then
            warpTo(cf.CFrame + Vector3.new(0, 8, 0))
            notify("Safe zone: " .. cf.Name)
        end
    end)
end

local function stopFarmForTeleport()
    farming = false
    if activeTween then
        pcall(function() activeTween:Cancel() end)
        activeTween = nil
    end
    setProbeAnchor(false)
    if farmButton then
        farmButton.Text = "Auto Chest Farm: OFF"
        farmButton.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
    end
end

local function isChestName(name)
    return name:lower():find("chest", 1, true) ~= nil
end

local function isExactChestName(name)
    return name:lower():match("^chest%d+$") ~= nil
end

local function hasChestInteraction(obj)
    if not obj:IsA("BasePart") then return false end
    return obj:FindFirstChild("TouchInterest") ~= nil
        or obj:FindFirstChildOfClass("ClickDetector") ~= nil
        or obj:FindFirstChildOfClass("ProximityPrompt") ~= nil
end

local function instanceHasChestInteraction(root)
    if hasChestInteraction(root) then return true end
    for _, d in ipairs(root:GetDescendants()) do
        if d:IsA("ClickDetector") or d:IsA("ProximityPrompt") then
            return true
        end
        if hasChestInteraction(d) then
            return true
        end
    end
    return false
end

local function isChestTriggerPart(obj)
    return obj:IsA("BasePart") and isChestName(obj.Name) and hasChestInteraction(obj)
end

local function getChestPart(chest)
    if chest:IsA("BasePart") then
        return chest
    end
    if chest:IsA("Model") then
        for _, d in ipairs(chest:GetDescendants()) do
            if hasChestInteraction(d) then
                return d
            end
        end
        if chest.PrimaryPart then
            return chest.PrimaryPart
        end
        for _, d in ipairs(chest:GetDescendants()) do
            if d:IsA("BasePart") then
                return d
            end
        end
    end
    return nil
end

local function getChestCFrame(chest)
    local part = getChestPart(chest)
    if part then
        return part.CFrame + Vector3.new(0, 3, 0)
    end
    if chest:IsA("Model") then
        local ok, piv = pcall(function() return chest:GetPivot() end)
        if ok and piv then
            return piv + Vector3.new(0, 3, 0)
        end
    end
    return nil
end

local function isPositionVisited(pos)
    if not pos then return false end
    for _, vpos in ipairs(visitedPositions) do
        if (pos - vpos).Magnitude <= 30 then
            return true
        end
    end
    return false
end

local function markChestVisited(chest)
    if not chest then return end
    visitedChests[chest] = true
    if chest:IsA("Model") then
        for _, d in ipairs(chest:GetDescendants()) do
            visitedChests[d] = true
        end
    elseif chest.Parent and chest.Parent:IsA("Model") then
        visitedChests[chest.Parent] = true
        for _, d in ipairs(chest.Parent:GetDescendants()) do
            visitedChests[d] = true
        end
    end
    local cf = getChestCFrame(chest)
    if cf then
        table.insert(visitedPositions, cf.Position)
    end
end

local function getChests()
    local chests = {}
    local seen = {}
    local chestModels = Workspace:FindFirstChild("ChestModels")
    local worldOrigin = Workspace:FindFirstChild("_WorldOrigin")
    local locations = worldOrigin and worldOrigin:FindFirstChild("Locations")

    local function inChestModels(inst)
        if chestModels ~= nil and inst:IsDescendantOf(chestModels) then return true end
        if locations ~= nil and inst:IsDescendantOf(locations) then return true end
        local p = inst.Parent
        while p and p ~= Workspace do
            local n = p.Name:lower()
            if n == "chestmodels" or n == "chests" or n == "chest" or n == "locations" then
                return true
            end
            p = p.Parent
        end
        return false
    end

    local function add(obj)
        if not obj or seen[obj] or visitedChests[obj] then return end
        if not getChestPart(obj) then return end
        local cf = getChestCFrame(obj)
        if not cf or isPositionVisited(cf.Position) then return end
        seen[obj] = true
        table.insert(chests, obj)
    end

    -- Check _WorldOrigin.Locations first (fast lookup for island chests)
    if locations then
        for _, obj in ipairs(locations:GetDescendants()) do
            if obj:IsA("BasePart") and isChestName(obj.Name) then
                add(obj)
            elseif obj:IsA("Model") and isChestName(obj.Name) then
                add(obj)
            end
        end
    end

    -- Actual chest parts (Chest1/Chest2/Chest3 etc.) can be nested anywhere in Workspace
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") and isChestName(obj.Name) then
            if isExactChestName(obj.Name) or hasChestInteraction(obj) then
                add(obj)
            end
        elseif obj:IsA("Model") and isChestName(obj.Name) then
            local triggerCount = 0
            for _, d in ipairs(obj:GetDescendants()) do
                if isChestTriggerPart(d) then
                    triggerCount += 1
                end
            end
            if triggerCount <= 1 and (inChestModels(obj) or instanceHasChestInteraction(obj)) then
                add(obj)
            end
        end
    end

    -- Same chest ke model/part duplicates ko position se merge karo, trigger part prefer karo
    local function score(obj)
        if obj:IsA("BasePart") then return 3 end
        if instanceHasChestInteraction(obj) then return 2 end
        return 1
    end

    table.sort(chests, function(a, b)
        local sa, sb = score(a), score(b)
        if sa ~= sb then return sa > sb end
        return tostring(a) < tostring(b)
    end)

    local deduped = {}
    for _, obj in ipairs(chests) do
        local cf = getChestCFrame(obj)
        local duplicate = false
        if cf then
            for _, kept in ipairs(deduped) do
                local kcf = getChestCFrame(kept)
                if kcf and (cf.Position - kcf.Position).Magnitude <= 30 then
                    duplicate = true
                    break
                end
            end
        end
        if not duplicate then
            table.insert(deduped, obj)
        end
    end

    return deduped
end

local function getNearestChest()
    local hrp = getHRP()
    if not hrp then return nil end
    local chests = getChests()
    local nearest, best = nil, math.huge
    for _, chest in ipairs(chests) do
        local cf = getChestCFrame(chest)
        if cf then
            local dist = (hrp.Position - cf.Position).Magnitude
            if dist < best then
                best = dist
                nearest = chest
            end
        end
    end
    return nearest
end

local noclipConnection = nil
local function setNoclip(state)
    if state then
        if not noclipConnection then
            noclipConnection = RunService.Stepped:Connect(function()
                local char = Player.Character
                if char then
                    for _, d in ipairs(char:GetDescendants()) do
                        if d:IsA("BasePart") and d.CanCollide then
                            d.CanCollide = false
                        end
                    end
                end
            end)
        end
    else
        if noclipConnection then
            noclipConnection:Disconnect()
            noclipConnection = nil
        end
        local char = Player.Character
        if char then
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
                    d.CanCollide = true
                end
            end
        end
    end
end

local function tweenTo(cf, speed, mustFinish)
    local hrp = getHRP()
    if not hrp or not cf then return false end
    local dist = (hrp.Position - cf.Position).Magnitude
    if dist < 4 then return true end
    if dist > Config.LongDistance and not mustFinish then
        updateStatus("Long distance: " .. math.floor(dist) .. " studs")
    end

    setNoclip(true)

    -- Blox Fruits safe speed limit (315 studs/s max to prevent 1-3s rubberband / rollback)
    local safeSpeed = math.clamp(speed or Config.TweenSpeed, 120, 315)
    local duration = math.max(dist / safeSpeed, 0.1)

    if activeTween then
        pcall(function() activeTween:Cancel() end)
    end

    -- Anti-gravity helper: holds player steady so server physics does not desync in air
    local bv = hrp:FindFirstChild("BF_AntiFall")
    if not bv then
        bv = Instance.new("BodyVelocity")
        bv.Name = "BF_AntiFall"
        bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        bv.Velocity = Vector3.zero
        bv.Parent = hrp
    end

    local tween = TweenService:Create(hrp, TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
        CFrame = cf,
    })
    activeTween = tween
    tween:Play()

    local finished = false
    local completedOk = false
    local conn
    conn = tween.Completed:Connect(function(state)
        finished = true
        completedOk = (state == Enum.PlaybackState.Completed)
        if conn then conn:Disconnect() end
    end)

    local char = Player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")

    while not finished do
        -- Anti-cheat bypass: maintain Swimming state and zero out velocity while flying in air
        if hrp and hrp.Parent then
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end
        if hum and hum.Health > 0 then
            hum:ChangeState(Enum.HumanoidStateType.Swimming)
        end

        if not mustFinish then
            if hasTargetItem() then
                pcall(function() tween:Cancel() end)
                break
            end
            if not farming then
                break
            end
        end
        if not hrp or not hrp.Parent then break end
        task.wait(0.05)
    end

    if activeTween == tween then
        activeTween = nil
    end

    local antiFall = hrp and hrp:FindFirstChild("BF_AntiFall")
    if antiFall then
        antiFall:Destroy()
    end
    if hrp and hrp.Parent then
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end
    setNoclip(false)
    return finished and completedOk and (mustFinish or farming)
end

local function travelToCF(cf)
    local hrp = getHRP()
    if not hrp or not cf then return false end
    local dist = (hrp.Position - cf.Position).Magnitude
    if dist < 4 then return true end

    if dist > Config.LongDistance then
        updateStatus("Traveling far: " .. math.floor(dist) .. " studs")
        local speed = math.clamp(Config.TweenSpeed, 200, Config.FarTravelSpeed)
        tweenTo(cf, speed, true)
        task.wait(0.15)
        return farming
    end

    return tweenTo(cf)
end

local function teleportToCF(cf)
    local hrp = getHRP()
    if not hrp or not cf then return false end
    local startPos = hrp.Position
    local destPos = cf.Position
    if (startPos - destPos).Magnitude < 5 then return true end

    setProbeAnchor(false)
    updateStatus("Teleporting...")

    -- Smart altitude: safe height above ocean/obstacles (no excessive climb, smooth travel)
    local cruiseY = math.clamp(math.max(startPos.Y, destPos.Y) + 80, 120, 280)
    local ok = tweenTo(CFrame.new(startPos.X, cruiseY, startPos.Z), Config.TeleportSpeed, true)
    if ok then
        ok = tweenTo(CFrame.new(destPos.X, cruiseY, destPos.Z), Config.TeleportSpeed, true)
    end
    if ok then
        ok = tweenTo(cf, Config.TeleportSpeed, true)
    end
    return ok
end

local function openChest(chest)
    local hrp = getHRP()
    local part = getChestPart(chest)
    if hrp and part then
        pcall(function()
            if firetouchinterest then
                firetouchinterest(hrp, part, 0)
                firetouchinterest(part, hrp, 0)
                task.wait(0.05)
                firetouchinterest(hrp, part, 1)
                firetouchinterest(part, hrp, 1)
            end
        end)
    end
    pcall(function()
        for _, d in ipairs(chest:GetDescendants()) do
            if d:IsA("ClickDetector") then
                pcall(function() fireclickdetector(d) end)
            elseif d:IsA("ProximityPrompt") then
                pcall(function() fireproximityprompt(d) end)
            end
        end
    end)
    chestsCollected = chestsCollected + 1
    task.wait(Config.ChestOpenWait)
end

local function refreshIslandAnchors()
    islandAnchors = {}
    local sea = currentSea()
    local hrp = getHRP()

    -- Pehle current sea ke known island routes use karo (saare islands cover hote hain)
    if sea and IslandRoutes[sea] then
        for _, a in ipairs(IslandRoutes[sea]) do
            table.insert(islandAnchors, { Name = a.Name, CFrame = a.CFrame })
        end
    end

    -- _WorldOrigin.Locations se sirf wo anchors add karo jo known islands se door hain
    local locations = Workspace:FindFirstChild("_WorldOrigin") and Workspace._WorldOrigin:FindFirstChild("Locations")
    if locations then
        for _, child in ipairs(locations:GetChildren()) do
            local cf = nil
            if child:IsA("BasePart") then
                cf = child.CFrame
            elseif child:IsA("Model") then
                local ok, piv = pcall(function() return child:GetPivot() end)
                if ok then cf = piv end
            else
                for _, d in ipairs(child:GetDescendants()) do
                    if d:IsA("Model") then
                        local ok, piv = pcall(function() return d:GetPivot() end)
                        if ok and piv then
                            cf = piv
                            break
                        end
                    end
                end
                if not cf then
                    for _, d in ipairs(child:GetDescendants()) do
                        if d:IsA("BasePart") then
                            cf = d.CFrame
                            break
                        end
                    end
                end
            end
            if cf then
                local isFar = true
                for _, ex in ipairs(islandAnchors) do
                    if (cf.Position - ex.CFrame.Position).Magnitude < Config.AnchorMergeDistance then
                        isFar = false
                        break
                    end
                end
                if isFar then
                    table.insert(islandAnchors, { Name = child.Name, CFrame = cf })
                end
            end
        end
    end

    if hrp and #islandAnchors > 0 then
        table.sort(islandAnchors, function(a, b)
            return (hrp.Position - a.CFrame.Position).Magnitude < (hrp.Position - b.CFrame.Position).Magnitude
        end)
    end

    islandIndex = 1
    probeIndex = 1
    islandTourDone = false
end

local function getNextProbe()
    if #islandAnchors == 0 then
        refreshIslandAnchors()
    end
    if #islandAnchors == 0 then
        return nil
    end

    local island = islandAnchors[islandIndex]
    local off = ProbeOffsets[probeIndex]
    local label = island.Name .. " probe " .. probeIndex

    probeIndex += 1
    if probeIndex > #ProbeOffsets then
        probeIndex = 1
        islandIndex += 1
        if islandIndex > #islandAnchors then
            islandIndex = 1
            islandTourDone = true
        end
    end

    return CFrame.new(island.CFrame.Position + Vector3.new(off.X, 35, off.Z)), label
end

local function chestFarmLoop()
    refreshIslandAnchors()
    while farming do
        local item = hasTargetItem()
        if item then
            stopFarmForItem(item)
            break
        end

        local chest = getNearestChest()
        if chest then
            local cf = getChestCFrame(chest)
            if cf then
                updateStatus("Chest: " .. chest.Name)
                -- 1 hi baar try: mark visited immediately taaki dobara jump/retry na kare
                markChestVisited(chest)
                setProbeAnchor(false)
                travelToCF(cf)

                if hasTargetItem() then
                    local got = hasTargetItem()
                    stopFarmForItem(got)
                    break
                end

                openChest(chest)
                task.wait(Config.AfterChestWait)
            else
                markChestVisited(chest)
            end
        else
            if islandTourDone then
                updateStatus("Chests tour done - checking probes...")
                visitedChests = {}
                visitedPositions = {}
                islandTourDone = false
                task.wait(1.5)
            end

            local probeCF, probeName = getNextProbe()
            if probeCF then
                updateStatus("Checking: " .. probeName)
                tweenTo(probeCF, Config.ProbeSpeed, true)
                setProbeAnchor(true)
                task.wait(Config.IslandCheckWait)
            else
                updateStatus("Tour done - server hopping...")
                task.wait(1)
                serverHop()
                break
            end
        end
        task.wait(0.05)
    end
end

--================ TELEPORT HELPERS ================--
function warpTo(cf)
    local hrp = getHRP()
    if hrp and cf then
        hrp.CFrame = cf
    end
end

local function findLocationCF(names)
    local origin = Workspace:FindFirstChild("_WorldOrigin")
    local locations = origin and origin:FindFirstChild("Locations")
    if not locations then return nil end
    for _, candidate in ipairs(names) do
        for _, child in ipairs(locations:GetChildren()) do
            if child.Name:lower():find(candidate:lower()) then
                if child:IsA("BasePart") then
                    return CFrame.new(child.CFrame.Position + Vector3.new(0, 10, 0))
                elseif child:IsA("Model") then
                    local ok, piv = pcall(function() return child:GetPivot() end)
                    if ok and piv then return CFrame.new(piv.Position + Vector3.new(0, 10, 0)) end
                end
            end
        end
    end
    return nil
end

local function travelToSea(sea)
    local remoteName = TravelRemote[sea]
    if not remoteName then return end
    pcall(function()
        ReplicatedStorage.Remotes.CommF_:InvokeServer(remoteName)
    end)
    task.wait(2.5)
end

local function teleportDarkArena()
    stopFarmForTeleport()
    updateStatus("Teleporting to Dark Arena...")
    if currentSea() ~= 2 then
        travelToSea(2)
        if currentSea() ~= 2 then
            updateStatus("Could not travel to Sea 2")
            return
        end
    end
    local cf = findLocationCF({ "Dark Area", "Dark Arena", "DarkArea" }) or DarkArenaCF
    teleportToCF(cf)
    notify("Teleported to Dark Arena")
end

local function teleportCastleOnSea()
    stopFarmForTeleport()
    updateStatus("Teleporting to Castle on the Sea...")
    if currentSea() ~= 3 then
        travelToSea(3)
        if currentSea() ~= 3 then
            updateStatus("Could not travel to Sea 3")
            return
        end
    end
    local cf = findLocationCF({ "Castle on the Sea", "Castle On The Sea", "Sea Castle", "CastleOnTheSea" }) or CastleOnSeaCF
    teleportToCF(cf)
    notify("Teleported to Castle on the Sea")
end

function nearestSafeZoneCF()
    local sea = currentSea()
    local zones = sea and SafeZones[sea]
    local hrp = getHRP()
    if not zones or not hrp then return nil end
    local best, bestDist = nil, math.huge
    for _, zone in ipairs(zones) do
        local dist = (hrp.Position - zone.CFrame.Position).Magnitude
        if dist < bestDist then
            bestDist = dist
            best = zone
        end
    end
    return best
end

local function teleportSafeZone()
    stopFarmForTeleport()
    local zone = nearestSafeZoneCF()
    if zone then
        teleportToCF(CFrame.new(zone.CFrame.Position + Vector3.new(0, 8, 0)))
        notify("Safe zone: " .. zone.Name)
    else
        notify("No safe zone found for this sea")
    end
end

--================ SERVER HOP CONFIG & HELPERS ================--
local HOP_MARKER_FILE = "bf_hop_marker.txt"
local HOP_MARKER_MAX_AGE = 900 -- marker 15 min se purana ho toh ignore (stale hop na chale)

local function getServerUptimeSeconds()
    local ok, t = pcall(function() return Workspace.DistributedGameTime end)
    if ok and type(t) == "number" then return t end
    return 0
end

local function formatUptime(seconds)
    seconds = math.floor(seconds)
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    if h > 0 then
        return string.format("%dh %dm %ds", h, m, s)
    elseif m > 0 then
        return string.format("%dm %ds", m, s)
    end
    return string.format("%ds", s)
end

-- Naye server pe character load hone ka wait karta hai (restricted area se bachne ke liye)
local function waitForCharacter(timeout)
    local elapsed = 0
    while elapsed < (timeout or 20) do
        if game:IsLoaded() and getHRP() then
            return true
        end
        task.wait(0.5)
        elapsed += 0.5
    end
    return game:IsLoaded() and getHRP() ~= nil
end

--================ SERVER AGE ESTIMATE ================--
-- Roblox client ko true server uptime nahi deta (DistributedGameTime = join time).
-- Isliye best estimate: JobId first-seen (persisted) + replicated start-time scan + join time.
local SERVER_SEEN_FILE = "bf_server_firstseen.txt"
local serverSeenCache = nil

local function loadServerSeen()
    if serverSeenCache then return serverSeenCache end
    serverSeenCache = {}
    pcall(function()
        if readfile and isfile and isfile(SERVER_SEEN_FILE) then
            for line in tostring(readfile(SERVER_SEEN_FILE)):gmatch("[^\r\n]+") do
                local id, ts = line:match("([^|]+)|(%d+)")
                if id and ts then
                    serverSeenCache[id] = tonumber(ts)
                end
            end
        end
    end)
    return serverSeenCache
end

local function recordServerSeen()
    local seen = loadServerSeen()
    local jobId = game.JobId
    if jobId == "" or seen[jobId] then return end
    seen[jobId] = os.time()
    pcall(function()
        if writefile then
            local lines = {}
            for id, ts in pairs(seen) do
                table.insert(lines, id .. "|" .. tostring(ts))
            end
            if #lines > 300 then
                table.sort(lines, function(a, b)
                    return tonumber(a:match("|(%d+)$")) > tonumber(b:match("|(%d+)$"))
                end)
                local trimmed = {}
                for i = 1, 300 do trimmed[i] = lines[i] end
                lines = trimmed
            end
            writefile(SERVER_SEEN_FILE, table.concat(lines, "\n"))
        end
    end)
end

local replicatedStartCache = nil
local function getReplicatedServerStart()
    if replicatedStartCache ~= nil then return replicatedStartCache end
    replicatedStartCache = false
    local now = os.time()
    local function plausible(v)
        return type(v) == "number" and v > 1.6e9 and v <= now + 60
            and (now - v) > 0 and (now - v) < 45 * 86400
    end
    local function checkAttrs(inst)
        local ok, attrs = pcall(function() return inst:GetAttributes() end)
        if ok and type(attrs) == "table" then
            for k, v in pairs(attrs) do
                local kl = tostring(k):lower()
                if plausible(v) and (kl:find("start") or kl:find("time") or kl:find("age") or kl:find("creat") or kl:find("boot") or kl:find("launch")) then
                    return v
                end
            end
        end
        return nil
    end
    local function checkValue(inst)
        if inst:IsA("NumberValue") or inst:IsA("IntValue") then
            local nl = inst.Name:lower()
            if plausible(inst.Value) and (nl:find("start") or nl:find("time") or nl:find("age") or nl:find("creat") or nl:find("boot") or nl:find("launch")) then
                return inst.Value
            end
        end
        return nil
    end
    local roots = { game, Workspace, ReplicatedStorage }
    local scanned = 0
    for _, root in ipairs(roots) do
        local s = checkAttrs(root)
        if s then replicatedStartCache = s return s end
        for _, child in ipairs(root:GetChildren()) do
            scanned += 1
            if scanned > 4000 then break end
            local v = checkAttrs(child) or checkValue(child)
            if v then replicatedStartCache = v return v end
        end
        if scanned > 4000 then break end
    end
    return false
end

local function getEstimatedServerAge()
    recordServerSeen()
    local best = getServerUptimeSeconds() -- join time (lower bound)
    local seen = loadServerSeen()
    local firstSeen = seen[game.JobId]
    if firstSeen then
        best = math.max(best, os.time() - firstSeen)
    end
    local rsStart = getReplicatedServerStart()
    if rsStart then
        best = math.max(best, os.time() - rsStart)
    end
    return best
end

local pendingHopCount = 0

-- Marker format: timestamp|farmFlag|hopCount|mode ("a" = auto hop, koi bhi public server)
local function writeHopMarker(farmFlag, mode)
    pcall(function()
        if writefile then
            writefile(HOP_MARKER_FILE, tostring(os.time()) .. "|" .. (farmFlag and "1" or "0") .. "|" .. tostring(pendingHopCount) .. "|" .. (mode or "a"))
        end
    end)
    pendingHopCount = 0
end

local function clearHopMarker()
    pcall(function()
        if delfile and isfile and isfile(HOP_MARKER_FILE) then
            delfile(HOP_MARKER_FILE)
        elseif writefile then
            writefile(HOP_MARKER_FILE, "")
        end
        if delfile and isfile and isfile("bf_4h_server_hop.txt") then
            delfile("bf_4h_server_hop.txt")
        end
    end)
end

local function startChestFarm()
    farming = true
    visitedChests = {}
    visitedPositions = {}
    chestAttempts = {}
    islandTourDone = false
    islandIndex = 1
    probeIndex = 1
    if farmButton then
        farmButton.Text = "Auto Chest Farm: ON"
        farmButton.BackgroundColor3 = Color3.fromRGB(60, 200, 90)
    end
    updateStatus("Chest farm started")
    task.spawn(chestFarmLoop)
end

--================ SERVER HOP (FAST & RELIABLE - GUARANTEED) ================--
local HOP_SETTINGS = {
    MAX_RETRIES       = 10,                  -- Kitni baar retry kare agar fail ho
    MIN_PLAYERS       = 1,                   -- Server mein minimum kitne players ho
    MAX_PLAYERS       = 20,                  -- Server mein maximum kitne players ho (full se bachne ke liye)
    HOP_DELAY         = 1,                   -- Har hop attempt ke beech delay (seconds)
    SORT_BY           = "least_players",     -- "least_players" (best for unlooted chests) ya "random"
    EXCLUDE_CURRENT   = true,                -- Current server skip kare
}

local VISITED_SERVERS_FILE = "bf_visited_servers.txt"
local visitedServers = {}

local function loadVisitedServers()
    pcall(function()
        if readfile and isfile and isfile(VISITED_SERVERS_FILE) then
            for line in tostring(readfile(VISITED_SERVERS_FILE)):gmatch("[^\r\n]+") do
                local id, ts = line:match("([^|]+)|?(%d*)")
                if id and id ~= "" then
                    local t = tonumber(ts) or 0
                    if os.time() - t < 1200 then
                        visitedServers[id] = true
                    end
                end
            end
        end
    end)
    visitedServers[game.JobId] = true
end

local function recordVisitedServer(jobId)
    visitedServers[jobId] = true
    pcall(function()
        if writefile then
            local lines = {}
            for id, _ in pairs(visitedServers) do
                table.insert(lines, id .. "|" .. tostring(os.time()))
            end
            writefile(VISITED_SERVERS_FILE, table.concat(lines, "\n"))
        end
    end)
end

-- Server list fetcher with multi-proxy and pagination (from user's hopping code)
local function getServers()
    local servers = {}
    local cursor = ""
    local placeId = getTargetPlaceId() or game.PlaceId
    
    -- Try direct games.roblox.com first, then roproxy fallback
    local baseUrl = "https://games.roblox.com/v1/games/" .. tostring(placeId) .. "/servers/Public?sortOrder=Asc&limit=100"
    local proxyUrl = "https://games.roproxy.com/v1/games/" .. tostring(placeId) .. "/servers/Public?sortOrder=Asc&limit=100"

    local attempts = 0
    while attempts < 5 do
        attempts = attempts + 1
        local cursorParam = (cursor and cursor ~= "") and ("&cursor=" .. cursor) or ""
        local reqUrls = { baseUrl .. cursorParam, proxyUrl .. cursorParam }
        local pageData = nil

        for _, reqUrl in ipairs(reqUrls) do
            local ok, response = pcall(function()
                if syn and syn.request then
                    return syn.request({ Url = reqUrl, Method = "GET" })
                elseif http and http.request then
                    return http.request({ Url = reqUrl, Method = "GET" })
                elseif request then
                    return request({ Url = reqUrl, Method = "GET" })
                elseif http_request then
                    return http_request({ Url = reqUrl, Method = "GET" })
                else
                    return { Body = game:HttpGet(reqUrl) }
                end
            end)

            if ok and response then
                local body = response.Body or response.body or response
                local decodeOk, decoded = pcall(function() return HttpService:JSONDecode(body) end)
                if decodeOk and decoded and decoded.data then
                    pageData = decoded
                    break
                end
            end
        end

        if pageData and pageData.data then
            for _, server in ipairs(pageData.data) do
                local sPlaying = tonumber(server.playing) or 0
                local sMax = tonumber(server.maxPlayers) or 12
                local sId = tostring(server.id)

                -- Skip full servers, apply player count filter
                if sPlaying < sMax
                   and sPlaying >= HOP_SETTINGS.MIN_PLAYERS
                   and sPlaying <= HOP_SETTINGS.MAX_PLAYERS
                   and sId ~= "" then

                    local isCurrent = (HOP_SETTINGS.EXCLUDE_CURRENT and sId == game.JobId)
                    local isVisited = visitedServers[sId]

                    if not isCurrent and not isVisited then
                        table.insert(servers, {
                            id         = sId,
                            playing    = sPlaying,
                            maxPlayers = sMax,
                            ping       = server.ping or 0,
                            fps        = server.fps or 0,
                        })
                    end
                end
            end

            cursor = pageData.nextPageCursor
            if not cursor or cursor == "" or #servers >= 20 then
                break
            end
        else
            task.wait(0.3)
        end
    end

    return servers, placeId
end

-- Sort servers based on setting (least_players preferred for chest farming)
local function sortServers(servers)
    if HOP_SETTINGS.SORT_BY == "least_players" then
        table.sort(servers, function(a, b)
            return a.playing < b.playing
        end)
    elseif HOP_SETTINGS.SORT_BY == "most_players" then
        table.sort(servers, function(a, b)
            return a.playing > b.playing
        end)
    elseif HOP_SETTINGS.SORT_BY == "random" then
        for i = #servers, 2, -1 do
            local j = math.random(1, i)
            servers[i], servers[j] = servers[j], servers[i]
        end
    end
    return servers
end

-- Teleport to server with 3 retry attempts per server
local function teleportToServer(targetPlace, server)
    local success = false
    local retries = 0

    while not success and retries < 3 do
        retries = retries + 1

        local ok, err = pcall(function()
            TeleportService:TeleportToPlaceInstance(
                targetPlace,
                server.id,
                Player
            )
        end)

        if ok then
            success = true
            updateStatus(string.format("Teleporting! Server: %s... | %d/%d", string.sub(server.id, 1, 8), server.playing, server.maxPlayers))
            notify(string.format("Teleporting to %s... (%d/%d)", string.sub(server.id, 1, 8), server.playing, server.maxPlayers))
        else
            warn("[SERVER HOP] Teleport failed (try " .. retries .. "): " .. tostring(err))
            task.wait(1)
        end
    end

    return success
end

local hopAttempts = 0
local isHoppingActive = false
local isAttemptPending = false
local autoHopDone = false

local function scheduleHopRetry(delaySeconds, reason)
    if not isHoppingActive then return end
    if isAttemptPending then return end
    isAttemptPending = true

    if hopAttempts >= HOP_SETTINGS.MAX_RETRIES then
        isHoppingActive = false
        isAttemptPending = false
        hopAttempts = 0
        updateStatus("Hop stopped after " .. HOP_SETTINGS.MAX_RETRIES .. " tries - staying in server")
        notify("Server hop stopped - will retry next cycle")
        if autoHopButton then
            autoHopButton.Text = "Auto Hop (90s): OFF"
            autoHopButton.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
        end
        return
    end

    updateStatus((reason or "Retrying hop") .. " in " .. tostring(delaySeconds) .. "s (" .. hopAttempts .. "/" .. HOP_SETTINGS.MAX_RETRIES .. ")...")
    task.delay(delaySeconds, function()
        isAttemptPending = false
        if isHoppingActive then
            executeHopAttempt()
        end
    end)
end

function executeHopAttempt()
    if not isHoppingActive then return end

    if hopAttempts >= HOP_SETTINGS.MAX_RETRIES then
        isHoppingActive = false
        hopAttempts = 0
        updateStatus("Hop stopped after " .. HOP_SETTINGS.MAX_RETRIES .. " tries")
        notify("Server hop stopped - staying in server")
        if autoHopButton then
            autoHopButton.Text = "Auto Hop (90s): OFF"
            autoHopButton.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
        end
        return
    end

    hopAttempts = hopAttempts + 1
    updateStatus(string.format("Searching servers... (%d/%d)", hopAttempts, HOP_SETTINGS.MAX_RETRIES))

    writeHopMarker(farming, "a")

    -- Queue script for auto execution upon joining new server
    pcall(function()
        local qot = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
        if qot then
            qot([[
                pcall(function()
                    if readfile and isfile and isfile("BloxFruits_AutoChest.lua") then
                        loadstring(readfile("BloxFruits_AutoChest.lua"))()
                    else
                        loadstring(game:HttpGet("https://raw.githubusercontent.com/vayuhub/vayuhub/main/BloxFruits_AutoChest.lua"))()
                    end
                end)
            ]])
        end
    end)

    loadVisitedServers()
    local servers, targetPlace = getServers()

    -- If all servers visited in last 20m, reset cache and retry
    if #servers == 0 then
        visitedServers = { [game.JobId] = true }
        pcall(function()
            if writefile then
                writefile(VISITED_SERVERS_FILE, game.JobId .. "|" .. tostring(os.time()))
            end
        end)
        servers, targetPlace = getServers()
    end

    if servers and #servers > 0 then
        servers = sortServers(servers)
        updateStatus(string.format("Found %d servers! Trying best...", #servers))

        local hopped = false
        for i, server in ipairs(servers) do
            if i > 5 then break end -- try top 5 best candidate servers
            recordVisitedServer(server.id)
            updateStatus(string.format("Attempting %d/%d (Players: %d)...", i, math.min(#servers, 5), server.playing))

            local success = teleportToServer(targetPlace, server)
            if success then
                hopped = true
                -- Watchdog check: wait up to 8s; if still in same server, retry
                local oldJob = game.JobId
                task.delay(8, function()
                    if isHoppingActive and game.JobId == oldJob and getHRP() then
                        scheduleHopRetry(Config.HopRetryDelay, "Server full/timeout")
                    end
                end)
                break
            end
            task.wait(HOP_SETTINGS.HOP_DELAY)
        end

        -- If specific servers failed, direct matchmaking fallback
        if not hopped then
            updateStatus("Servers busy - direct matchmaking hop...")
            local ok, err = pcall(function()
                TeleportService:Teleport(targetPlace, Player)
            end)
            if not ok then
                scheduleHopRetry(Config.HopRetryDelay, "Matchmaking retry")
            end
        end
    else
        -- GUARANTEED FALLBACK: Direct matchmaking teleport
        updateStatus("Connecting open server via matchmaking...")
        local ok, err = pcall(function()
            TeleportService:Teleport(targetPlace or game.PlaceId, Player)
        end)
        if not ok then
            warn("[SERVER HOP] Matchmaking teleport error: " .. tostring(err))
            scheduleHopRetry(Config.HopRetryDelay, "Matchmaking retry")
        end
    end
end

function serverHop()
    if isHoppingActive then return end
    isHoppingActive = true
    hopAttempts = 0

    farming = false
    if activeTween then
        pcall(function() activeTween:Cancel() end)
        activeTween = nil
    end
    setNoclip(false)
    setProbeAnchor(false)
    if farmButton then
        farmButton.Text = "Auto Chest Farm: OFF"
        farmButton.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
    end

    executeHopAttempt()
end

-- TeleportInitFailed hook (handles any rejected teleport and retries via scheduleHopRetry)
pcall(function()
    TeleportService.TeleportInitFailed:Connect(function(player, teleportResult, errorMessage)
        if player == Player and isHoppingActive then
            warn("[ServerHop] TeleportInitFailed (" .. tostring(teleportResult) .. "): " .. tostring(errorMessage))
            -- Clear Roblox error prompt if open
            pcall(function()
                game:GetService("GuiService"):ClearError()
            end)
            scheduleHopRetry(Config.HopRetryDelay, "Server busy/closed - trying next")
        end
    end)
end)

-- Anti-773 / Error Prompt Auto-Dismiss & Recovery
local function handlePromptOverlay(overlay)
    if not overlay then return end

    local function dismissPrompt(prompt)
        if not prompt or not isHoppingActive then return end
        local name = tostring(prompt.Name):lower()
        if name:find("error") or name:find("prompt") then
            task.wait(0.2)
            pcall(function()
                game:GetService("GuiService"):ClearError()
            end)
            pcall(function()
                prompt.Visible = false
                prompt:Destroy()
            end)
            updateStatus("Roblox prompt cleared - trying next server...")
            scheduleHopRetry(Config.HopRetryDelay, "Prompt cleared")
        end
    end

    overlay.ChildAdded:Connect(function(child)
        dismissPrompt(child)
    end)

    for _, child in ipairs(overlay:GetChildren()) do
        dismissPrompt(child)
    end
end

pcall(function()
    local rpg = CoreGui:FindFirstChild("RobloxPromptGui")
    if rpg then
        local overlay = rpg:FindFirstChild("promptOverlay")
        if overlay then
            handlePromptOverlay(overlay)
        else
            rpg.ChildAdded:Connect(function(child)
                if child.Name == "promptOverlay" then
                    handlePromptOverlay(child)
                end
            end)
        end
    else
        task.spawn(function()
            local gui = CoreGui:WaitForChild("RobloxPromptGui", 10)
            if gui then
                local overlay = gui:WaitForChild("promptOverlay", 10)
                if overlay then
                    handlePromptOverlay(overlay)
                end
            end
        end)
    end
end)

--================ AUTO SERVER HOP (1x hop after 90 seconds) ================--
local autoHopEnabled = true
local autoHopButton = nil
local updateAutoHopRow = nil

local function updateAutoHopButton()
    if autoHopButton then
        if not autoHopEnabled then
            autoHopButton.Text = "Auto Hop (90s): OFF"
            autoHopButton.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
            if updateAutoHopRow then updateAutoHopRow("OFF") end
        else
            autoHopButton.Text = "Auto Hop (90s): ON"
            autoHopButton.BackgroundColor3 = Color3.fromRGB(60, 200, 90)
            if updateAutoHopRow then updateAutoHopRow("ON") end
        end
    end
end

local function autoHopLoop()
    local elapsed = 0
    while elapsed < Config.AutoHopDelay do
        task.wait(1)
        if autoHopEnabled and not isHoppingActive then
            elapsed += 1
            local left = Config.AutoHopDelay - elapsed
            if autoHopButton then
                autoHopButton.Text = "Auto Hop: " .. left .. "s"
                autoHopButton.BackgroundColor3 = Color3.fromRGB(60, 200, 90)
            end
            if updateAutoHopRow then
                updateAutoHopRow(tostring(left) .. "s")
            end
        end
    end

    if autoHopEnabled and not autoHopDone and not isHoppingActive then
        autoHopDone = true
        if autoHopButton then
            autoHopButton.Text = "Auto Hop: Hopping..."
            autoHopButton.BackgroundColor3 = Color3.fromRGB(200, 140, 40)
        end
        if updateAutoHopRow then updateAutoHopRow("Hopping...") end
        notify("90s reached - hopping to new server...")
        serverHop()
    end
end

--================ POST-HOP LANDING CHECK ================--
local function checkServerHopMarker()
    local data
    pcall(function()
        if readfile and isfile and isfile(HOP_MARKER_FILE) then
            data = readfile(HOP_MARKER_FILE)
        end
    end)
    if not data or data == "" then return end

    local parts = {}
    for part in tostring(data):gmatch("[^|]+") do
        table.insert(parts, part)
    end
    local ts = tonumber(parts[1])
    local farmFlag = parts[2]
    if not ts or (os.time() - ts) > HOP_MARKER_MAX_AGE then
        clearHopMarker()
        return
    end

    clearHopMarker()
    task.spawn(function()
        if not waitForCharacter(25) then
            updateStatus("Character loading...")
        end
        task.wait(1.5)

        local zone = nearestSafeZoneCF()
        if zone and getHRP() then
            warpTo(zone.CFrame + Vector3.new(0, 8, 0))
            task.wait(0.8)
        end

        notify("Joined new server")
        updateStatus("Server joined - 90s timer started")

        if farmFlag == "1" then
            task.delay(4, function()
                if waitForCharacter(10) then
                    startChestFarm()
                end
            end)
        end
    end)
end

--================ FIST OF DARKNESS / SECRET LAB ================--
local function findLabTarget()
    local map = Workspace:FindFirstChild("Map") or Workspace
    local keywords = { "secret", "order", "microchip", "core", "fist", "darkness", "cyborg", "pod", "tube" }
    local hrp = getHRP()
    local basePos = hrp and hrp.Position or Vector3.new()
    local best, bestName, bestDist = nil, nil, math.huge

    for _, d in ipairs(map:GetDescendants()) do
        if d:IsA("BasePart") or d:IsA("Model") then
            local n = d.Name:lower()
            local match = false
            for _, k in ipairs(keywords) do
                if n:find(k) then match = true break end
            end
            if match then
                local cf = nil
                if d:IsA("BasePart") then
                    cf = d.CFrame
                else
                    local ok, piv = pcall(function() return d:GetPivot() end)
                    if ok then cf = piv end
                end
                if cf then
                    local dist = (basePos - cf.Position).Magnitude
                    if dist < bestDist then
                        bestDist = dist
                        best = cf
                        bestName = d:GetFullName()
                    end
                end
            end
        end
    end
    return best, bestName
end

local function findLabButton(centerCF)
    local map = Workspace:FindFirstChild("Map") or Workspace
    local radius = 90
    local keywords = { "button", "start", "raid", "order", "pod", "tube", "chamber", "green" }

    for _, d in ipairs(map:GetDescendants()) do
        local isDetector = d:IsA("ClickDetector")
        local isPrompt = d:IsA("ProximityPrompt")
        if isDetector or isPrompt then
            local part = d.Parent
            if part and not part:IsA("BasePart") then
                part = part.Parent
            end
            if part and part:IsA("BasePart") and centerCF and (part.Position - centerCF.Position).Magnitude <= radius then
                local path = d:GetFullName():lower()
                local match = true
                for _, k in ipairs(keywords) do
                    if path:find(k) then match = true break end
                end
                if match or isDetector then
                    return d, part
                end
            end
        end
    end
    return nil, nil
end

local function insertFistOfDarkness()
    stopFarmForTeleport()
    updateStatus("Fist of Darkness lab...")
    if currentSea() ~= 2 then
        travelToSea(2)
        if currentSea() ~= 2 then
            notify("Sea 2 required for Secret Laboratory")
            return
        end
    end

    if not hasSpecificItem("Fist of Darkness") then
        notify("Fist of Darkness inventory mein nahi hai")
        return
    end

    -- Secret Laboratory dhundo (runtime object search)
    local labCF, labName = findLabTarget()
    if not labCF then
        local hc = findLocationCF({ "Hot and Cold", "HotAndCold", "Secret Laboratory" }) or HotAndColdCF
        warpTo(hc + Vector3.new(0, 60, 0))
        task.wait(1.2)
        labCF, labName = findLabTarget()
    end

    if not labCF then
        notify("Secret Laboratory nahi mila - Hot and Cold pe manually check karo")
        return
    end

    warpTo(labCF + Vector3.new(0, 5, 0))
    task.wait(0.4)

    local detector, part = findLabButton(labCF)
    if part then
        warpTo(part.CFrame + Vector3.new(0, 3, 0))
        task.wait(0.3)
    end

    -- Button dabane se pehle koi tool equipped na ho
    pcall(function()
        if Player.Character and Player.Character:FindFirstChildOfClass("Humanoid") then
            Player.Character.Humanoid:UnequipTools()
        end
    end)
    task.wait(0.2)

    if detector and detector:IsA("ClickDetector") then
        pcall(function() fireclickdetector(detector) end)
    elseif detector and detector:IsA("ProximityPrompt") then
        pcall(function() fireproximityprompt(detector) end)
    else
        notify("Lab button nahi mila - pod ke paas green button manually dabao")
        return
    end

    task.wait(1)
    if hasSpecificItem("Fist of Darkness") then
        notify("Fist abhi bhi hai - game message check karo")
    else
        notify("Fist processed! Ab Core Brain chahiye")
    end
end

--================ ACCOUNT INVENTORY & STATUS HELPERS ================--
local inventoryCache = nil
local lastInvTime = 0

local function getInventoryList()
    if inventoryCache and (os.time() - lastInvTime < 8) then
        return inventoryCache
    end
    pcall(function()
        local commF = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_")
        if commF then
            inventoryCache = commF:InvokeServer("getInventory")
            lastInvTime = os.time()
        end
    end)
    return inventoryCache or {}
end

local function checkAccountItem(name)
    -- Check backpack & character first
    for _, container in ipairs({ Player:FindFirstChild("Backpack"), Player.Character }) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item.Name:lower():find(name:lower(), 1, true) then
                    return true
                end
            end
        end
    end
    -- Check inventory remote cache
    local inv = getInventoryList()
    if type(inv) == "table" then
        for _, item in pairs(inv) do
            local itemName = (type(item) == "table" and (item.Name or item.name)) or tostring(item)
            if type(itemName) == "string" and itemName:lower():find(name:lower(), 1, true) then
                return true
            end
        end
    end
    return false
end

local function checkLeverStatus()
    local ok, res = pcall(function()
        local commF = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_")
        if commF then
            return commF:InvokeServer("CheckLever")
        end
    end)
    if ok and res then return true end
    local map = Workspace:FindFirstChild("Map")
    if map and map:FindFirstChild("Lever") then
        return true
    end
    return false
end

--================ GUI ================--
local function buildGUI()
    local playerGui = Player:FindFirstChild("PlayerGui") or Player:WaitForChild("PlayerGui")
    local oldMain = playerGui:FindFirstChild("VayuHubUI") or playerGui:FindFirstChild("GravityHubUI") or playerGui:FindFirstChild("BloxFruitModMenu")
    if oldMain then oldMain:Destroy() end

    -- CoreGui floating toggle button
    local toggleGuiName = "VayuHubToggle"
    local oldToggle = CoreGui:FindFirstChild(toggleGuiName) or playerGui:FindFirstChild(toggleGuiName)
    if oldToggle then oldToggle:Destroy() end

    local toggleGui = Instance.new("ScreenGui")
    toggleGui.Name = toggleGuiName
    toggleGui.ResetOnSpawn = false
    toggleGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local okParent = pcall(function() toggleGui.Parent = CoreGui end)
    if not okParent or not toggleGui.Parent then
        toggleGui.Parent = playerGui
    end

    local toggleFrame = Instance.new("Frame")
    toggleFrame.Name = "ToggleCircle"
    toggleFrame.Parent = toggleGui
    toggleFrame.AnchorPoint = Vector2.new(0, 0)
    toggleFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
    toggleFrame.BackgroundTransparency = 0.1
    toggleFrame.Position = UDim2.new(0, 20, 0.15, 0)
    toggleFrame.Size = UDim2.new(0, 50, 0, 50)
    toggleFrame.Active = true

    local toggleCorner = Instance.new("UICorner", toggleFrame)
    toggleCorner.CornerRadius = UDim.new(1, 0) -- Circle

    local toggleStroke = Instance.new("UIStroke", toggleFrame)
    toggleStroke.Color = Color3.fromRGB(170, 0, 255)
    toggleStroke.Thickness = 2

    local toggleImage = Instance.new("ImageLabel", toggleFrame)
    toggleImage.Name = "ToggleImage"
    toggleImage.AnchorPoint = Vector2.new(0.5, 0.5)
    toggleImage.Position = UDim2.new(0.5, 0, 0.5, 0)
    toggleImage.Size = UDim2.new(0, 36, 0, 36)
    toggleImage.BackgroundTransparency = 1
    toggleImage.Image = "rbxassetid://102593822572053"

    local toggleButton = Instance.new("TextButton", toggleFrame)
    toggleButton.Name = "ToggleButton"
    toggleButton.Size = UDim2.new(1, 0, 1, 0)
    toggleButton.BackgroundTransparency = 1
    toggleButton.Text = ""

    local tweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local fadeIn = TweenService:Create(toggleFrame, tweenInfo, { BackgroundTransparency = 0.35 })
    local fadeOut = TweenService:Create(toggleFrame, tweenInfo, { BackgroundTransparency = 0.1 })
    toggleButton.MouseEnter:Connect(function() fadeIn:Play() end)
    toggleButton.MouseLeave:Connect(function() fadeOut:Play() end)

    -- Dragging support for floating circle
    local tDragging = false
    local tDragStart, tStartPos
    toggleButton.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            tDragging = true
            tDragStart = input.Position
            tStartPos = toggleFrame.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if tDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - tDragStart
            toggleFrame.Position = UDim2.new(tStartPos.X.Scale, tStartPos.X.Offset + delta.X, tStartPos.Y.Scale, tStartPos.Y.Offset + delta.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            tDragging = false
        end
    end)

    -- Main Status Overlay UI
    local mainGui = Instance.new("ScreenGui")
    mainGui.Name = "VayuHubUI"
    mainGui.ResetOnSpawn = false
    mainGui.DisplayOrder = 999
    mainGui.Parent = playerGui

    local backdrop = Instance.new("Frame", mainGui)
    backdrop.Name = "Backdrop"
    backdrop.Size = UDim2.new(1, 0, 1, 0)
    backdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    backdrop.BackgroundTransparency = 0.55
    backdrop.ZIndex = 0
    backdrop.Visible = true

    local mainWindow = Instance.new("Frame", mainGui)
    mainWindow.Name = "MainWindow"
    mainWindow.Size = UDim2.new(0, 520, 0, 375)
    mainWindow.Position = UDim2.new(0.5, -260, 0.5, -187)
    mainWindow.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    mainWindow.BackgroundTransparency = 0.15
    mainWindow.BorderSizePixel = 0
    mainWindow.Active = true
    mainWindow.ZIndex = 1

    local windowCorner = Instance.new("UICorner", mainWindow)
    windowCorner.CornerRadius = UDim.new(0, 8)

    local windowStroke = Instance.new("UIStroke", mainWindow)
    windowStroke.Color = Color3.fromRGB(170, 0, 255)
    windowStroke.Thickness = 2

    local titleLabel = Instance.new("TextLabel", mainWindow)
    titleLabel.Size = UDim2.new(1, -70, 0, 36)
    titleLabel.Position = UDim2.new(0, 20, 0, 0)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = "VayuHub - Auto Collect Chest"
    titleLabel.TextColor3 = Color3.fromRGB(200, 150, 255)
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextSize = 16
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left

    local closeBtn = Instance.new("TextButton", mainWindow)
    closeBtn.Size = UDim2.new(0, 26, 0, 26)
    closeBtn.Position = UDim2.new(1, -36, 0, 5)
    closeBtn.BackgroundColor3 = Color3.fromRGB(50, 25, 35)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 120, 120)
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 13
    local closeCorner = Instance.new("UICorner", closeBtn)
    closeCorner.CornerRadius = UDim.new(0, 6)
    closeBtn.MouseButton1Click:Connect(function()
        mainWindow.Visible = false
        backdrop.Visible = false
    end)

    local divider = Instance.new("Frame", mainWindow)
    divider.Size = UDim2.new(1, -40, 0, 1)
    divider.Position = UDim2.new(0, 20, 0, 38)
    divider.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    divider.BackgroundTransparency = 0.3
    divider.BorderSizePixel = 0

    local contentFrame = Instance.new("Frame", mainWindow)
    contentFrame.Size = UDim2.new(1, -40, 0, 224)
    contentFrame.Position = UDim2.new(0, 20, 0, 44)
    contentFrame.BackgroundTransparency = 1

    -- Left: Account Stats
    local statsFrame = Instance.new("Frame", contentFrame)
    statsFrame.Size = UDim2.new(0.5, -8, 1, 0)
    statsFrame.Position = UDim2.new(0, 0, 0, 0)
    statsFrame.BackgroundTransparency = 1

    local statsHeader = Instance.new("TextLabel", statsFrame)
    statsHeader.Size = UDim2.new(1, 0, 0, 20)
    statsHeader.BackgroundTransparency = 1
    statsHeader.Text = "Account Stats"
    statsHeader.TextColor3 = Color3.fromRGB(200, 0, 255)
    statsHeader.Font = Enum.Font.GothamBold
    statsHeader.TextSize = 14
    statsHeader.TextXAlignment = Enum.TextXAlignment.Center

    local statsLayout = Instance.new("UIListLayout", statsFrame)
    statsLayout.Padding = UDim.new(0, 2)
    statsLayout.SortOrder = Enum.SortOrder.LayoutOrder

    -- Right: Account Items
    local itemsFrame = Instance.new("Frame", contentFrame)
    itemsFrame.Size = UDim2.new(0.5, -8, 1, 0)
    itemsFrame.Position = UDim2.new(0.5, 8, 0, 0)
    itemsFrame.BackgroundTransparency = 1

    local itemsHeader = Instance.new("TextLabel", itemsFrame)
    itemsHeader.Size = UDim2.new(1, 0, 0, 20)
    itemsHeader.BackgroundTransparency = 1
    itemsHeader.Text = "Account Items"
    itemsHeader.TextColor3 = Color3.fromRGB(200, 0, 255)
    itemsHeader.Font = Enum.Font.GothamBold
    itemsHeader.TextSize = 14
    itemsHeader.TextXAlignment = Enum.TextXAlignment.Center

    local itemsLayout = Instance.new("UIListLayout", itemsFrame)
    itemsLayout.Padding = UDim.new(0, 2)
    itemsLayout.SortOrder = Enum.SortOrder.LayoutOrder

    -- Row Builder
    local function addStatusRow(parent, labelName, value)
        local row = Instance.new("TextLabel", parent)
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, 0, 0, 18)
        row.Font = Enum.Font.Gotham
        row.TextSize = 12
        row.TextXAlignment = Enum.TextXAlignment.Left

        local function updateVal(newVal)
            row.Text = tostring(labelName) .. ": " .. tostring(newVal)
            if newVal == true or newVal == "true" or newVal == "ON" or newVal == "Owned" or newVal == "Unlocked" or newVal == "Yes" then
                row.TextColor3 = Color3.fromRGB(110, 255, 140)
            elseif newVal == false or newVal == "false" or newVal == "OFF" or newVal == "Not Owned" or newVal == "Locked" or newVal == "No" then
                row.TextColor3 = Color3.fromRGB(255, 110, 110)
            else
                row.TextColor3 = Color3.fromRGB(230, 230, 230)
            end
        end
        updateVal(value)
        return row, updateVal
    end

    -- Stats Rows
    local _, updateLevelRow = addStatusRow(statsFrame, "Level", "--")
    local _, updateBeliRow = addStatusRow(statsFrame, "Beli", "--")
    local _, updateFragRow = addStatusRow(statsFrame, "Fragments", "--")
    local _, updateSeaRow = addStatusRow(statsFrame, "Current Sea", "--")
    local _, updateUptimeRow = addStatusRow(statsFrame, "Server Age", "--")
    local _, updHopRow = addStatusRow(statsFrame, "Auto Hop Timer", "90s")
    updateAutoHopRow = updHopRow
    local _, updateChestsRow = addStatusRow(statsFrame, "Chests Claimed", 0)
    local statusRow, updateStatusTextRow = addStatusRow(statsFrame, "Status", "Ready")
    statusLabel = statusRow

    -- Items Rows
    local _, updateFarmItem = addStatusRow(itemsFrame, "Auto Farm Chest", false)
    local _, updateGodhuman = addStatusRow(itemsFrame, "GodHuman", false)
    local _, updateCDK = addStatusRow(itemsFrame, "Cursed Dual Katana", false)
    local _, updateValk = addStatusRow(itemsFrame, "Valkyrie Helm", false)
    local _, updateGuitar = addStatusRow(itemsFrame, "Skull Guitar", false)
    local _, updateFractal = addStatusRow(itemsFrame, "Mirror Fractal", false)
    local _, updateLever = addStatusRow(itemsFrame, "Pull Lever", false)
    local _, updateFOD = addStatusRow(itemsFrame, "Fist of Darkness", false)
    local _, updateChalice = addStatusRow(itemsFrame, "God's Chalice", false)

    -- Bottom Action Bar
    local actionsFrame = Instance.new("Frame", mainWindow)
    actionsFrame.Size = UDim2.new(1, -40, 0, 94)
    actionsFrame.Position = UDim2.new(0, 20, 0, 272)
    actionsFrame.BackgroundTransparency = 1

    local function makeButton(parent, text, pos, size, color, callback)
        local btn = Instance.new("TextButton", parent)
        btn.Position = pos
        btn.Size = size
        btn.BackgroundColor3 = color
        btn.Text = text
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 12
        local c = Instance.new("UICorner", btn)
        c.CornerRadius = UDim.new(0, 6)
        btn.MouseButton1Click:Connect(function()
            task.spawn(callback)
        end)
        return btn
    end

    -- Row 1: Farm Toggle & Auto Hop Toggle
    farmButton = makeButton(actionsFrame, "Auto Chest Farm: OFF", UDim2.new(0, 0, 0, 0), UDim2.new(0.5, -5, 0, 42), Color3.fromRGB(220, 60, 60), function()
        if farming then
            farming = false
            farmButton.Text = "Auto Chest Farm: OFF"
            farmButton.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
            updateFarmItem(false)
            updateStatus("Chest farm stopped")
            if activeTween then
                pcall(function() activeTween:Cancel() end)
                activeTween = nil
            end
            setProbeAnchor(false)
        else
            updateFarmItem(true)
            startChestFarm()
        end
    end)

    autoHopButton = makeButton(actionsFrame, "Auto Hop (90s): ON", UDim2.new(0.5, 5, 0, 0), UDim2.new(0.5, -5, 0, 42), Color3.fromRGB(60, 200, 90), function()
        autoHopEnabled = not autoHopEnabled
        updateAutoHopButton()
        updateStatus(autoHopEnabled and "Auto hop ON (after 90s)" or "Auto hop OFF")
    end)

    -- Row 2: 4 Action Buttons
    makeButton(actionsFrame, "Server Hop", UDim2.new(0, 0, 0, 48), UDim2.new(0.25, -4, 0, 36), Color3.fromRGB(200, 140, 40), serverHop)
    makeButton(actionsFrame, "Safe Zone", UDim2.new(0.25, 2, 0, 48), UDim2.new(0.25, -4, 0, 36), Color3.fromRGB(70, 140, 90), teleportSafeZone)
    makeButton(actionsFrame, "FOD Lab", UDim2.new(0.5, 2, 0, 48), UDim2.new(0.25, -4, 0, 36), Color3.fromRGB(140, 80, 160), insertFistOfDarkness)

    local targetPlace = getTargetPlaceId()
    local seaId = SeaByPlace[targetPlace] or SeaByPlace[game.PlaceId] or 1
    local destName = (seaId == 3 and "Castle Sea") or (seaId == 2 and "Dark Arena") or "Middle Town"
    local destCallback = (seaId == 3 and teleportCastleOnSea) or (seaId == 2 and teleportDarkArena) or teleportSafeZone

    makeButton(actionsFrame, destName, UDim2.new(0.75, 4, 0, 48), UDim2.new(0.25, -4, 0, 36), Color3.fromRGB(90, 90, 160), destCallback)

    -- Toggle visibility by button or LeftControl / RightControl
    local function toggleMenu()
        mainWindow.Visible = not mainWindow.Visible
        backdrop.Visible = mainWindow.Visible
    end
    toggleButton.MouseButton1Click:Connect(toggleMenu)

    UserInputService.InputBegan:Connect(function(input, gpe)
        if gpe then return end
        if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
            toggleMenu()
        end
    end)

    -- Drag support for main window
    local dragging = false
    local dragStart, startPos
    mainWindow.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = mainWindow.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            mainWindow.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    -- Live refresh loop for account stats & items
    task.spawn(function()
        while mainGui and mainGui.Parent do
            pcall(function()
                local d = Player:FindFirstChild("Data")
                if d and d:FindFirstChild("Level") then
                    updateLevelRow(tostring(d.Level.Value))
                end
                if d and d:FindFirstChild("Beli") then
                    local b = d.Beli.Value
                    updateBeliRow("$" .. tostring(b):reverse():gsub("%d%d%d", "%1,"):reverse():gsub("^,", ""))
                end
                if d and d:FindFirstChild("Fragments") then
                    updateFragRow("ƒ " .. tostring(d.Fragments.Value))
                end

                local s = getTargetPlaceId()
                local seaNum = SeaByPlace[s] or SeaByPlace[game.PlaceId] or 1
                updateSeaRow("Sea " .. tostring(seaNum))
                updateUptimeRow(formatUptime(getEstimatedServerAge()))
                updateChestsRow(chestsCollected)

                -- Update items
                updateFarmItem(farming)
                updateGodhuman(checkAccountItem("Godhuman") or checkAccountItem("God Human"))
                updateCDK(checkAccountItem("Cursed Dual Katana") or checkAccountItem("CDK"))
                updateValk(checkAccountItem("Valkyrie Helm") or checkAccountItem("Valkyrie Helmet"))
                updateGuitar(checkAccountItem("Soul Guitar") or checkAccountItem("Skull Guitar"))
                updateFractal(checkAccountItem("Mirror Fractal"))
                updateLever(checkLeverStatus())
                updateFOD(hasSpecificItem("Fist of Darkness"))
                updateChalice(hasSpecificItem("God's Chalice") or hasSpecificItem("Gods Chalice") or hasSpecificItem("HolyGrail") or hasSpecificItem("Holy Grail"))
            end)
            task.wait(2)
        end
    end)
end

--================ MANUAL MOVEMENT OVERRIDE ================--
-- User khud move kare (air travel etc.) toh active tween cancel + probe anchor hatado,
-- warna tween player ko wapas apne target ki taraf kheenchta rehta hai.
local function releaseMovementControl()
    if activeTween then
        pcall(function() activeTween:Cancel() end)
        activeTween = nil
    end
    setProbeAnchor(false)
end

UserInputService.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local kc = input.KeyCode
    if kc == Enum.KeyCode.W or kc == Enum.KeyCode.A or kc == Enum.KeyCode.S or kc == Enum.KeyCode.D
        or kc == Enum.KeyCode.Space or kc == Enum.KeyCode.LeftShift then
        releaseMovementControl()
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Thumbstick1 and input.Position.Magnitude > 0.35 then
        releaseMovementControl()
    end
end)

--================ CHARACTER ADDED & RESPAWN HOOK ================--
local function onCharacterAdded(char)
    autoSelectTeam()
    pcall(function()
        char:WaitForChild("HumanoidRootPart", 5)
    end)
    if farming then
        task.wait(0.5)
        setNoclip(true)
    end
end
Player.CharacterAdded:Connect(onCharacterAdded)

--================ BOOT ================--
buildGUI()
task.spawn(autoHopLoop)
checkServerHopMarker()

-- Startup Notifications & Prompt from Hint Script
task.spawn(function()
    pcall(function()
        if NotificationModule then
            NotificationModule.new("<Color=Cyan>Welcome To : VayuHub<Color=/>"):Display()
            task.wait(0.5)
            NotificationModule.new("<Color=Cyan>Script Auto Farm Chest Blox Fruit...!<Color=/>"):Display()
        end
    end)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "Yes Or No",
            Text = "U want reset Config?",
            Icon = "rbxassetid://102593822572053",
            Duration = 5,
            Button1 = "Yes",
            Button2 = "No"
        })
    end)
end)

updateStatus("Script loaded - press Auto Chest Farm")
notify("VayuHub Auto Chest loaded successfully!")
