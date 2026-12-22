local { Game, Renderer } = require("HeatedMetal")
local math = require("math")

local Config = {
    GiftKeys = true
    Notifications = true
    Banner = true
    AllowLethal = true

    HealAmount = 100
    OneHPValue = 21
    RandomGunSeconds = 30.0
    SlowSeconds = 15.0
    SlowMobility = 50
    ZoomiesSeconds = 15.0
    ZoomiesMobility = 200
    NoReloadSeconds = 30.0
    BlackoutSeconds = 5.0
    DiscoSeconds = 8.0
    HudOffSeconds = 20.0
    LaunchHeight = 6.0
    BombCountdown = 5
    AirstrikeBlasts = 6
    KeyDebounce = 0.4
    FlashDistance = 1.2
    FlashScreen = true
    FlashHold = 1.0
    FlashFade = 2.5
    EspSeconds = 10.0
    MirrorExplosions = true
    NetDebug = true
    EspNames = true
    EspBoxes = true

    GodSeconds = 60.0
    GodHealth = 100000
    GodMobility = 160
    GodAimDegrees = 5.0
    GodRange = 80.0
    GodShotGap = 0.25
    NukeCountdown = 10
    NukeBlasts = 3
    HuntSeconds = 30.0
    MirrorGunToClient = false
}

local KeyOrder = ["F5", "F6", "F7", "F9", "F10", "F11", "F12", "F2", "F4", "Insert", "Home", "End", "Pageup", "Pagedown", "Pause", "ScrollLock"]

local Singles = {
    F5 = "mysterynade"
    F6 = "randomgun"
    F7 = "flash"
    F9 = "heal"
    F10 = "airstrike"
    F11 = "onehp"
    F12 = "zoomies"
    F2 = "godmode"
    F4 = "nuke"
    Insert = "hunted"
    Home = "blindenemies"
    End = "smokeparty"
    Pageup = "teleport"
    Pagedown = "disco"
    Pause = "launch"
    ScrollLock = "noreload"
}

local Labels = {
    mysterynade = "MYSTERY NADE"
    randomgun = "RANDOM GUN"
    flash = "FLASHBANG"
    heal = "HEALED"
    onehp = "1 HP"
    slow = "SLOW MO"
    zoomies = "ZOOMIES"
    launch = "YEET"
    blackout = "LIGHTS OUT"
    disco = "DISCO"
    hudoff = "NO HUD"
    noreload = "NO RELOADING"
    smokeparty = "SMOKE PARTY"
    airstrike = "AIRSTRIKE"
    bomb = "BOMB"
    teleport = "TELEPORT"
    esp = "WALLHACK"
    blindenemies = "BLIND THE ENEMY"
    godmode = "GOD MODE"
    nuke = "NUKE"
    hunted = "HUNTED"
}

local HostEffects = {
    mysterynade = true
    randomgun = true
    flash = true
    heal = true
    onehp = true
    smokeparty = true
    airstrike = true
    nitro = true
    blindenemies = true
    nuke = true
    hunted = true
}

local Boom = {
    NitroCell = 0
    Impact = 1
    Smoke = 2
    SmokeSnowball = 3
    HardBreachCharge = 5
    Gas = 9
    Flash = 10
    Dazzler = 11
    ConcussionMine = 12
    ContactGrenade = 14
    ClusterCharge = 15
}

local SafeNades = [Boom.Smoke, Boom.SmokeSnowball, Boom.Gas, Boom.Flash, Boom.Dazzler, Boom.ConcussionMine]
local LethalNades = [Boom.Impact, Boom.HardBreachCharge, Boom.ContactGrenade, Boom.NitroCell]
local MirrorSafe = {}
foreach (T in SafeNades) MirrorSafe[T] <- true

local PrimaryIDs = [
    0x8780333867, 0x8780333868, 0x878033386D, 0x878033386E, 0x8780333870,
    0x8780333871, 0x8780333872, 0x8780333873, 0x878033387C, 0x878033387D,
    0x8780333882, 0x8780333883, 0x8780333886, 0x8780333890, 0x8780333899,
    0x878033389C, 0x878033389F, 0x87803338B0, 0x87803338B6, 0x9070653F8B,
    0x87803338C3, 0x87803338CE, 0x87803338D1, 0x878033386A, 0x878033386B,
    0x8780333874, 0x8780333880, 0x8780333884, 0x878033388D, 0x8780333896,
    0x87803338A0, 0x87803338A1, 0x87803338A2, 0x87803338A3, 0x87803338A4,
    0x87803338A6, 0x87803338A9, 0x87803338AE, 0x87803338B1, 0x87803338B9,
    0x87803338CA, 0x87803338CF, 0x87803338D2, 0x8780333869, 0x878033386F,
    0x8CDA3E2A58, 0x8780333888, 0x87803338CB, 0x8780333865, 0x878033387E,
    0x8780333861, 0x87803338A5, 0x87803338A7, 0x87803338C5, 0x878033386C,
    0x8780333877, 0x87803338CD, 0x8780333885, 0x878033388B, 0x8780333895,
    0x878033389B, 0x87803338B8, 0x87803338BB, 0x87803338BD, 0x87803338BC,
    0x87803338C1, 0x87803338C2, 0x87803338C7, 0x87803338C9
]

local NetName = "TikTokChaos"
local ModVersion = "2.4"
local LastTick = 0.0

local function Notify(Text) {
    if (Config.Notifications) Game.AddNotification(Text, eTeamColor.Color0)
}

local function NotifyAll(Text) {
    if (Config.Notifications) Game.AddNotification(Text, eTeamColor.Color0, true)
}

local function ValidEntity(Player) {
    if (!Player) return null
    local Ent = Player.Entity
    if (!Ent || !Ent.IsValid) return null
    return Ent
}

local function RandomPick(Arr) {
    return Arr[RandomInt(Arr.len() - 1)]
}

local function NetLog(Text) {
    if (Config.NetDebug) print("[TT net] " + Text)
}

local function IsMe(Player) {
    local Me = Game.GetLocalPlayer()
    return Player && Me && Player == Me
}

local function SendTo(Player, Table) {
    NetLog("send " + Table.Type + " to " + (Player ? Player.Name : "host"))
    if (Player) SendNetworkTable(NetName, Table, Player)
    else SendNetworkTable(NetName, Table)
}

