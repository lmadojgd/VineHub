local genv = (getgenv and getgenv()) or _G
if genv.AeroHubUnload then pcall(genv.AeroHubUnload) end
if genv.VineHubUnload then pcall(genv.VineHubUnload) end

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService  = game:GetService("HttpService")
local Workspace    = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Mouse       = LocalPlayer:GetMouse()
local Camera      = Workspace.CurrentCamera

local HAS_DRAWING = (Drawing ~= nil and Drawing.new ~= nil)
local HAS_HOOKS   = (hookmetamethod ~= nil and getnamecallmethod ~= nil and checkcaller ~= nil)
local ncc         = newcclosure or function(f) return f end

local S = {
    farmPos = "Spin", farmCycleEvery = 4, farmSilent = true, farmCamLock = true, farmHitPart = "Head",
    farm = false, farmSmall = true, farmMedium = true, farmLarge = true, farmColossal = true, farmOther = true,
    farmMove = "Tween", farmTweenSpeed = 150, farmRadius = 60, farmAutoRadius = true, farmHeight = 0.8, farmSpin = 1.5,
    farmPriority = "Nearest", farmFire = "Activate", farmWeapon = "", farmReload = false, farmReloadEvery = 6,
    farmAbility = "None", farmAbilityEvery = 10, farmSafeHp = 35, farmNoclip = true, farmKills = true,
    farmMinHP = 5000, sizeSmall = 35, sizeMedium = 60, sizeLarge = 100,
    aimMode = "Hold key", alwaysFire = false, fireButton = false, vBoostAuto = false,
    charFly = false, charFlySpeed = 60, antiAfk = true, fullbright = false, noFog = false,
    crosshair = false, crossSize = 8, spectate = false, targetName = "",
    teamCheck = true,

    aimbot = false, aimKey = Enum.UserInputType.MouseButton2, aimPart = "Head",
    aimFov = 150, aimStrength = 0.35, aimPredict = 0, aimWall = true, showFov = true,
    silent = false, silentFov = 200, silentHit = 100,
    hitbox = false, hitSize = 8, hitTrans = 0.6,

    gunRate = false, fireDelay = 0.05, gunAuto = false, autoFire = false,
    rapidActivate = false, gcPatch = false,
    noRecoil = false, noSpread = false, infAmmo = false, instReload = false,

    esp = false, espBox = true, espName = true, espHealth = true, espDist = true,
    espTracer = false, chams = false, espMaxDist = 1500,

    vBoost = false, vBoostKey = Enum.KeyCode.LeftShift, vBoostAccel = 120, vBoostMax = 200,
    vTune = false, vSpeedMul = 2, vTorqueMul = 2, vTurnMul = 1.5,
    vBrake = false, vBrakeKey = Enum.KeyCode.B,
    vFlip = false, vFuel = false,
    vFly = false, vFlySpeed = 120,

    walk = false, walkSpeed = 32, jump = false, jumpPower = 80,
    infJump = false, noclip = false, fovOn = false, fov = 90,

    bossEsp = false, bossChams = false, targetBoss = false, bossOnly = false,
    mimicLoop = false, mimicDelay = 5, mimicKey = Enum.KeyCode.M, sirenAlert = false,

    fireMult = false, fireMultValue = 2,
    theme = "Midnight", uiScale = 1, uiTrans = 0,
}

local GAME = {
    PlaceId = 100439867534934,
    BossNamePatterns = { "siren" },
    MimicPatterns = { "mimic", "sound", "audio", "voice", "roar", "scream" },
}

local Connections, refreshers, warned = {}, {}, {}
local Unloaded = false