local Screen = Renderer.CreateOverlay()
Screen.Active = true
local Shade = Screen.Rectangle(Vector2(0, 0), Vector2(1920, 1080), 0.0)
Shade.Filled = true
Shade.Active = false
local BannerText = Screen.Text("", Vector2(960, 260))
BannerText.Centered = true
BannerText.Scale = 3.0
BannerText.Color = Color.RGB(255, 255, 255, 255)
BannerText.Active = false
local TopText = Screen.Text("", Vector2(960, 120))
TopText.Centered = true
TopText.Scale = 2.2
TopText.Color = Color.RGB(255, 215, 0, 255)
TopText.Active = false
local BannerTimer = Timer(true)
local BannerSeconds = 0.0

local function ShowBanner(Text, Seconds) {
    if (!Config.Banner) return
    local Size = Renderer.DisplaySize()
    BannerText.Position = Vector2(Size.x * 0.5, Size.y * 0.24)
    BannerText.Text = Text
    BannerText.Active = true
    BannerTimer = Timer(true)
    BannerSeconds = Seconds
}

local Timed = {}

local function StartTimed(Name, Seconds) {
    Timed[Name] <- { T = Timer(true), Secs = Seconds }
}

local function IsTimed(Name) {
    return Name in Timed
}

local function TimedOver(Name) {
    return (Name in Timed) && Timed[Name].T.ElapsedTime() >= Timed[Name].Secs
}

local function StopTimed(Name) {
    if (Name in Timed) Timed.rawdelete(Name)
}

local MaxHealthSeen = {}

local function TrackMaxHealth() {
    foreach (Player in Game.GetPlayerList()) {
        local Ent = ValidEntity(Player)
        if (!Ent) continue
        local H = Ent.DamageComponent.Health
        local Key = Player.PlayerID.tostring()
        if (!(Key in MaxHealthSeen) || H > MaxHealthSeen[Key]) MaxHealthSeen[Key] <- H
    }
}

local function SetHealth(Player, Effect) {
    local Ent = ValidEntity(Player)
    if (!Ent) return
    local Dmg = Ent.DamageComponent
    if (Effect == "onehp") {
        Dmg.Health = Config.OneHPValue
        NotifyAll(Player.Name + " is on 1 HP!")
        return
    }
    local Key = Player.PlayerID.tostring()
    local Cap = (Key in MaxHealthSeen) ? MaxHealthSeen[Key] : 0
    if (Cap < 120) Cap = 120
    if (Cap < Dmg.Health) Cap = Dmg.Health
    local Target = Dmg.Health + Config.HealAmount
    if (Target > Cap) Target = Cap
    print("[TT] heal " + Player.Name + ": " + Dmg.Health + " -> " + Target + " (cap " + Cap + ")")
    Dmg.Health = Target
    NotifyAll(Player.Name + " got healed!")
}

local function FeetOf(Ent) {
    return Ent.Origin + (Ent.Up * 0.2)
}

local function HeadOf(Ent) {
    return Ent.Origin + (Ent.Up * 1.4)
}

local function FaceOf(Player, Ent) {
    local Dir = Ent.Forward
    try { if (Player && Player.Forward) Dir = Player.Forward } catch (e) {}
    return HeadOf(Ent) + (Dir * Config.FlashDistance)
}

local function Explode(Pos, Type) {
    print("[TT] explosion " + Type)
    Game.CreateExplosion(Pos, Type)
}

local function ExplodeFor(Player, Pos, Type) {
    Explode(Pos, Type)
    if (Config.MirrorExplosions && Player && !IsMe(Player) && (Type in MirrorSafe))
        SendTo(Player, { Type = "boom", X = Pos.x, Y = Pos.y, Z = Pos.z, Kind = Type })
}

local function StartFlashScreen() {
    if (!Config.FlashScreen) return
    StartTimed("flashfx", Config.FlashHold + Config.FlashFade)
}

local function FlashScreenFor(Player) {
    if (!Player) return
    if (IsMe(Player)) StartFlashScreen()
    else SendTo(Player, { Type = "flashfx" })
}

local Scheduled = []

local function Schedule(Delay, Pos, Type, Player) {
    Scheduled.append({ T = Timer(true), Delay = Delay, Pos = Pos, Type = Type, Player = Player })
}

local function RunScheduled() {
    if (Scheduled.len() == 0) return
    local Keep = []
    foreach (S in Scheduled) {
        if (S.T.ElapsedTime() >= S.Delay) ExplodeFor(S.Player, S.Pos, S.Type)
        else Keep.append(S)
    }
    Scheduled = Keep
}

local GunSwaps = {}
local PendingGuns = {}
local WantGuns = {}

local function GunReady(Player) {
    local Ent = ValidEntity(Player)
    if (!Ent) return false
    local Ok = false
    try {
        local W = Player.Weapon
        Ok = W != null && !W.IsReloading && Ent.DamageComponent.Health > 20
    } catch (e) { Ok = false }
    return Ok
}

local function QueueGun(Player, NewID) {
    local Key = Player.PlayerID.tostring()
    if (Key in PendingGuns) return true
    if (!GunReady(Player)) return false
    print("[TT] gun " + Player.PrimaryID + " -> " + NewID + " for " + Player.Name)
    Player.ItemSlotRemove(eItemSlot.Primary)
    PendingGuns[Key] <- { Player = Player, ID = NewID, Wait = Timer(true) }
    if (!IsMe(Player)) SendTo(Player, { Type = "gun", ID = NewID.tostring() })
    return true
}

local LocalGun = null

local function MirrorGun(IDText) {
    if (LocalGun && LocalGun.Removed) return
    LocalGun = { ID = IDText.tointeger(), Wait = Timer(true), Removed = false, Age = Timer(true) }
}

local function RunLocalGun() {
    if (!LocalGun) return
    local Me = Game.GetLocalPlayer()
    if (!LocalGun.Removed) {
        if (LocalGun.Age.ElapsedTime() > 3.0) { LocalGun = null; return }
        if (!GunReady(Me)) return
        Me.ItemSlotRemove(eItemSlot.Primary)
        LocalGun.Removed = true
        LocalGun.Wait = Timer(true)
        return
    }
    if (LocalGun.Wait.ElapsedTime() < 0.1) return
    if (ValidEntity(Me)) { Me.ItemSlotApply(eItemSlot.Primary, LocalGun.ID); LocalGun = null }
    else if (LocalGun.Wait.ElapsedTime() > 5.0) LocalGun = null
}

local function RandomGun(Player) {
    if (!ValidEntity(Player)) return
    local Key = Player.PlayerID.tostring()
    WantGuns[Key] <- { Player = Player, T = Timer(true) }
}

local function RunGuns() {
    local Done = []
    foreach (Key, P in PendingGuns) {
        if (P.Wait.ElapsedTime() < 0.1) continue
        if (ValidEntity(P.Player)) {
            P.Player.ItemSlotApply(eItemSlot.Primary, P.ID)
            Done.append(Key)
        } else if (P.Wait.ElapsedTime() > 5.0) Done.append(Key)
    }
    foreach (Key in Done) PendingGuns.rawdelete(Key)

    local Started = []
    foreach (Key, W in WantGuns) {
        if (Key in PendingGuns) continue
        if (W.T.ElapsedTime() > 3.0) { Started.append(Key); continue }
        if (!GunReady(W.Player)) continue
        local Original = (Key in GunSwaps) ? GunSwaps[Key].Original : W.Player.PrimaryID
        if (QueueGun(W.Player, RandomPick(PrimaryIDs))) {
            if (Key in GunSwaps) GunSwaps[Key].T = Timer(true)
            else GunSwaps[Key] <- { Player = W.Player, Original = Original, T = Timer(true) }
            Started.append(Key)
        }
    }
    foreach (Key in Started) WantGuns.rawdelete(Key)

    local Restore = []
    foreach (Key, S in GunSwaps) {
        if (S.T.ElapsedTime() >= Config.RandomGunSeconds && !(Key in PendingGuns)) Restore.append(Key)
    }
    foreach (Key in Restore) {
        local S = GunSwaps[Key]
        if (!ValidEntity(S.Player) || QueueGun(S.Player, S.Original)) GunSwaps.rawdelete(Key)
    }
}

local HostGod = {}
local GodTimer = Timer(true)

local function ClampHp(Value) {
    if (Value < 1) Value = 1
    if (Value > 2000000000) Value = 2000000000
    return Value + 20
}

local function HostSetHp(Player, Value) {
    local Ent = ValidEntity(Player)
    if (!Ent) return
    Ent.DamageComponent.Health = ClampHp(Value)
    print("[TT] " + Player.Name + " hp set to " + Value)
    Notify(Player.Name + " now has " + Value + " HP")
}

local function HostSetGod(Player, Value) {
    local Key = Player.PlayerID.tostring()
    if (Value <= 0) {
        if (Key in HostGod) HostGod.rawdelete(Key)
        Notify(Player.Name + " god mode off")
        return
    }
    HostGod[Key] <- { Player = Player, Value = ClampHp(Value) }
    HostSetHp(Player, Value)
    Notify(Player.Name + " god mode on (" + Value + " HP)")
}

local function RunHostGod() {
    if (!GodTimer.HasElapsed(0.2)) return
    foreach (Key, G in HostGod) {
        local Ent = ValidEntity(G.Player)
        if (Ent && Ent.DamageComponent.Health < G.Value) Ent.DamageComponent.Health = G.Value
    }
}

local function PlayerByID(IDText) {
    foreach (P in Game.GetPlayerList()) {
        if (P && P.PlayerID.tostring() == IDText) return P
    }
    return null
}

local NukeState = null
local LocalNuke = null

local function StartLocalNuke() {
    LocalNuke = { T = Timer(true), Left = -1 }
}

local function NukeTargets() {
    local Out = []
    foreach (P in Game.GetPlayerList()) {
        local Ent = ValidEntity(P)
        if (Ent) Out.append({ Player = P, Ent = Ent })
    }
    foreach (Ent in Game.GetAIList()) {
        if (Ent && Ent.IsValid) Out.append({ Player = null, Ent = Ent })
    }
    return Out
}

local function HostStartNuke(Player) {
    if (NukeState) return
    NukeState = { T = Timer(true), Stage = 0 }
    NotifyAll("NUKE INCOMING from " + Player.Name)
    local Me = Game.GetLocalPlayer()
    foreach (P in Game.GetPlayerList()) {
        if (P && P != Me) SendTo(P, { Type = "nukewarn" })
    }
    StartLocalNuke()
}

local function RunHostNuke() {
    if (!NukeState) return
    local Gone = NukeState.T.ElapsedTime()
    if (NukeState.Stage == 0) {
        if (Gone < Config.NukeCountdown) return
        NukeState.Stage = 1
        foreach (T in NukeTargets()) {
            if (T.Player) FlashScreenFor(T.Player)
            if (Config.AllowLethal) {
                if (T.Player) {
                    local Key = T.Player.PlayerID.tostring()
                    if (Key in HostGod) HostGod.rawdelete(Key)
                }
                try { T.Ent.DamageComponent.Health = 21 } catch (e) {}
            }
        }
    }
    if (Gone < Config.NukeCountdown + 0.4 * NukeState.Stage) return
    local Type = Config.AllowLethal ? Boom.NitroCell : Boom.Flash
    foreach (T in NukeTargets()) ExplodeFor(T.Player, FeetOf(T.Ent), Type)
    NukeState.Stage++
    if (NukeState.Stage > Config.NukeBlasts) NukeState = null
}

local HuntTarget = null

local function HostStartHunt(Player) {
    NotifyAll(Player.Name + " IS BEING HUNTED")
    local Me = Game.GetLocalPlayer()
    local ID = Player.PlayerID.tostring()
    foreach (P in Game.GetPlayerList()) {
        if (!P || P == Player || P.Team == Player.Team) continue
        if (P == Me) {
            HuntTarget = ID
            StartTimed("hunt", Config.HuntSeconds)
        }
        else SendTo(P, { Type = "hunt", ID = ID })
    }
}

local function HostSmiteEnt(Ent, Player) {
    if (!Ent || !Ent.IsValid) return
    if (Player) {
        local Key = Player.PlayerID.tostring()
        if (Key in HostGod) HostGod.rawdelete(Key)
    }
    try { Ent.DamageComponent.Health = 21 } catch (e) {}
    Explode(HeadOf(Ent), Boom.Impact)
}