local function bind(signal, fn)
    local c = signal:Connect(fn)
    Connections[#Connections + 1] = c
    return c
end

local function guard(name, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok and not warned[name] then
        warned[name] = true
        warn("[VineHub] " .. name .. ": " .. tostring(err))
    end
end

local function isDown(e)
    if not e then return false end
    if e.EnumType == Enum.KeyCode then return UIS:IsKeyDown(e) end
    return UIS:IsMouseButtonPressed(e)
end

local function typing() return UIS:GetFocusedTextBox() ~= nil end

local function getHum(char) return char and char:FindFirstChildOfClass("Humanoid") end

local function isEnemy(p)
    if not S.teamCheck then return true end
    if p.Team ~= nil and p.Team == LocalPlayer.Team then return false end
    return true
end

local function isAlive(char)
    local h = getHum(char)
    return h ~= nil and h.Health > 0
end

local REPO = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library = loadstring(game:HttpGet(REPO .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(REPO .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(REPO .. "addons/SaveManager.lua"))()

local function mk(class, props, parent)
    local i = Instance.new(class)
    for k, v in pairs(props) do i[k] = v end
    i.Parent = parent
    return i
end

local Gui = mk("ScreenGui", { Name = "VineHubOverlay", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 998 }, nil)
do
    local ok, res = pcall(function() return (gethui and gethui()) or game:GetService("CoreGui") end)
    Gui.Parent = (ok and res) or LocalPlayer:WaitForChild("PlayerGui")
end

local function notify(msg) Library:Notify(msg, 4) end

local held = { FIRE = false, UP = false, DOWN = false, BRAKE = false }
local pads = {}

local function makePad(name, pos)
    local b = mk("TextButton", {
        Size = UDim2.fromOffset(58, 58), Position = pos, Text = name, Visible = false,
        BackgroundColor3 = Color3.fromRGB(30, 30, 38), BackgroundTransparency = 0.25,
        TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12,
    }, Gui)
    mk("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
    b.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
            held[name] = true
            local c
            c = i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then held[name] = false c:Disconnect() end
            end)
        end
    end)
    pads[name] = b
end

makePad("FIRE", UDim2.new(1, -150, 0.5, -30))
makePad("UP", UDim2.new(0, 20, 0.32, 0))
makePad("DOWN", UDim2.new(0, 20, 0.32, 66))
makePad("BRAKE", UDim2.new(1, -150, 0.5, 40))

local function keyHeld(id)
    local o = Library.Options[id]
    return o ~= nil and o:GetState()
end

local function aimOrigin()
    if Library.IsMobile then return Camera.ViewportSize / 2 end
    return UIS:GetMouseLocation()
end

local function aimActive()
    if S.aimMode == "Always" then return true end
    if S.aimMode == "While firing" then
        return held.FIRE or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
    end
    return keyHeld("AimKey")
end

local function firing()
    if held.FIRE or S.alwaysFire then return true end
    return not Library.Toggled and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
end

local Boss = { model = nil }

local function scanBoss()
    local best, bestScore
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("Model") and not Players:GetPlayerFromCharacter(d) then
            local n = string.lower(d.Name)
            for _, pat in ipairs(GAME.BossNamePatterns) do
                if string.find(n, pat, 1, true) then
                    local ok, size = pcall(function() return d:GetExtentsSize().Magnitude end)
                    local score = (ok and size or 0) + (d:FindFirstChildOfClass("Humanoid") and 1e6 or 0)
                    if not bestScore or score > bestScore then best, bestScore = d, score end
                    break
                end
            end
        end
    end
    Boss.model = best
end

local function bossAimPart()
    local m = Boss.model
    if not (m and m.Parent) then return nil end
    return m:FindFirstChild("Head") or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
end

local function bossAlive()
    local m = Boss.model
    if not (m and m.Parent) then return false end
    local h = m:FindFirstChildOfClass("Humanoid")
    return h == nil or h.Health > 0
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function visible(part, char)
    local filter = { Camera }
    if LocalPlayer.Character then filter[#filter + 1] = LocalPlayer.Character end
    rayParams.FilterDescendantsInstances = filter
    local origin = Camera.CFrame.Position
    local res = Workspace:Raycast(origin, part.Position - origin, rayParams)
    return res == nil or res.Instance:IsDescendantOf(char)
end

local function getTarget(fov, needVisible)
    local bestPart, bestD = nil, fov
    local mouse = aimOrigin()
    for _, p in ipairs(S.bossOnly and {} or Players:GetPlayers()) do
        if p ~= LocalPlayer and isEnemy(p) then
            local char = p.Character
            if char and isAlive(char) then
                local part = char:FindFirstChild(S.aimPart) or char:FindFirstChild("HumanoidRootPart")
                if part then
                    local sp, on = Camera:WorldToViewportPoint(part.Position)
                    if on then
                        local d = (Vector2.new(sp.X, sp.Y) - mouse).Magnitude
                        if d < bestD and (not needVisible or visible(part, char)) then
                            bestPart, bestD = part, d
                        end
                    end
                end
            end
        end
    end
    if S.targetBoss and bossAlive() then
        local part = bossAimPart()
        if part then
            local sp, on = Camera:WorldToViewportPoint(part.Position)
            if on then
                local d = (Vector2.new(sp.X, sp.Y) - mouse).Magnitude
                if d < bestD and (not needVisible or visible(part, Boss.model)) then
                    bestPart, bestD = part, d
                end
            end
        end
    end
    return bestPart
end

local SilentPart = nil
local Mimic = { recording = false, call = nil }

if HAS_HOOKS then
    local oldIndex
    oldIndex = hookmetamethod(game, "__index", ncc(function(self, key)
        if SilentPart and (key == "Hit" or key == "Target") and self == Mouse and not checkcaller() then
            if key == "Hit" then return CFrame.new(SilentPart.Position) end
            return SilentPart
        end
        return oldIndex(self, key)
    end))

    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", ncc(function(self, ...)
        if SilentPart and self == Camera and not checkcaller() then
            local method = getnamecallmethod()
            if method == "ViewportPointToRay" or method == "ScreenPointToRay" then
                local origin = Camera.CFrame.Position
                return Ray.new(origin, (SilentPart.Position - origin).Unit)
            end
        end
        if SilentPart and self == Workspace and getnamecallmethod() == "Raycast" and not checkcaller() then
            local args = table.pack(...)
            if typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
                args[2] = (SilentPart.Position - args[1]).Unit * args[2].Magnitude
                return oldNamecall(self, table.unpack(args, 1, args.n))
            end
        end
        if Mimic.recording and getnamecallmethod() == "FireServer" and not checkcaller() then
            local args = table.pack(...)
            local low = string.lower(self.Name)
            for _, pat in ipairs(GAME.MimicPatterns) do
                if string.find(low, pat, 1, true) then
                    Mimic.call = { remote = self, args = args }
                    break
                end
            end
            return oldNamecall(self, table.unpack(args, 1, args.n))
        end
        return oldNamecall(self, ...)
    end))
end

local hbOrig = setmetatable({}, { __mode = "k" })

local function hbRestore(part)
    local o = hbOrig[part]
    if o and part.Parent then
        part.Size, part.Transparency, part.CanCollide = o.Size, o.Transparency, o.CanCollide
    end
    hbOrig[part] = nil
end

local function hbRestoreAll()
    for part in pairs(hbOrig) do hbRestore(part) end
end

local function hbStep()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local char = p.Character
            local part = char and char:FindFirstChild("HumanoidRootPart")
            if part then
                if S.hitbox and isEnemy(p) and isAlive(char) then
                    if not hbOrig[part] then
                        hbOrig[part] = { Size = part.Size, Transparency = part.Transparency, CanCollide = part.CanCollide }
                    end
                    local sz = Vector3.new(S.hitSize, S.hitSize, S.hitSize)
                    if part.Size ~= sz then part.Size = sz end
                    part.Transparency, part.CanCollide = S.hitTrans, false
                elseif hbOrig[part] then
                    hbRestore(part)
                end
            end
        end
    end
end

local function set(...) local t = {} for _, n in ipairs({ ... }) do t[n] = true end return t end

local GUN_RULES = {
    { flag = "gunRate", names = set("firerate", "firedelay", "cooldown", "firecooldown", "shootdelay", "shotdelay", "firedebounce"),
      value = function() return S.fireDelay end },
    { flag = "fireMult", names = set("firerate", "firedelay", "cooldown", "firecooldown", "shootdelay", "shotdelay", "firedebounce"),
      value = function() return function(o) return o / S.fireMultValue end end },
    { flag = "fireMult", names = set("rpm", "roundsperminute"),
      value = function() return function(o) return o * S.fireMultValue end end },
    { flag = "gunAuto", names = set("automatic", "auto", "isautomatic", "fullauto"), value = function() return true end },
    { flag = "noRecoil", names = set("recoil", "kick", "camerashake", "recoilamount", "camerarecoil", "recoilx", "recoily",
        "recoilmin", "recoilmax", "verticalrecoil", "horizontalrecoil"), value = function() return 0 end },
    { flag = "noSpread", names = set("spread", "bulletspread", "minspread", "maxspread", "spreadincrease", "hipfirespread"),
      value = function() return 0 end },
    { flag = "infAmmo", names = set("ammo", "currentammo", "clip", "mag", "ammocount", "maxammo", "magazine", "magsize",
        "storedammo", "reserveammo"), value = function() return 9999 end },
    { flag = "instReload", names = set("reloadtime", "reloaddelay", "reload"), value = function() return 0 end },
}

local gunOrig, ruleByFlag = {}, {}
for _, r in ipairs(GUN_RULES) do
    gunOrig[r.flag] = { v = {}, a = {} }
    ruleByFlag[r.flag] = r
end

local function applyRule(rule, inst, want)
    local store = gunOrig[rule.flag]
    if inst:IsA("ValueBase") and rule.names[string.lower(inst.Name)] then
        local c = inst.ClassName
        local rel = type(want) == "function"
        local numeric = c == "NumberValue" or c == "IntValue"
        local ok = (type(want) == "boolean" and c == "BoolValue") or ((rel or type(want) == "number") and numeric)
        if ok then
            if store.v[inst] == nil then store.v[inst] = inst.Value end
            local target = want
            if rel then target = want(store.v[inst]) end
            if inst.Value ~= target then inst.Value = target end
        end
    end
    for name, val in pairs(inst:GetAttributes()) do
        local rel = type(want) == "function"
        if rule.names[string.lower(name)] and (type(val) == type(want) or (rel and type(val) == "number")) then
            store.a[inst] = store.a[inst] or {}
            if store.a[inst][name] == nil then store.a[inst][name] = val end
            local target = want
            if rel then target = want(store.a[inst][name]) end
            if val ~= target then inst:SetAttribute(name, target) end
        end
    end
end

local function revertRule(rule)
    local store = gunOrig[rule.flag]
    for inst, orig in pairs(store.v) do
        if inst.Parent then pcall(function() inst.Value = orig end) end
    end
    for inst, t in pairs(store.a) do
        if inst.Parent then
            for n, o in pairs(t) do pcall(inst.SetAttribute, inst, n, o) end
        end
    end
    store.v, store.a = {}, {}
end

local function eachTool(fn)
    local char = LocalPlayer.Character
    if char then
        for _, t in ipairs(char:GetChildren()) do if t:IsA("Tool") then fn(t) end end
    end
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") then fn(t) end end
    end
end

local function gunStep()
    for _, rule in ipairs(GUN_RULES) do
        if S[rule.flag] and not (rule.flag == "gunRate" and S.fireMult) then
            local want = rule.value()
            eachTool(function(tool)
                applyRule(rule, tool, want)
                for _, d in ipairs(tool:GetDescendants()) do applyRule(rule, d, want) end
            end)
        end
    end
end

local espObjs, chamObjs = {}, {}
local fovCircle

if HAS_DRAWING then
    fovCircle = Drawing.new("Circle")
    fovCircle.NumSides, fovCircle.Thickness, fovCircle.Filled = 64, 1, false
    fovCircle.Color, fovCircle.Visible = Color3.new(1, 1, 1), false
end

local function newEsp()
    local o = {
        box = Drawing.new("Square"), name = Drawing.new("Text"), tracer = Drawing.new("Line"),
        hpBg = Drawing.new("Line"), hp = Drawing.new("Line"),
    }
    o.box.Thickness, o.box.Filled, o.box.Color = 1, false, Color3.fromRGB(255, 60, 60)
    o.name.Size, o.name.Center, o.name.Outline, o.name.Color = 13, true, true, Color3.new(1, 1, 1)
    o.tracer.Thickness, o.tracer.Color = 1, Color3.fromRGB(255, 60, 60)
    o.hpBg.Thickness, o.hpBg.Color = 3, Color3.new(0, 0, 0)
    o.hp.Thickness = 1
    for _, d in pairs(o) do d.Visible = false end
    return o
end

local function hideEsp(o) for _, d in pairs(o) do d.Visible = false end end

local function removeEsp(p)
    local o = espObjs[p]
    if o then
        for _, d in pairs(o) do pcall(d.Remove, d) end
        espObjs[p] = nil
    end
    local h = chamObjs[p]
    if h then h:Destroy() chamObjs[p] = nil end
end

bind(Players.PlayerRemoving, removeEsp)

local function visualsStep()
    local camPos = Camera.CFrame.Position
    local vp = Camera.ViewportSize
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local char = p.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = getHum(char)
            local valid = hrp ~= nil and hum ~= nil and hum.Health > 0 and isEnemy(p)

            local h = chamObjs[p]
            if valid and S.chams then
                if not h then
                    h = mk("Highlight", {
                        FillColor = Color3.fromRGB(255, 50, 50), OutlineColor = Color3.new(1, 1, 1),
                        FillTransparency = 0.5, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
                    }, Gui)
                    chamObjs[p] = h
                end
                if h.Adornee ~= char then h.Adornee = char end
            elseif h then
                h:Destroy() chamObjs[p] = nil
            end

            if HAS_DRAWING then
                local o = espObjs[p]
                local show = S.esp and valid and (hrp.Position - camPos).Magnitude <= S.espMaxDist
                if show then
                    local head = char:FindFirstChild("Head")
                    local topW = (head and head.Position or hrp.Position + Vector3.new(0, 2, 0)) + Vector3.new(0, 0.7, 0)
                    local top = Camera:WorldToViewportPoint(topW)
                    local bot = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3, 0))
                    if top.Z > 0 and bot.Z > 0 then
                        o = o or newEsp()
                        espObjs[p] = o
                        local ht = bot.Y - top.Y
                        local w = ht * 0.55
                        local x, y = (top.X + bot.X) / 2 - w / 2, top.Y

                        o.box.Visible = S.espBox
                        o.box.Position, o.box.Size = Vector2.new(x, y), Vector2.new(w, ht)

                        o.name.Visible = S.espName
                        local txt = p.DisplayName
                        if S.espDist then txt = txt .. " [" .. math.floor((hrp.Position - camPos).Magnitude) .. "]" end
                        o.name.Text, o.name.Position = txt, Vector2.new(x + w / 2, y - 16)

                        local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                        o.hpBg.Visible, o.hp.Visible = S.espHealth, S.espHealth
                        o.hpBg.From, o.hpBg.To = Vector2.new(x - 5, y + ht), Vector2.new(x - 5, y)
                        o.hp.From, o.hp.To = Vector2.new(x - 5, y + ht), Vector2.new(x - 5, y + ht - ht * frac)
                        o.hp.Color = Color3.fromRGB(255, 0, 0):Lerp(Color3.fromRGB(0, 255, 0), frac)

                        o.tracer.Visible = S.espTracer
                        o.tracer.From, o.tracer.To = Vector2.new(vp.X / 2, vp.Y), Vector2.new(x + w / 2, y + ht)
                    elseif o then
                        hideEsp(o)
                    end
                elseif o then
                    hideEsp(o)
                end
            end
        end
    end