local function HostDo(Player, Effect) {
    local Ent = ValidEntity(Player)
    if (!Ent) return

    if (Effect == "onehp" || Effect == "heal") {
        SetHealth(Player, Effect)
    } else if (Effect == "flash") {
        ExplodeFor(Player, FaceOf(Player, Ent), Boom.Flash)
        FlashScreenFor(Player)
    } else if (Effect == "nitro") {
        ExplodeFor(Player, FeetOf(Ent), Boom.NitroCell)
    } else if (Effect == "mysterynade") {
        local Lethal = Config.AllowLethal && RandomInt(3) == 0
        ExplodeFor(Player, FeetOf(Ent), Lethal ? RandomPick(LethalNades) : RandomPick(SafeNades))
    } else if (Effect == "smokeparty") {
        local R = 2.5
        for (local i = 0; i < 6; i++) {
            local A = i * 1.0472
            ExplodeFor(Player, Ent.Origin + (Ent.Right * (R * math.cos(A))) + (Ent.Forward * (R * math.sin(A))) + (Ent.Up * 0.2), Boom.Smoke)
        }
    } else if (Effect == "airstrike") {
        for (local i = 0; i < Config.AirstrikeBlasts; i++) {
            local Off = (Ent.Right * RandomFloatRange(-4.0, 4.0)) + (Ent.Forward * RandomFloatRange(-4.0, 4.0))
            local Type = Config.AllowLethal ? Boom.Impact : Boom.Smoke
            Schedule(0.5 * i, Ent.Origin + Off + (Ent.Up * 0.2), Type, Player)
        }
    } else if (Effect == "randomgun") {
        RandomGun(Player)
    } else if (Effect == "nuke") {
        HostStartNuke(Player)
    } else if (Effect == "hunted") {
        HostStartHunt(Player)
    } else if (Effect == "blindenemies") {
        local Count = 0
        foreach (Other in Game.GetPlayerList()) {
            if (!Other || Other == Player || Other.Team == Player.Team) continue
            local OtherEnt = ValidEntity(Other)
            if (OtherEnt && Count < 20) { ExplodeFor(Other, FaceOf(Other, OtherEnt), Boom.Flash); FlashScreenFor(Other); Count++ }
        }
        foreach (AIEnt in Game.GetAIList()) {
            if (AIEnt && AIEnt.IsValid && Count < 20) { Explode(FaceOf(null, AIEnt), Boom.Flash); Count++ }
        }
        print("[TT] flashed " + Count + " enemies")
    }
}

local PendingReqs = []

local function SendToHost(Effect) {
    PendingReqs.append({ Effect = Effect, T = Timer(true) })
    SendTo(null, { Type = "req", Effect = Effect, Ver = ModVersion })
}

local function RunOnHost(Effect) {
    if (Game.IsHost()) HostDo(Game.GetLocalPlayer(), Effect)
    else SendToHost(Effect)
}

local HostMob = {}
local HostNoReload = {}
local GlobalSpeed = 1.0
local SpeedTimer = Timer(true)
local SpeedSendTimer = Timer(true)

local function SpeedOf(Raw) {
    return (Raw * GlobalSpeed).tointeger()
}

local function HostSetMobility(Player, Value, Secs) {
    local Key = Player.PlayerID.tostring()
    if (Value == 100) {
        if (Key in HostMob) HostMob.rawdelete(Key)
        Player.Mobility = SpeedOf(100)
        return
    }
    HostMob[Key] <- { Player = Player, Value = Value, T = Timer(true), Secs = Secs }
    Player.Mobility = SpeedOf(Value)
}

local function RunHostMob() {
    local Done = []
    foreach (Key, M in HostMob) {
        if (!ValidEntity(M.Player)) { Done.append(Key); continue }
        if (M.T.ElapsedTime() >= M.Secs) { M.Player.Mobility = SpeedOf(100); Done.append(Key) }
        else if (M.Player.Mobility != SpeedOf(M.Value)) M.Player.Mobility = SpeedOf(M.Value)
    }
    foreach (Key in Done) HostMob.rawdelete(Key)
}

local function SendSpeedToAll() {
    local Me = Game.GetLocalPlayer()
    foreach (P in Game.GetPlayerList()) {
        if (P && P != Me) SendTo(P, { Type = "speed", Value = GlobalSpeed.tostring() })
    }
}

local function RunHostSpeed() {
    if (!SpeedTimer.HasElapsed(0.25)) return
    local Me = Game.GetLocalPlayer()
    foreach (P in Game.GetPlayerList()) {
        if (!ValidEntity(P) || P == Me) continue
        if (P.PlayerID.tostring() in HostMob) continue
        if (P.Mobility != SpeedOf(100)) P.Mobility = SpeedOf(100)
    }
    if (GlobalSpeed != 1.0 && SpeedSendTimer.HasElapsed(3.0)) SendSpeedToAll()
}

local function HostStartNoReload(Player, Secs) {
    if (!Player || !Player.Weapon) return
    local Key = Player.PlayerID.tostring()
    local W = Player.Weapon
    if (!(Key in HostNoReload)) HostNoReload[Key] <- { Weapon = W, Original = W.AmmoData.ClipCapacity, T = Timer(true), Secs = Secs }
    else HostNoReload[Key].T = Timer(true)
    W.AmmoData.ClipCapacity = 1
}

local function RunHostNoReload() {
    local Done = []
    foreach (Key, N in HostNoReload) {
        if (N.T.ElapsedTime() >= N.Secs) {
            try { N.Weapon.AmmoData.ClipCapacity = N.Original } catch (e) {}
            Done.append(Key)
        }
    }
    foreach (Key in Done) HostNoReload.rawdelete(Key)
}

local function TellHostMobility(Value, Secs) {
    if (!Game.IsHost()) SendTo(null, { Type = "mob", Value = Value, Secs = Secs })
}

local function MoveMe(To) {
    local Me = Game.GetLocalPlayer()
    if (!Me) return
    Me.SetOrigin(To)
    if (!Game.IsHost()) SendTo(null, { Type = "pos", X = To.x, Y = To.y, Z = To.z })
}

local NoReload = null

local function RestoreReload() {
    if (!NoReload) return
    try { NoReload.Weapon.AmmoData.ClipCapacity = NoReload.Original } catch (e) {}
    NoReload = null
    StopTimed("noreload")
}

local function StartNoReload() {
    local Me = Game.GetLocalPlayer()
    if (!Me || !Me.Weapon) return
    local W = Me.Weapon
    if (NoReload && NoReload.Weapon != W) RestoreReload()
    if (!NoReload) NoReload = { Weapon = W, Original = W.AmmoData.ClipCapacity }
    W.AmmoData.ClipCapacity = 1
    StartTimed("noreload", Config.NoReloadSeconds)
    if (!Game.IsHost()) SendTo(null, { Type = "noreload", Secs = Config.NoReloadSeconds })
}

local function IsAlive(Ent) {
    if (!Ent || !Ent.IsValid) return false
    local Alive = true
    try { Alive = Ent.DamageComponent.Health > 20 } catch (e) {}
    return Alive
}

local function ClearSpot(From, To) {
    local Clear = true
    try {
        local Ray = Game.RaycastCharacter(From, To, 1)
        if (Ray.DidHit) Clear = false
    } catch (e) {}
    return Clear
}

local function Teleport() {
    local Me = Game.GetLocalPlayer()
    local MyEnt = ValidEntity(Me)
    if (!MyEnt) return false
    local Targets = []
    foreach (Player in Game.GetPlayerList()) {
        if (Player && Player != Me) {
            local Ent = ValidEntity(Player)
            if (IsAlive(Ent)) Targets.append(Ent)
        }
    }
    foreach (Ent in Game.GetAIList()) {
        if (IsAlive(Ent)) Targets.append(Ent)
    }
    print("[TT] teleport: " + Targets.len() + " live targets")

    for (local Try = 0; Try < 6 && Targets.len() > 0; Try++) {
        local Index = RandomInt(Targets.len() - 1)
        local T = Targets[Index]
        Targets.remove(Index)
        local Centre = T.Origin + (T.Up * 1.0)
        local Offsets = [T.Right * 1.3, T.Right * -1.3, T.Forward * -1.3, T.Forward * 1.3]
        foreach (Off in Offsets) {
            if (!ClearSpot(Centre, Centre + Off)) continue
            local To = T.Origin + Off + (T.Up * 0.3)
            print("[TT] teleport to " + To.x + ", " + To.y + ", " + To.z)
            MoveMe(To)
            return true
        }
    }
    print("[TT] teleport: no clear spot found")
    return false
}

local EspGreen = Color(0.0, 1.0, 0.0, 1.0)
local EspRed = Color(1.0, 0.0, 0.0, 1.0)
local EspClear = Color(0.0, 0.0, 0.0, 0.0)
local EspTimer = Timer(true)

local function EspTargets() {
    local Me = Game.GetLocalPlayer()
    local Out = []
    foreach (Player in Game.GetPlayerList()) {
        if (!Player || Player == Me) continue
        local Ent = ValidEntity(Player)
        if (!Ent) continue
        local Friendly = Me && Player.Team == Me.Team
        Out.append({ Ent = Ent, Col = Friendly ? EspGreen : EspRed, Name = Player.Name })
    }
    foreach (Ent in Game.GetAIList()) {
        if (Ent && Ent.IsValid) Out.append({ Ent = Ent, Col = EspRed, Name = "" })
    }
    return Out
}

local function EspApply() {
    local Count = 0
    foreach (T in EspTargets()) {
        try { T.Ent.SetOutline(T.Col); Count++ } catch (e) { print("[TT] outline failed: " + e) }
    }
    return Count
}

local function EspClearAll() {
    foreach (T in EspTargets()) {
        try { T.Ent.SetOutline(EspClear) } catch (e) {}
    }
}

local EspNoAngles = Vector3(0, 0, 0)

local function EspDraw() {
    foreach (T in EspTargets()) {
        local Base = T.Ent.Origin
        if (Config.EspBoxes) Renderer.Cylinder(Base, EspNoAngles, 0.4, 1.85, 12, T.Col, 2.0)
        if (Config.EspNames) Renderer.Text(T.Name == "" ? "ENEMY" : T.Name, Base + (T.Ent.Up * 2.1), T.Col)
    }
}

local function UpdateEsp() {
    if (!IsTimed("esp")) return
    if (TimedOver("esp")) {
        StopTimed("esp")
        EspClearAll()
        return
    }
    if (EspTimer.HasElapsed(0.5)) EspApply()
    EspDraw()
}

local GodShot = Timer(true)
local GodLeft = -1

local function SetMyGod(Value) {
    local Me = Game.GetLocalPlayer()
    if (!Me) return
    if (Game.IsHost()) HostSetGod(Me, Value)
    else SendTo(null, { Type = "god", Value = Value.tostring() })
}

local function StartGodMode() {
    StartTimed("godmode", Config.GodSeconds)
    StartTimed("esp", Config.GodSeconds)
    EspApply()
    StopTimed("slow")
    StartTimed("zoomies", Config.GodSeconds)
    TellHostMobility(Config.GodMobility, Config.GodSeconds)
    SetMyGod(Config.GodHealth)
    GodLeft = -1
}

local function CanSee(From, To) {
    local Seen = true
    try {
        local Ray = Game.Raycast(From, To, 1)
        if (Ray.DidHit && Ray.Hits.len() > 0 && Ray.Hits[0].Origin.Distance(To) > 1.0) Seen = false
    } catch (e) {}
    return Seen
}

local function GodAimTarget() {
    local Me = Game.GetLocalPlayer()
    local MyEnt = ValidEntity(Me)
    if (!MyEnt) return null
    local Eye = HeadOf(MyEnt)
    local Dir = Me.Forward.Normalize()
    local MinDot = math.cos(Config.GodAimDegrees * 0.0174533)
    local Best = null
    local BestDot = MinDot
    local Cands = []
    foreach (P in Game.GetPlayerList()) {
        if (!P || P == Me || P.Team == Me.Team) continue
        local Ent = ValidEntity(P)
        if (IsAlive(Ent)) Cands.append({ Player = P, Ent = Ent })
    }
    foreach (Ent in Game.GetAIList()) {
        if (IsAlive(Ent)) Cands.append({ Player = null, Ent = Ent })
    }
    foreach (C in Cands) {
        local Chest = C.Ent.Origin + (C.Ent.Up * 1.2)
        local To = Chest - Eye
        local Dist = To.Length()
        if (Dist < 0.5 || Dist > Config.GodRange) continue
        local D = To.Normalize().Dot(Dir)
        if (D < BestDot) continue
        if (!CanSee(Eye, Chest)) continue
        BestDot = D
        Best = C
    }
    return Best
}