end

local function clearVisuals()
    for p in pairs(espObjs) do removeEsp(p) end
    for p in pairs(chamObjs) do removeEsp(p) end
end

local GC_KEYS = {
    gunRate = { "FireRate", "fireRate", "Firerate", "FireDelay", "fireDelay", "Cooldown", "cooldown" },
    fireMult = { "FireRate", "fireRate", "Firerate", "FireDelay", "fireDelay", "Cooldown", "cooldown" },
    gunAuto = { "Automatic", "automatic", "Auto", "auto", "FullAuto", "fullAuto" },
    noRecoil = { "Recoil", "recoil", "RecoilAmount", "recoilAmount", "Kick", "CameraShake" },
    noSpread = { "Spread", "spread", "BulletSpread", "bulletSpread", "MinSpread", "MaxSpread" },
    infAmmo = { "Ammo", "ammo", "CurrentAmmo", "currentAmmo", "MaxAmmo", "maxAmmo", "Magazine", "MagSize" },
    instReload = { "ReloadTime", "reloadTime", "ReloadDelay", "Reload" },
}

local gcIgnore = { [S] = true, [GAME] = true, [GC_KEYS] = true }
for _, r in ipairs(GUN_RULES) do gcIgnore[r.names] = true end

local gcFound = {}
local gcOrig = setmetatable({}, { __mode = "k" })

local function gcWantType(flag) return flag == "gunAuto" and "boolean" or "number" end

local function gcKeyHits(t)
    local hits = 0
    for flag, keys in pairs(GC_KEYS) do
        if flag == "fireMult" then keys = {} end
        for _, k in ipairs(keys) do
            if type(rawget(t, k)) == gcWantType(flag) then hits = hits + 1 break end
        end
    end
    return hits
end