local function UpdateGodMode() {
    if (!IsTimed("godmode")) {
        if (TopText.Active && !LocalNuke) TopText.Active = false
        return
    }
    if (TimedOver("godmode")) {
        StopTimed("godmode")
        SetMyGod(0)
        TopText.Active = false
        Notify("God mode over")
        return
    }
    local Left = (Config.GodSeconds - Timed["godmode"].T.ElapsedTime()).tointeger() + 1
    if (Left != GodLeft && !LocalNuke) {
        GodLeft = Left
        local Size = Renderer.DisplaySize()
        TopText.Position = Vector2(Size.x * 0.5, Size.y * 0.11)
        TopText.Color = Color.RGB(255, 215, 0, 255)
        TopText.Text = "GOD MODE " + Left
        TopText.Active = true
    }
    if (!IsKeyDown("LeftMouse") || GodShot.ElapsedTime() < Config.GodShotGap) return
    local T = GodAimTarget()
    if (!T) return
    GodShot = Timer(true)
    if (Game.IsHost()) HostSmiteEnt(T.Ent, T.Player)
    else if (T.Player) SendTo(null, { Type = "smite", ID = T.Player.PlayerID.tostring() })
}

local HuntRed = Color(1.0, 0.1, 0.1, 1.0)

local function UpdateHunt() {
    if (!IsTimed("hunt")) return
    local Target = HuntTarget ? PlayerByID(HuntTarget) : null
    local Ent = ValidEntity(Target)
    if (TimedOver("hunt")) {
        StopTimed("hunt")
        if (Ent && !IsTimed("esp")) {
            try { Ent.SetOutline(EspClear) } catch (e) {}
        }
        HuntTarget = null
        return
    }
    if (!Ent) return
    if (EspTimer.HasElapsed(0.5)) {
        try { Ent.SetOutline(HuntRed) } catch (e) {}
    }
    Renderer.Cylinder(Ent.Origin, EspNoAngles, 0.45, 1.9, 12, HuntRed, 3.0)
    Renderer.Text("HUNT " + Target.Name, Ent.Origin + (Ent.Up * 2.2), HuntRed)
}

local function UpdateLocalNuke() {
    if (!LocalNuke) return
    local Left = Config.NukeCountdown - LocalNuke.T.ElapsedTime().tointeger()
    if (Left <= 0) {
        LocalNuke = null
        TopText.Active = false
        GodLeft = -1
        return
    }
    if (Left == LocalNuke.Left) return
    LocalNuke.Left = Left
    local Size = Renderer.DisplaySize()
    TopText.Position = Vector2(Size.x * 0.5, Size.y * 0.11)
    TopText.Color = Color.RGB(255, 40, 40, 255)
    TopText.Text = "NUKE IN " + Left
    TopText.Active = true
}

local BombState = null

local function LocalDo(Effect) {
    local Me = Game.GetLocalPlayer()
    local MyEnt = ValidEntity(Me)
    if (!MyEnt) return

    if (Effect == "slow") {
        StopTimed("zoomies")
        StartTimed("slow", Config.SlowSeconds)
        TellHostMobility(Config.SlowMobility, Config.SlowSeconds)
    } else if (Effect == "zoomies") {
        StopTimed("slow")
        StartTimed("zoomies", Config.ZoomiesSeconds)
        TellHostMobility(Config.ZoomiesMobility, Config.ZoomiesSeconds)
    } else if (Effect == "launch") {
        MoveMe(MyEnt.Origin + (MyEnt.Up * Config.LaunchHeight))
    } else if (Effect == "blackout") {
        StopTimed("disco")
        StartTimed("blackout", Config.BlackoutSeconds)
    } else if (Effect == "disco") {
        StopTimed("blackout")
        StartTimed("disco", Config.DiscoSeconds)
    } else if (Effect == "hudoff") {
        try { Game.SetIsUIDisabled(true) } catch (e) { print("[TT] hud toggle failed: " + e) }
        StartTimed("hudoff", Config.HudOffSeconds)
    } else if (Effect == "noreload") {
        StartNoReload()
    } else if (Effect == "teleport") {
        if (!Teleport()) MoveMe(MyEnt.Origin + (MyEnt.Up * Config.LaunchHeight))
    } else if (Effect == "esp") {
        StartTimed("esp", Config.EspSeconds)
        print("[TT] esp outlined " + EspApply() + " targets")
    } else if (Effect == "godmode") {
        StartGodMode()
    } else if (Effect == "bomb") {
        if (!BombState) BombState = { T = Timer(true), Left = Config.BombCountdown }
    }
}

local function Announce(Effect) {
    local Label = (Effect in Labels) ? Labels[Effect] : Effect.toupper()
    ShowBanner(Label, 2.5)
    Notify("Gift: " + Label)
}

local function CheckPendingReqs() {
    if (PendingReqs.len() == 0) return
    local Keep = []
    foreach (R in PendingReqs) {
        if (R.T.ElapsedTime() < 2.5) { Keep.append(R); continue }
        print("[TT net] host never answered " + R.Effect)
        Notify("Host didn't answer: " + R.Effect + ". Is the host on TikTok Chaos " + ModVersion + "?")
    }
    PendingReqs = Keep
}

local function Trigger(Effect) {
    if (Effect == "bomb" && !Config.AllowLethal) return
    Announce(Effect)
    if (Effect == "flash" && !Game.IsHost()) StartFlashScreen()
    if (Effect in HostEffects) RunOnHost(Effect)
    else LocalDo(Effect)
}

local function FindPlayer(Name) {
    local Me = Game.GetLocalPlayer()
    local Wanted = Name.tolower()
    local Fallback = null
    foreach (Player in Game.GetPlayerList()) {
        if (!Player || Player == Me) continue
        if (Wanted != "" && Player.Name.tolower() == Wanted) return Player
        if (!Fallback) Fallback = Player
    }
    return Wanted == "" ? Fallback : null
}

local function TriggerOn(Player, Effect) {
    if (!Game.IsHost() || !Player) return
    if (Effect in HostEffects) HostDo(Player, Effect)
    else SendNetworkTable(NetName, { Type = "local", Effect = Effect }, Player)
}

local function OnNetwork(Name, Table, Sender) {
    if (Name != NetName) return
    NetLog("got " + Table.Type + " from " + (Sender ? Sender.Name : "?"))
    local Host = Game.IsHost()

    if (Host && Table.Type == "sethp") {
        HostSetHp(Sender, Table.Value.tointeger())
    } else if (Host && Table.Type == "god") {
        HostSetGod(Sender, Table.Value.tointeger())
    } else if (Host && Table.Type == "req") {
        local Ver = ("Ver" in Table) ? Table.Ver : "old"
        if (Ver != ModVersion) Notify((Sender ? Sender.Name : "A player") + " has TikTok Chaos " + Ver + ", you have " + ModVersion + ". Update both!")
        if (Table.Effect in HostEffects) HostDo(Sender, Table.Effect)
        SendTo(Sender, { Type = "ack", Effect = Table.Effect })
    } else if (Host && Table.Type == "mob") {
        HostSetMobility(Sender, Table.Value, Table.Secs)
    } else if (Host && Table.Type == "pos") {
        if (Sender) Sender.SetOrigin(Vector3(Table.X, Table.Y, Table.Z))
    } else if (Host && Table.Type == "noreload") {
        HostStartNoReload(Sender, Table.Secs)
    } else if (Host && Table.Type == "ping") {
        SendTo(Sender, { Type = "pong", Sent = Table.Sent })
    } else if (Host && Table.Type == "smite") {
        local Target = PlayerByID(Table.ID)
        if (Target && Sender) {
            print("[TT] smite " + Target.Name + " by " + Sender.Name)
            HostSmiteEnt(ValidEntity(Target), Target)
        }
    } else if (!Host && Table.Type == "speed") {
        GlobalSpeed = Table.Value.tofloat()
    } else if (Table.Type == "nukewarn") {
        StartLocalNuke()
    } else if (Table.Type == "hunt") {
        HuntTarget = Table.ID
        StartTimed("hunt", Config.HuntSeconds)
    } else if (Table.Type == "local") {
        Announce(Table.Effect)
        LocalDo(Table.Effect)
    } else if (Table.Type == "boom") {
        Explode(Vector3(Table.X, Table.Y, Table.Z), Table.Kind)
    } else if (Table.Type == "flashfx") {
        StartFlashScreen()
    } else if (Table.Type == "gun") {
        if (Config.MirrorGunToClient) MirrorGun(Table.ID)
    } else if (Table.Type == "ack") {
        foreach (i, R in PendingReqs) {
            if (R.Effect == Table.Effect) { PendingReqs.remove(i); break }
        }
        print("[TT net] host did " + Table.Effect)
    } else if (Table.Type == "pong") {
        print("[TT net] host replied in " + (EngineTime() - Table.Sent) + "s")
    }
}

local LastKey = {}

local function OnGiftKey(Key) {
    if (Key in LastKey && LastKey[Key].ElapsedTime() < Config.KeyDebounce) return
    LastKey[Key] <- Timer(true)
    if (Key in Singles) Trigger(Singles[Key])
}

local DiscoTimer = Timer(true)
local HealthTimer = Timer(true)

local function UpdateScreen() {
    local Size = Renderer.DisplaySize()
    Shade.Size = Size

    if (IsTimed("flashfx")) {
        local Gone = Timed["flashfx"].T.ElapsedTime()
        if (Gone >= Config.FlashHold + Config.FlashFade) { StopTimed("flashfx"); Shade.Active = false }
        else {
            local A = 255
            if (Gone > Config.FlashHold) A = (255 * (1.0 - (Gone - Config.FlashHold) / Config.FlashFade)).tointeger()
            if (A < 0) A = 0
            Shade.Color = Color.RGB(255, 255, 255, A)
            Shade.Active = true
        }
    } else if (IsTimed("blackout")) {
        if (TimedOver("blackout")) { StopTimed("blackout"); Shade.Active = false }
        else { Shade.Color = Color.RGB(0, 0, 0, 255); Shade.Active = true }
    } else if (IsTimed("disco")) {
        if (TimedOver("disco")) { StopTimed("disco"); Shade.Active = false }
        else {
            if (DiscoTimer.HasElapsed(0.15)) Shade.Color = Color.RGB(RandomInt(255), RandomInt(255), RandomInt(255), 110)
            Shade.Active = true
        }
    } else {
        Shade.Active = false
    }

    if (BannerText.Active && !BombState && BannerTimer.ElapsedTime() >= BannerSeconds) BannerText.Active = false
}

local function UpdateMovement() {
    local Me = Game.GetLocalPlayer()
    if (!Me || !ValidEntity(Me)) return
    local Want = SpeedOf(100)
    if (IsTimed("slow")) {
        if (TimedOver("slow")) { StopTimed("slow"); TellHostMobility(100, 0.0) }
        else Want = SpeedOf(Config.SlowMobility)
    } else if (IsTimed("zoomies")) {
        if (TimedOver("zoomies")) { StopTimed("zoomies"); TellHostMobility(100, 0.0) }
        else Want = SpeedOf(IsTimed("godmode") ? Config.GodMobility : Config.ZoomiesMobility)
    }
    if (Me.Mobility != Want) Me.Mobility = Want
}

local function UpdateMisc() {
    if (TimedOver("hudoff")) {
        StopTimed("hudoff")
        try { Game.SetIsUIDisabled(false) } catch (e) {}
    }
    if (TimedOver("noreload")) RestoreReload()

    if (BombState) {
        local Left = Config.BombCountdown - BombState.T.ElapsedTime().tointeger()
        if (Left > 0) {
            if (Left != BombState.Left || !BannerText.Active) {
                BombState.Left = Left
                local Size = Renderer.DisplaySize()
                BannerText.Position = Vector2(Size.x * 0.5, Size.y * 0.24)
                BannerText.Text = "BOMB IN " + Left
                BannerText.Active = true
            }
        } else {
            BombState = null
            BannerText.Active = false
            RunOnHost("nitro")
        }
    }
}