local function gcScan()
    if not getgc then return end
    gcFound = {}
    for _, t in ipairs(getgc(true)) do
        if type(t) == "table" and not gcIgnore[t] and gcKeyHits(t) >= 2 then
            gcFound[#gcFound + 1] = t
        end
    end
end

local function gcRestoreAll()
    for t, keys in pairs(gcOrig) do
        for k, e in pairs(keys) do pcall(rawset, t, k, e.v) end
    end
    gcOrig = setmetatable({}, { __mode = "k" })
end

local function gcStep()
    for t, keys in pairs(gcOrig) do
        for k, e in pairs(keys) do
            if not S.gcPatch or not S[e.flag] or (e.flag == "gunRate" and S.fireMult) then
                pcall(rawset, t, k, e.v)
                keys[k] = nil
            end
        end
    end
    if not S.gcPatch then return end
    for _, t in ipairs(gcFound) do
        for flag, keys in pairs(GC_KEYS) do
            if S[flag] and not (flag == "gunRate" and S.fireMult) then
                local want = ruleByFlag[flag].value()
                for _, k in ipairs(keys) do
                    local cur = rawget(t, k)
                    local rel = type(want) == "function"
                    if cur ~= nil and (type(cur) == type(want) or (rel and type(cur) == "number")) then
                        gcOrig[t] = gcOrig[t] or {}
                        if gcOrig[t][k] == nil then gcOrig[t][k] = { v = cur, flag = flag } end
                        local target = want
                        if rel then target = want(gcOrig[t][k].v) end
                        if cur ~= target then pcall(rawset, t, k, target) end
                    end
                end
            end
        end
    end
end

local bossText, bossCham

local function bossClear()
    if bossText then pcall(bossText.Remove, bossText) bossText = nil end
    if bossCham then bossCham:Destroy() bossCham = nil end
end

local function bossVisuals()
    local m = Boss.model
    local ok = m ~= nil and m.Parent ~= nil
    if ok and S.bossChams then
        if not bossCham then
            bossCham = mk("Highlight", {
                FillColor = Color3.fromRGB(255, 140, 0), OutlineColor = Color3.new(1, 1, 1),
                FillTransparency = 0.55, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
            }, Gui)
        end
        if bossCham.Adornee ~= m then bossCham.Adornee = m end
    elseif bossCham then
        bossCham:Destroy() bossCham = nil
    end

    if not HAS_DRAWING then return end
    if ok and S.bossEsp then
        local part = bossAimPart()
        if part then
            local sp = Camera:WorldToViewportPoint(part.Position)
            if sp.Z > 0 then
                if not bossText then
                    bossText = Drawing.new("Text")
                    bossText.Size, bossText.Center, bossText.Outline = 16, true, true
                    bossText.Color = Color3.fromRGB(255, 140, 0)
                end
                local txt = m.Name .. " [" .. math.floor((part.Position - Camera.CFrame.Position).Magnitude) .. "]"
                local h = m:FindFirstChildOfClass("Humanoid")
                if h and h.MaxHealth > 0 then txt = txt .. " " .. math.floor(h.Health / h.MaxHealth * 100) .. "%" end
                bossText.Text, bossText.Position, bossText.Visible = txt, Vector2.new(sp.X, sp.Y), true
                return
            end
        end
    end
    if bossText then bossText.Visible = false end
end

local function dumpInfo()
    local out = {}
    local function add(s) out[#out + 1] = s end
    add("PlaceId " .. game.PlaceId .. " | GameId " .. game.GameId)
    add("== Tools ==")
    eachTool(function(tool)
        add("Tool: " .. tool:GetFullName())
        for n, v in pairs(tool:GetAttributes()) do add("  attr " .. n .. " = " .. tostring(v)) end
        for _, d in ipairs(tool:GetDescendants()) do
            if d:IsA("ValueBase") then
                add("  " .. d.ClassName .. " " .. d:GetFullName() .. " = " .. tostring(d.Value))
            elseif d:IsA("LocalScript") or d:IsA("Script") or d:IsA("ModuleScript")
                or d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
                add("  " .. d.ClassName .. " " .. d:GetFullName())
            end
            for n, v in pairs(d:GetAttributes()) do add("  attr " .. d:GetFullName() .. "." .. n .. " = " .. tostring(v)) end
        end
    end)
    add("== Remotes (ReplicatedStorage, max 400) ==")
    local n = 0
    for _, d in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
            n = n + 1
            if n > 400 then break end
            add("  " .. d.ClassName .. " " .. d:GetFullName())
        end
    end
    add("== Boss candidate ==")
    scanBoss()
    add(Boss.model and Boss.model:GetFullName() or "none")
    local text = table.concat(out, "\n")
    print(text)
    if setclipboard then
        setclipboard(text)
        notify("Dump copied to clipboard")
    else
        notify("Dump printed to console")
    end
end

local lastMimic, lastAlert = 0, 0
local heard = setmetatable({}, { __mode = "k" })

local function playMimic()
    local c = Mimic.call
    if not c or not c.remote.Parent then return notify("Record a mimic first") end
    if os.clock() - lastMimic < 1 then return end
    lastMimic = os.clock()
    c.remote:FireServer(table.unpack(c.args, 1, c.args.n))
end

local function mimicStep()
    if S.mimicLoop and Mimic.call and os.clock() - lastMimic >= S.mimicDelay then playMimic() end

    if S.sirenAlert and Boss.model and Boss.model.Parent then
        for _, d in ipairs(Boss.model:GetDescendants()) do
            if d:IsA("Sound") then
                if d.IsPlaying and not heard[d] and os.clock() - lastAlert > 3 then
                    lastAlert = os.clock()
                    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                    local part = bossAimPart()
                    local dist = (hrp and part) and math.floor((part.Position - hrp.Position).Magnitude) or "?"
                    notify("Siren audio: " .. d.Name .. " (" .. dist .. " studs)")
                end
                heard[d] = d.IsPlaying or nil
            end
        end
    end
end

local defaultFov = Camera.FieldOfView

local function renderStep()
    Camera = Workspace.CurrentCamera
    if not Camera then return end

    if S.silent and HAS_HOOKS and not Unloaded then
        if math.random(100) <= S.silentHit then
            SilentPart = getTarget(S.silentFov, S.aimWall)
        else
            SilentPart = nil
        end
    else
        SilentPart = nil
    end

    if S.aimbot and aimActive() and not typing() then
        local part = getTarget(S.aimFov, S.aimWall)
        if part then
            local pos = part.Position + part.AssemblyLinearVelocity * S.aimPredict
            local goal = CFrame.lookAt(Camera.CFrame.Position, pos)
            Camera.CFrame = Camera.CFrame:Lerp(goal, S.aimStrength)
        end
    end

    if fovCircle then
        local on = S.showFov and (S.aimbot or S.silent)
        fovCircle.Visible = on
        if on then
            fovCircle.Position = aimOrigin()
            fovCircle.Radius = S.aimbot and S.aimFov or S.silentFov
        end
    end

    guard("visuals", visualsStep)
    guard("boss", bossVisuals)

    if S.fovOn then Camera.FieldOfView = S.fov end
end

local seatOrig = {}
local fuelMax = setmetatable({}, { __mode = "k" })
local FUEL_NAMES = set("fuel", "gas", "gasoline", "petrol", "energy", "nitro", "boost", "battery")
local lastFlip = 0

local function getSeat()
    local hum = getHum(LocalPlayer.Character)
    local seat = hum and hum.SeatPart
    if seat and (seat:IsA("VehicleSeat") or seat:IsA("Seat")) then return seat end
end

local function restoreSeats()
    for seat, o in pairs(seatOrig) do
        if seat.Parent then
            pcall(function()
                seat.MaxSpeed, seat.Torque, seat.TurnSpeed = o.MaxSpeed, o.Torque, o.TurnSpeed
            end)
        end
    end
    seatOrig = {}
end

local function vehicleStep(dt)
    local seat = getSeat()
    if not seat then return end
    local root = seat.AssemblyRootPart or seat

    if S.vTune and seat:IsA("VehicleSeat") then
        local o = seatOrig[seat]
        if not o then
            o = { MaxSpeed = seat.MaxSpeed, Torque = seat.Torque, TurnSpeed = seat.TurnSpeed }
            seatOrig[seat] = o
        end
        seat.MaxSpeed = o.MaxSpeed * S.vSpeedMul
        seat.Torque = o.Torque * S.vTorqueMul
        seat.TurnSpeed = o.TurnSpeed * S.vTurnMul
    end

    if S.vFly then
        local cf = Camera.CFrame
        local dir = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then dir = dir + cf.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir = dir - cf.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir = dir + cf.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir = dir - cf.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.E) then dir = dir + Vector3.yAxis end
        if UIS:IsKeyDown(Enum.KeyCode.Q) then dir = dir - Vector3.yAxis end
        if Library.IsMobile and seat:IsA("VehicleSeat") then
            dir = cf.LookVector * seat.ThrottleFloat + cf.RightVector * seat.SteerFloat
        end
        if held.UP then dir = dir + Vector3.yAxis end
        if held.DOWN then dir = dir - Vector3.yAxis end
        if typing() then dir = Vector3.zero end
        root.AssemblyLinearVelocity = dir.Magnitude > 0 and dir.Unit * S.vFlySpeed or Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        return
    end

    local v = root.AssemblyLinearVelocity
    local flat = Vector3.new(v.X, 0, v.Z)

    if S.vBoost and (S.vBoostAuto or keyHeld("BoostKey")) and not typing() then
        local sp = flat.Magnitude
        if sp > 2 and sp < S.vBoostMax then
            local ns = math.min(sp + S.vBoostAccel * dt, S.vBoostMax)
            local d = flat.Unit
            root.AssemblyLinearVelocity = Vector3.new(d.X * ns, v.Y, d.Z * ns)
        end
    end

    if S.vBrake and (held.BRAKE or keyHeld("BrakeKey")) and not typing() then
        root.AssemblyLinearVelocity = Vector3.new(v.X * 0.85, v.Y, v.Z * 0.85)
    end

    if S.vFlip and root.CFrame.UpVector.Y < 0.35 and os.clock() - lastFlip > 1 then
        lastFlip = os.clock()
        local pos = root.Position + Vector3.new(0, 3, 0)
        local lv = root.CFrame.LookVector
        local fl = Vector3.new(lv.X, 0, lv.Z)
        if fl.Magnitude < 0.1 then fl = Vector3.new(0, 0, -1) end
        root.CFrame = CFrame.lookAt(pos, pos + fl)
        root.AssemblyAngularVelocity = Vector3.zero
        root.AssemblyLinearVelocity = Vector3.zero
    end
end

local function fuelStep()
    local seat = getSeat()
    if not seat then return end
    local model = seat:FindFirstAncestorOfClass("Model") or seat
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("ValueBase") and FUEL_NAMES[string.lower(d.Name)]
            and (d.ClassName == "NumberValue" or d.ClassName == "IntValue") then
            local m = math.max(fuelMax[d] or d.Value, d.Value)
            fuelMax[d] = m
            if d.Value < m then d.Value = m end
        end
    end
end

local saved = {}
local noclipParts = {}

local function restoreMisc()
    local hum = getHum(LocalPlayer.Character)
    if hum then
        if saved.walk then hum.WalkSpeed = saved.walk end
        if saved.jump then hum.JumpPower = saved.jump end
    end
    saved.walk, saved.jump = nil, nil
    if Camera and defaultFov then Camera.FieldOfView = defaultFov end
    for part in pairs(noclipParts) do
        if part.Parent then part.CanCollide = true end
    end
    noclipParts = {}
end

local function miscStep()
    local hum = getHum(LocalPlayer.Character)
    if hum then
        if S.walk then
            if not saved.walk then saved.walk = hum.WalkSpeed end
            hum.WalkSpeed = S.walkSpeed
        end
        if S.jump then
            if not saved.jump then saved.jump = hum.JumpPower end
            hum.UseJumpPower = true
            hum.JumpPower = S.jumpPower
        end
    end
end

bind(RunService.Stepped, function()
    if S.noclip and LocalPlayer.Character then
        for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                noclipParts[part] = true
                part.CanCollide = false
            end
        end
    end
end)

bind(UIS.JumpRequest, function()
    if S.infJump then
        local hum = getHum(LocalPlayer.Character)
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

local acc = { gun = 0, hb = 0, fuel = 0, click = 0, act = 0, gc = 0, boss = 0 }

bind(RunService.Heartbeat, function(dt)
    acc.gun, acc.hb, acc.fuel = acc.gun + dt, acc.hb + dt, acc.fuel + dt
    acc.gc, acc.boss = acc.gc + dt, acc.boss + dt

    if acc.gun >= 0.25 then acc.gun = 0 guard("gun", gunStep) guard("gcapply", gcStep) guard("mimic", mimicStep) end
    if acc.gc >= 3 then acc.gc = 0 if S.gcPatch then guard("gcscan", gcScan) end end
    if acc.boss >= 5 then acc.boss = 0 if S.bossEsp or S.bossChams or S.targetBoss or S.sirenAlert then guard("bossscan", scanBoss) end end
    if acc.hb >= 0.1 then acc.hb = 0 if S.hitbox then guard("hitbox", hbStep) end end
    if acc.fuel >= 0.5 then acc.fuel = 0 if S.vFuel then guard("fuel", fuelStep) end end

    guard("vehicle", vehicleStep, dt)
    guard("misc", miscStep)

    if S.autoFire and mouse1click and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) and not typing() then
        acc.click = acc.click + dt
        if acc.click >= S.fireDelay then
            acc.click = 0
            mouse1click()
        end
    else
        acc.click = 0
    end

    if S.rapidActivate and firing() and not typing() then
        acc.act = acc.act + dt
        if acc.act >= S.fireDelay then
            acc.act = 0
            local char = LocalPlayer.Character
            local tool = char and char:FindFirstChildOfClass("Tool")
            if tool then tool:Activate() end
        end
    else
        acc.act = 0
    end
end)

RunService:BindToRenderStep("VineHub", Enum.RenderPriority.Camera.Value + 1, function()
    guard("render", renderStep)
end)

local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")

local lightSaved
local function lightStep()
    if S.fullbright or S.noFog then
        lightSaved = lightSaved or {
            Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd,
            GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient,
        }
        if S.fullbright then
            Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows = 2, 14, false
            Lighting.Ambient = Color3.fromRGB(180, 180, 180)
        end
        if S.noFog then
            Lighting.FogEnd = 1e6
            for _, a in ipairs(Lighting:GetChildren()) do
                if a:IsA("Atmosphere") then
                    if a:GetAttribute("VineDensity") == nil then a:SetAttribute("VineDensity", a.Density) end
                    a.Density = 0
                end
            end
        end
    end
end

local function lightRestore()
    if lightSaved then
        for k, v in pairs(lightSaved) do Lighting[k] = v end
        lightSaved = nil
    end
    for _, a in ipairs(Lighting:GetChildren()) do
        local d = a:GetAttribute("VineDensity")
        if d ~= nil then a.Density = d a:SetAttribute("VineDensity", nil) end
    end
end

local crossA, crossB
if HAS_DRAWING then
    crossA, crossB = Drawing.new("Line"), Drawing.new("Line")
    for _, l in ipairs({ crossA, crossB }) do
        l.Color, l.Thickness, l.Visible = Color3.fromRGB(0, 255, 120), 2, false
    end
end

local function targetPlayer() return Players:FindFirstChild(S.targetName) end

local flying = false
bind(RunService.Heartbeat, function()
    pads.FIRE.Visible = S.fireButton
    pads.BRAKE.Visible = S.vBrake and Library.IsMobile
    pads.UP.Visible = Library.IsMobile and (S.vFly or S.charFly)
    pads.DOWN.Visible = pads.UP.Visible

    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = getHum(char)
    if hrp and hum and S.charFly and not hum.SeatPart then
        flying = true
        local look = Camera.CFrame.LookVector
        local move = hum.MoveDirection
        local flat = Vector3.new(look.X, 0, look.Z)
        local y = 0
        if flat.Magnitude > 0.01 and move.Magnitude > 0 then y = move:Dot(flat.Unit) * look.Y end
        if held.UP or (UIS:IsKeyDown(Enum.KeyCode.E) and not typing()) then y = y + 1 end
        if held.DOWN or (UIS:IsKeyDown(Enum.KeyCode.Q) and not typing()) then y = y - 1 end
        hum.PlatformStand = true
        hrp.AssemblyLinearVelocity = Vector3.new(move.X, y, move.Z) * S.charFlySpeed
        hrp.AssemblyAngularVelocity = Vector3.zero
    elseif flying then
        flying = false
        if hum then hum.PlatformStand = false end
    end

    guard("light", lightStep)

    if crossA then
        local c, n = Camera.ViewportSize / 2, S.crossSize
        crossA.Visible, crossB.Visible = S.crosshair, S.crosshair
        crossA.From, crossA.To = c - Vector2.new(n, 0), c + Vector2.new(n, 0)
        crossB.From, crossB.To = c - Vector2.new(0, n), c + Vector2.new(0, n)
    end

    if S.spectate then
        local p = targetPlayer()
        local h = p and getHum(p.Character)
        if h then Camera.CameraSubject = h end
    end
end)

bind(LocalPlayer.Idled, function()
    if S.antiAfk then
        local vu = game:GetService("VirtualUser")
        vu:CaptureController()
        vu:ClickButton2(Vector2.new())
    end
end)

local Farm = { list = {}, target = nil, kills = 0, angle = 0, moving = false, lastShot = 0, lastReload = 0, lastAbility = 0, npc = {}, npcAt = 0, listAt = 0 }

local function sirenSize(model)
    local n = string.lower(model.Name)
    for _, key in ipairs({ "Colossal", "Large", "Medium", "Small" }) do
        if string.find(n, string.lower(key), 1, true) then return key, 0 end
    end
    local ok, ext = pcall(model.GetExtentsSize, model)
    local h = ok and ext.Y or 0
    if h < S.sizeSmall then return "Small", h end
    if h < S.sizeMedium then return "Medium", h end
    if h < S.sizeLarge then return "Large", h end
    return "Colossal", h
end

local function nameMatch(model)
    local n = string.lower(model.Name)
    for _, pat in ipairs(GAME.BossNamePatterns) do
        if string.find(n, pat, 1, true) then return true end
    end
    return string.find(n, "mimic", 1, true) ~= nil
end

local function isSiren(model)
    if not model or not model.Parent or model == LocalPlayer.Character then return false end
    local hum = getHum(model)
    if not hum or hum.Health <= 0 then return false end
    local plr = Players:GetPlayerFromCharacter(model)
    if plr then
        if plr.Team and string.find(string.lower(plr.Team.Name), "siren", 1, true) then return true end
        return hum.MaxHealth >= S.farmMinHP
    end
    return hum.MaxHealth >= S.farmMinHP or nameMatch(model)
end

local function refreshSirens()
    if os.clock() - Farm.npcAt > 5 then
        Farm.npcAt = os.clock()
        Farm.npc = {}
        for _, d in ipairs(Workspace:GetDescendants()) do
            if d:IsA("Humanoid") and d.Parent and d.Parent:IsA("Model") and not Players:GetPlayerFromCharacter(d.Parent) then
                Farm.npc[#Farm.npc + 1] = d.Parent
            end
        end
    end
    local list = {}
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LocalPlayer and isSiren(pl.Character) then list[#list + 1] = pl.Character end
    end
    for _, m in ipairs(Farm.npc) do
        if isSiren(m) then list[#list + 1] = m end
    end
    Farm.list = list
end

local function sizeAllowed(model)
    local size = sirenSize(model)
    if not nameMatch(model) and not Players:GetPlayerFromCharacter(model) and not S.farmOther then return false end
    return S["farm" .. size]
end

local function pickTarget(root)
    local best, score
    for _, m in ipairs(Farm.list) do
        local part = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
        if part and isSiren(m) and sizeAllowed(m) then
            local v
            if S.farmPriority == "Lowest HP" then v = getHum(m).Health
            elseif S.farmPriority == "Biggest" then v = -m:GetExtentsSize().Y
            else v = (part.Position - root.Position).Magnitude end
            if not score or v < score then best, score = m, v end
        end
    end
    return best
end

scanBoss = function()
    Farm.npcAt = 0
    refreshSirens()
    local best, h = nil, 0
    for _, m in ipairs(Farm.list) do
        local y = m:GetExtentsSize().Y
        if y > h then best, h = m, y end
    end
    Boss.model = best
end

local function farmRelease()
    if not Farm.moving then return end
    Farm.moving = false
    local char = LocalPlayer.Character
    local hum = getHum(char)
    if hum then hum.PlatformStand = false end
    if char then
        for _, name in ipairs({ "HumanoidRootPart", "UpperTorso", "LowerTorso", "Torso", "Head" }) do
            local part = char:FindFirstChild(name)
            if part and name ~= "HumanoidRootPart" then part.CanCollide = true end
        end
    end
end

local function equipWeapon(char, hum)
    local tool = char:FindFirstChildOfClass("Tool")
    local want = string.lower(S.farmWeapon)
    if tool and (want == "" or string.find(string.lower(tool.Name), want, 1, true)) then return tool end
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and (want == "" or string.find(string.lower(t.Name), want, 1, true)) then
                hum:EquipTool(t)
                return t
            end
        end
    end
    return tool
end

local function tapKey(name)
    if not (keypress and keyrelease) then return end
    local code = string.byte(name)
    keypress(code)
    task.delay(0.05, keyrelease, code)
end

local SIDES = { "Back", "Left", "Front", "Right" }

local function farmOffset(body, height, radius)
    local mode = S.farmPos
    if mode == "Cycle" then
        mode = SIDES[math.floor(os.clock() / S.farmCycleEvery) % #SIDES + 1]
    end
    local lv = body.CFrame.LookVector
    local look = Vector3.new(lv.X, 0, lv.Z)
    look = look.Magnitude > 0.05 and look.Unit or Vector3.new(0, 0, -1)
    local right = look:Cross(Vector3.yAxis)
    local lift = Vector3.new(0, height * (S.farmHeight - 0.5), 0)
    if mode == "Front" then return look * radius + lift end
    if mode == "Back" then return -look * radius + lift end
    if mode == "Left" then return -right * radius + lift end
    if mode == "Right" then return right * radius + lift end
    if mode == "Above" then return Vector3.new(0, height * 0.5 + radius, 0) - look end
    if mode == "Under" then return Vector3.new(0, -(height * 0.5 + radius), 0) - look end
    return Vector3.new(math.cos(Farm.angle) * radius, lift.Y, math.sin(Farm.angle) * radius)
end

local function farmPart(model)
    local names = {
        Head = { "Head" },
        Torso = { "UpperTorso", "Torso", "HumanoidRootPart" },
        Legs = { "LeftLowerLeg", "Left Leg", "RightLowerLeg", "Right Leg" },
    }
    for _, name in ipairs(names[S.farmHitPart] or names.Head) do
        local part = model:FindFirstChild(name, true)
        if part and part:IsA("BasePart") then return part end
    end
    return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
end

local function farmStep(dt)
    local char = LocalPlayer.Character
    local hum = getHum(char)
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not S.farm or not root or not hum or hum.Health <= 0 then
        Farm.target = nil
        return farmRelease()
    end
    if os.clock() - Farm.listAt > 1 then
        Farm.listAt = os.clock()
        refreshSirens()
    end

    local t = Farm.target
    if t then
        local th = getHum(t)
        if not t.Parent or not th or th.Health <= 0 then
            if S.farmKills then
                Farm.kills = Farm.kills + 1
                notify("Target down. Total: " .. Farm.kills)
            end
            t = nil
        elseif not sizeAllowed(t) then
            t = nil
        end
    end
    t = t or pickTarget(root)
    Farm.target = t
    if not t then return farmRelease() end
    Boss.model = t

    local body = t:FindFirstChild("HumanoidRootPart") or t.PrimaryPart or t:FindFirstChildWhichIsA("BasePart", true)
    if not body then return end
    local height = t:GetExtentsSize().Y
    local radius = S.farmRadius
    if S.farmAutoRadius then radius = radius + height * 0.35 end

    Farm.angle = Farm.angle + S.farmSpin * dt
    local low = hum.Health / math.max(hum.MaxHealth, 1) * 100 < S.farmSafeHp
    local offset = low and Vector3.new(radius, 250, 0) or farmOffset(body, height, radius)
    local goal = body.Position + offset

    Farm.moving = true
    hum.PlatformStand = true
    if S.farmNoclip then
        for _, part in ipairs(char:GetChildren()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    end
    local pos = goal
    if S.farmMove == "Tween" then
        local d = goal - root.Position
        local step = S.farmTweenSpeed * dt
        if d.Magnitude > step then pos = root.Position + d.Unit * step end
    end
    root.CFrame = CFrame.lookAt(pos, body.Position)
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero

    if low or (pos - goal).Magnitude > 25 then return end
    local tool = equipWeapon(char, hum)
    if tool and os.clock() - Farm.lastShot >= S.fireDelay then
        Farm.lastShot = os.clock()
        if S.farmFire ~= "Mouse click" then tool:Activate() end
        if S.farmFire ~= "Activate" and mouse1click and not Library.Toggled then mouse1click() end
    end
    if S.farmReload and os.clock() - Farm.lastReload >= S.farmReloadEvery then
        Farm.lastReload = os.clock()
        tapKey("R")
    end
    if S.farmAbility ~= "None" and os.clock() - Farm.lastAbility >= S.farmAbilityEvery then
        Farm.lastAbility = os.clock()
        tapKey(S.farmAbility)
    end
end

bind(RunService.Heartbeat, function(dt) guard("farm", farmStep, dt) end)

RunService:BindToRenderStep("VineFarm", Enum.RenderPriority.Camera.Value + 2, function()
    local t = Farm.target
    if not S.farm or not t or not t.Parent then return end
    local part = farmPart(t)
    if not part then return end
    if S.farmCamLock then Camera.CFrame = CFrame.lookAt(Camera.CFrame.Position, part.Position) end
    if HAS_HOOKS and S.farmSilent then SilentPart = part end
end)

local Window = Library:CreateWindow({
    Title = "Vine Hub", Footer = "Siren: INVASION", Center = true, AutoShow = true,
    NotifySide = "Right", ShowCustomCursor = not Library.IsMobile,
})

local function T(box, key, text, cb)
    box:AddToggle(key, { Text = text, Default = S[key], Callback = function(v)
        S[key] = v
        if cb then guard("toggle:" .. key, cb, v) end
    end })
end
local function Sl(box, key, text, min, max, round)
    box:AddSlider(key, { Text = text, Default = S[key], Min = min, Max = max, Rounding = round or 0,
        Callback = function(v) S[key] = v end })
end
local function Dd(box, key, text, values)
    box:AddDropdown(key, { Text = text, Values = values, Default = S[key], Callback = function(v) S[key] = v end })
end
local function Key(box, id, text, default)
    box:AddLabel(text):AddKeyPicker(id, { Default = default, Mode = "Hold", Text = text })
end
local function Btn(box, text, fn)
    box:AddButton({ Text = text, Func = function() guard("button:" .. text, fn) end })
end
local function revert(flag) return function(on) if not on then revertRule(ruleByFlag[flag]) end end end

local Tabs = {
    Farm = Window:AddTab("Farm", "swords"),
    Combat = Window:AddTab("Combat", "crosshair"),
    Gun = Window:AddTab("Gun", "zap"),
    Siren = Window:AddTab("Siren", "siren"),
    Visuals = Window:AddTab("Visuals", "eye"),
    Vehicle = Window:AddTab("Vehicle", "car"),
    Player = Window:AddTab("Player", "user"),
    World = Window:AddTab("World", "globe"),
    Settings = Window:AddTab("Settings", "settings"),
}

local fa = Tabs.Farm:AddLeftGroupbox("Auto farm")
T(fa, "farm", "Auto farm sirens", function(on) if not on then Farm.target = nil farmRelease() end end)
T(fa, "farmSmall", "Small")
T(fa, "farmMedium", "Medium")
T(fa, "farmLarge", "Large")
T(fa, "farmColossal", "Colossal")
T(fa, "farmOther", "Other big NPCs")
Dd(fa, "farmPriority", "Priority", { "Nearest", "Lowest HP", "Biggest" })
T(fa, "farmKills", "Kill counter")
local fm = Tabs.Farm:AddRightGroupbox("Movement")
Dd(fm, "farmMove", "Approach", { "Tween", "Teleport" })
Sl(fm, "farmTweenSpeed", "Tween speed", 30, 500)
Dd(fm, "farmPos", "Position", { "Spin", "Front", "Back", "Left", "Right", "Above", "Under", "Cycle" })
Sl(fm, "farmCycleEvery", "Cycle every (s)", 1, 20)
Sl(fm, "farmRadius", "Distance / spin radius", 10, 250)
T(fm, "farmAutoRadius", "Scale radius by size")
Sl(fm, "farmHeight", "Height (0 feet, 1 top)", 0, 1.5, 2)
Sl(fm, "farmSpin", "Spin speed", 0, 6, 1)
T(fm, "farmNoclip", "Noclip while farming")
Sl(fm, "farmSafeHp", "Retreat below HP %", 0, 90)
local fc = Tabs.Farm:AddLeftGroupbox("Combat")
Dd(fc, "farmFire", "Fire method", { "Activate", "Mouse click", "Both" })
T(fc, "farmSilent", "Silent aim while farming")
T(fc, "farmCamLock", "Camera lock")
Dd(fc, "farmHitPart", "Hit part", { "Head", "Torso", "Legs" })
fc:AddInput("farmWeapon", { Text = "Weapon name", Default = S.farmWeapon, Placeholder = "empty = first tool",
    Finished = true, Callback = function(val) S.farmWeapon = val end })
T(fc, "farmReload", "Auto reload (R)")
Sl(fc, "farmReloadEvery", "Reload every (s)", 2, 30)
Dd(fc, "farmAbility", "Ability key", { "None", "Q", "E", "F", "G" })
Sl(fc, "farmAbilityEvery", "Ability every (s)", 1, 60)
local fd = Tabs.Farm:AddRightGroupbox("Detection")
Sl(fd, "farmMinHP", "Siren min max-HP", 500, 20000)
Sl(fd, "sizeSmall", "Small under (studs)", 10, 100)
Sl(fd, "sizeMedium", "Medium under (studs)", 20, 150)
Sl(fd, "sizeLarge", "Large under (studs)", 40, 250)
Btn(fd, "Print detected sirens", function()
    Farm.npcAt = 0
    refreshSirens()
    for _, m in ipairs(Farm.list) do
        local size = sirenSize(m)
        local line = m.Name .. " | " .. size .. " | height " .. math.floor(m:GetExtentsSize().Y) .. " | maxHP " .. math.floor(getHum(m).MaxHealth)
        print("[VineHub] " .. line)
        notify(line)
    end
    if #Farm.list == 0 then notify("No sirens detected") end
end)

local a = Tabs.Combat:AddLeftGroupbox("Aimbot")
T(a, "aimbot", "Aimbot")
Dd(a, "aimMode", "Activation", { "Hold key", "While firing", "Always" })
Key(a, "AimKey", "Aim key", "MB2")
Dd(a, "aimPart", "Aim part", { "Head", "HumanoidRootPart", "UpperTorso", "Torso" })
Sl(a, "aimFov", "FOV radius", 30, 600)
Sl(a, "aimStrength", "Aim strength", 0.05, 1, 2)
Sl(a, "aimPredict", "Prediction", 0, 0.3, 2)
T(a, "aimWall", "Wall check")
T(a, "showFov", "Show FOV circle")
T(a, "teamCheck", "Team check")
local b = Tabs.Combat:AddRightGroupbox("Silent aim")
T(b, "silent", "Silent aim")
Sl(b, "silentFov", "Silent FOV", 30, 800)
Sl(b, "silentHit", "Hit chance %", 1, 100)
local c = Tabs.Combat:AddRightGroupbox("Hitbox")
T(c, "hitbox", "Hitbox expander", function(on) if not on then hbRestoreAll() end end)
Sl(c, "hitSize", "Size", 2, 30)
Sl(c, "hitTrans", "Transparency", 0, 1, 2)

local f = Tabs.Gun:AddLeftGroupbox("Fire rate")
T(f, "rapidActivate", "Rapid activate")
T(f, "fireButton", "On-screen FIRE button")
T(f, "alwaysFire", "Always fire (rapid activate)")
T(f, "autoFire", "Rapid click (PC, hold LMB)")
T(f, "gunRate", "Set fire delay", revert("gunRate"))
Sl(f, "fireDelay", "Fire delay (s)", 0.01, 1, 2)
T(f, "fireMult", "Fire rate multiplier", function(on) revertRule(ruleByFlag[on and "gunRate" or "fireMult"]) end)
Sl(f, "fireMultValue", "Multiplier", 1, 10, 2)
T(f, "gunAuto", "Force full-auto", revert("gunAuto"))
local g = Tabs.Gun:AddRightGroupbox("Weapon mods")
T(g, "noRecoil", "No recoil", revert("noRecoil"))
T(g, "noSpread", "No spread", revert("noSpread"))
T(g, "infAmmo", "Infinite ammo", revert("infAmmo"))
T(g, "instReload", "Instant reload", revert("instReload"))
T(g, "gcPatch", "Module/GC patch", function(on)
    if on and getgc then guard("gcscan", gcScan) elseif on then notify("getgc not supported") end
end)
T(g, "crosshair", "Crosshair")
Sl(g, "crossSize", "Crosshair size", 3, 30)

local s = Tabs.Siren:AddLeftGroupbox("Siren Head")
T(s, "bossEsp", "Boss ESP")
T(s, "bossChams", "Boss chams")
T(s, "targetBoss", "Aim at boss")
T(s, "bossOnly", "Only aim at boss")
T(s, "sirenAlert", "Siren audio alert")
Btn(s, "Rescan boss", function()
    scanBoss()
    notify(Boss.model and ("Boss: " .. Boss.model.Name) or "No boss found")
end)
local m = Tabs.Siren:AddRightGroupbox("Mimic")
Btn(m, "Record mimic (10s)", function()
    if not HAS_HOOKS then return notify("Hooks not supported") end
    Mimic.call, Mimic.recording = nil, true
    notify("Use your mimic now")
    task.delay(10, function()
        Mimic.recording = false
        notify(Mimic.call and ("Captured: " .. Mimic.call.remote.Name) or "Nothing captured")
    end)
end)
Btn(m, "Play captured mimic", playMimic)
T(m, "mimicLoop", "Loop mimic")
Sl(m, "mimicDelay", "Loop delay (s)", 1, 30)
local dbg = Tabs.Siren:AddRightGroupbox("Debug")
Btn(dbg, "Dump weapons + remotes", dumpInfo)

local v = Tabs.Visuals:AddLeftGroupbox("ESP")
T(v, "esp", "ESP")
T(v, "espBox", "Box")
T(v, "espName", "Name")
T(v, "espDist", "Distance")
T(v, "espHealth", "Health bar")
T(v, "espTracer", "Tracers")
Sl(v, "espMaxDist", "Max distance", 100, 5000)
local w = Tabs.Visuals:AddRightGroupbox("Extra")
T(w, "chams", "Chams")
T(w, "fovOn", "Custom FOV", function(on) if not on then Camera.FieldOfView = defaultFov end end)
Sl(w, "fov", "FOV", 40, 120)

local h = Tabs.Vehicle:AddLeftGroupbox("Movement")
T(h, "vBoost", "Speed boost")
T(h, "vBoostAuto", "Always boost (mobile)")
Key(h, "BoostKey", "Boost key", "LeftShift")
Sl(h, "vBoostAccel", "Boost accel", 10, 400)
Sl(h, "vBoostMax", "Boost max speed", 30, 500)
T(h, "vBrake", "Instant brake")
Key(h, "BrakeKey", "Brake key", "B")
T(h, "vFly", "Vehicle fly")
Sl(h, "vFlySpeed", "Fly speed", 20, 500)
local j = Tabs.Vehicle:AddRightGroupbox("Tuning")
T(j, "vTune", "Apply multipliers", function(on) if not on then restoreSeats() end end)
Sl(j, "vSpeedMul", "Max speed x", 0.5, 8, 1)
Sl(j, "vTorqueMul", "Torque x", 0.5, 10, 1)
Sl(j, "vTurnMul", "Turn x", 0.5, 4, 1)
T(j, "vFlip", "Anti-flip")
T(j, "vFuel", "Infinite fuel")
Btn(j, "TP to nearest free vehicle", function()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return notify("No character") end
    local best, bd = nil, math.huge
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("VehicleSeat") and d.Occupant == nil then
            local dist = (d.Position - hrp.Position).Magnitude
            if dist < bd then best, bd = d, dist end
        end
    end
    if best then char:PivotTo(best.CFrame * CFrame.new(0, 3, 0)) else notify("No free VehicleSeat") end
end)

local p = Tabs.Player:AddLeftGroupbox("Character")
T(p, "walk", "Walk speed", function(on)
    local hu = getHum(LocalPlayer.Character)
    if not on then
        if hu and saved.walk then hu.WalkSpeed = saved.walk end
        saved.walk = nil
    end
end)
Sl(p, "walkSpeed", "Speed", 16, 300)
T(p, "jump", "Jump power", function(on)
    local hu = getHum(LocalPlayer.Character)
    if not on then
        if hu and saved.jump then hu.JumpPower = saved.jump end
        saved.jump = nil
    end
end)
Sl(p, "jumpPower", "Jump", 50, 400)
T(p, "infJump", "Infinite jump")
T(p, "noclip", "Noclip", function(on)
    if not on then
        for part in pairs(noclipParts) do if part.Parent then part.CanCollide = true end end
        noclipParts = {}
    end
end)
T(p, "charFly", "Fly")
Sl(p, "charFlySpeed", "Fly speed", 10, 300)
T(p, "antiAfk", "Anti-AFK")
local q = Tabs.Player:AddRightGroupbox("Players")
q:AddDropdown("TargetPlayer", { Text = "Player", SpecialType = "Player", ExcludeLocalPlayer = true, AllowNull = true,
    Callback = function(val) S.targetName = val and (typeof(val) == "Instance" and val.Name or tostring(val)) or "" end })
T(q, "spectate", "Spectate", function(on)
    if not on then
        local hu = getHum(LocalPlayer.Character)
        if hu then Camera.CameraSubject = hu end
    end
end)
Btn(q, "Teleport to player", function()
    local t = targetPlayer()
    local root = t and t.Character and t.Character:FindFirstChild("HumanoidRootPart")
    if root and LocalPlayer.Character then
        LocalPlayer.Character:PivotTo(root.CFrame * CFrame.new(0, 0, 4))
    else
        notify("Pick a player")
    end
end)

local wl = Tabs.World:AddLeftGroupbox("Lighting")
T(wl, "fullbright", "Fullbright", function(on) if not on then lightRestore() end end)
T(wl, "noFog", "No fog", function(on) if not on then lightRestore() end end)
Btn(wl, "FPS boost (until rejoin)", function()
    Lighting.GlobalShadows = false
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("ParticleEmitter") or d:IsA("Trail") then d.Enabled = false end
    end
    if setfpscap then setfpscap(240) end
end)
local sv = Tabs.World:AddRightGroupbox("Server")
Btn(sv, "Rejoin", function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) end)
Btn(sv, "Server hop", function()
    local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?limit=100"
    local data = HttpService:JSONDecode(game:HttpGet(url))
    for _, srv in ipairs(data.data) do
        if srv.id ~= game.JobId and srv.playing < srv.maxPlayers then
            return TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LocalPlayer)
        end
    end
    notify("No other server found")
end)

local menu = Tabs.Settings:AddLeftGroupbox("Menu")
menu:AddLabel("Menu key"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu key" })
menu:AddLabel("Mimic key"):AddKeyPicker("MimicKey", { Default = "M", Mode = "Toggle", Text = "Mimic key" })
Btn(menu, "Unload", function() Library:Unload() end)
Library.ToggleKeybind = Library.Options.MenuKeybind
Library.Options.MimicKey:OnClick(function() if Mimic.call then guard("mimickey", playMimic) end end)

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind", "TargetPlayer", "spectate" })
ThemeManager:SetFolder("VineHub")
SaveManager:SetFolder("VineHub/SirenInvasion")
SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)

Library:OnUnload(function()
    Unloaded = true
    S.farm = false
    pcall(RunService.UnbindFromRenderStep, RunService, "VineFarm")
    pcall(farmRelease)
    SilentPart = nil
    Mimic.recording = false
    for _, conn in ipairs(Connections) do pcall(conn.Disconnect, conn) end
    pcall(RunService.UnbindFromRenderStep, RunService, "VineHub")
    for _, rule in ipairs(GUN_RULES) do pcall(revertRule, rule) end
    pcall(hbRestoreAll)
    pcall(restoreSeats)
    pcall(restoreMisc)
    pcall(clearVisuals)
    pcall(bossClear)
    pcall(gcRestoreAll)
    pcall(lightRestore)
    local hu = getHum(LocalPlayer.Character)
    if hu then
        if flying then hu.PlatformStand = false end
        if S.spectate then Camera.CameraSubject = hu end
    end
    if fovCircle then pcall(fovCircle.Remove, fovCircle) end
    if crossA then pcall(crossA.Remove, crossA) pcall(crossB.Remove, crossB) end
    Gui:Destroy()
    genv.VineHubUnload = nil
end)
genv.VineHubUnload = function() Library:Unload() end

SaveManager:LoadAutoloadConfig()
notify("Vine Hub loaded" .. (HAS_DRAWING and "" or " | no Drawing API") .. (HAS_HOOKS and "" or " | no hooks"))