local function Tick() {
    LastTick = EngineTime()
    if (HealthTimer.HasElapsed(0.5)) TrackMaxHealth()
    RunScheduled()
    if (Game.IsHost()) {
        RunGuns()
        RunHostMob()
        RunHostNoReload()
        RunHostGod()
        RunHostNuke()
        RunHostSpeed()
    }
    RunLocalGun()
    if (!Game.IsHost()) CheckPendingReqs()
    UpdateScreen()
    UpdateMovement()
    UpdateMisc()
    UpdateEsp()
    UpdateGodMode()
    UpdateHunt()
    UpdateLocalNuke()
}

local function ResetAll() {
    if (IsTimed("esp")) EspClearAll()
    Timed = {}
    Scheduled = []
    GunSwaps = {}
    PendingGuns = {}
    HostMob = {}
    HostNoReload = {}
    LocalGun = null
    MaxHealthSeen = {}
    NoReload = null
    BombState = null
    WantGuns = {}
    NukeState = null
    LocalNuke = null
    HuntTarget = null
    TopText.Active = false
    Shade.Active = false
    BannerText.Active = false
    try { Game.SetIsUIDisabled(false) } catch (e) {}
}

local function OnRoundStart(WorldID) {
    ResetAll()
    if (EngineTime() - LastTick > 1.0) {
        AddCallback_Update(Tick)
        AddCallback_NetworkTable(OnNetwork)
    }
}

local function MakeKeyHandler(Key) {
    return function() { OnGiftKey(Key) }
}

local function MakeCommand(Effect) {
    return function(Args) { Trigger(Effect) }
}

local function CmdGifts(Args) {
    foreach (Key in KeyOrder) if (Key in Singles) print("[TT] " + Key + " = " + Labels[Singles[Key]])
}

local function CmdFriend(Args) {
    if (Args.len() < 1) { print("[TT] usage: tt_friend <effect> [name]"); return }
    local Target = FindPlayer(Args.len() > 1 ? Args[1] : "")
    if (!Target) { print("[TT] no other player found"); return }
    print("[TT] " + Args[0] + " on " + Target.Name)
    TriggerOn(Target, Args[0])
}

local function CmdExplode(Args) {
    local Ent = ValidEntity(Game.GetLocalPlayer())
    if (!Ent || Args.len() < 1) { print("[TT] usage: tt_explode <number>"); return }
    Explode(Ent.Origin + (Ent.Forward * 4.0) + (Ent.Up * 0.2), Args[0].tointeger())
}

local function HpCommand(Args, Kind, Usage) {
    if (Args.len() < 1) { print("[TT] usage: " + Usage); return }
    local Value = 0
    try { Value = Args[0].tointeger() } catch (e) { print("[TT] not a number: " + Args[0]); return }
    if (Args.len() > 1) {
        if (!Game.IsHost()) { print("[TT] only the host can set someone else's hp"); return }
        local Target = FindPlayer(Args[1])
        if (!Target) { print("[TT] no player found"); return }
        if (Kind == "god") HostSetGod(Target, Value)
        else HostSetHp(Target, Value)
        return
    }
    if (Game.IsHost()) {
        local Me = Game.GetLocalPlayer()
        if (Kind == "god") HostSetGod(Me, Value)
        else HostSetHp(Me, Value)
    }
    else SendTo(null, { Type = Kind, Value = Value.tostring() })
}

local function CmdHp(Args) { HpCommand(Args, "sethp", "tt_hp <amount> [name]") }
local function CmdGod(Args) { HpCommand(Args, "god", "tt_god <amount, 0 = off> [name]") }

local function CmdSpeed(Args) {
    if (Args.len() < 1) { print("[TT] game speed is x" + GlobalSpeed + ". Usage: tt_speed <multiplier>, 1 = normal"); return }
    if (!Game.IsHost()) { print("[TT] only the host can change the game speed"); return }
    local Value = 1.0
    try { Value = Args[0].tofloat() } catch (e) { print("[TT] not a number: " + Args[0]); return }
    if (Value < 0.1) Value = 0.1
    if (Value > 10.0) Value = 10.0
    GlobalSpeed = Value
    SendSpeedToAll()
    NotifyAll("Game speed x" + Value)
    print("[TT] game speed set to x" + Value)
}

local function CmdNetTest(Args) {
    if (Game.IsHost()) { print("[TT net] you are the host, run this on a client"); return }
    SendTo(null, { Type = "ping", Sent = EngineTime() })
}

local function CmdDebug(Args) {
    local Me = Game.GetLocalPlayer()
    if (!Me) { print("[TT] no local player"); return }
    local Ent = ValidEntity(Me)
    print("[TT] host: " + Game.IsHost() + " | name: " + Me.Name + " | mobility: " + Me.Mobility)
    if (Ent) print("[TT] health: " + Ent.DamageComponent.Health)
    if (Me.Weapon) print("[TT] weapon: " + Me.Weapon.Name + " | primary id: " + Me.PrimaryID)
}

AddCallback_Update(Tick)
AddCallback_NetworkTable(OnNetwork)
AddCallback_RoundStart(OnRoundStart)

foreach (Effect, Label in Labels) RegisterCommand(MakeCommand(Effect), "tt_" + Effect, "", "Gift: " + Label)
RegisterCommand(CmdGifts, "tt_gifts", "", "List gift keys")
RegisterCommand(CmdFriend, "tt_friend", "<effect> [name]", "Host only: hit another player with an effect")
RegisterCommand(CmdExplode, "tt_explode", "<number>", "Spawn explosion type N in front of you")
RegisterCommand(CmdHp, "tt_hp", "<amount> [name]", "Set HP (e.g. tt_hp 100000)")
RegisterCommand(CmdGod, "tt_god", "<amount> [name]", "Keep HP topped up at amount; tt_god 0 turns it off")
RegisterCommand(CmdSpeed, "tt_speed", "<multiplier>", "Host only: everyone's movement speed, 1 = normal, 2 = double")
RegisterCommand(CmdNetTest, "tt_nettest", "", "Client only: check messages reach the host and come back")
RegisterCommand(CmdDebug, "tt_debug", "", "Show health, weapon and host info")

if (Config.GiftKeys) {
    foreach (Key in KeyOrder) {
    try { RegisterKeybind(Key, MakeKeyHandler(Key)) } catch (e) { print("[TT] could not bind key " + Key + ": " + e) }
}
}

print("TikTok Chaos " + ModVersion + " loaded - type tt_gifts for the key list")
