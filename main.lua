-- LyricDriver v38: manual player + full auto-music profile for global and every boss + song order + next/prev keys
-- v38: lyric line follows playback position (seek/loop/stale start), credits filtered, one-line font fitting by Font property
-- Resolve the mod folder from this script's own path.
-- This keeps the public build portable: no machine-specific drive or folder names.
local function detect_mod_dir()
    local source = ""
    if debug and debug.getinfo then
        local info = debug.getinfo(1, "S")
        if info and info.source then source = info.source end
    end
    if source:sub(1, 1) == "@" then source = source:sub(2) end
    local dir = source:match("^(.*)[\\/][^\\/]+$")
    if not dir then
        local p = package.path or ""
        dir = p:match("^(.-)[\\/]%?%.lua")
    end
    dir = (dir or "."):gsub("[\\/]+$", "")
    local mod = dir:match("^(.*)[\\/]Scripts$")
    return mod or dir
end
local MOD_DIR = detect_mod_dir()
local MUSIC_DIR = MOD_DIR .. [[\Music]]
local LOG = MOD_DIR .. [[\driver.log]]
local CONFIG_PATH = MOD_DIR .. [[\LyricDriver.config.json]]
local DESCRIPTOR_PATH = MOD_DIR .. [[\LyricDriver.modsmenu.json]]
local PROFILES_PATH = MOD_DIR .. [[\LyricDriver.profiles.json]]
local SONGS_PATH = MUSIC_DIR .. [[\songs.txt]]
local CURRENT_LRC = MUSIC_DIR .. [[\current.lrc]]
local SETTINGS_PATH = MUSIC_DIR .. [[\settings.txt]]
local COMMAND_PATH = MUSIC_DIR .. [[\command.txt]]
local STATUS_PATH = MUSIC_DIR .. [[\status.txt]]
local ALIVE_PATH = MUSIC_DIR .. [[\alive.txt]]
local HEARTBEAT_PATH = MUSIC_DIR .. [[\heartbeat.txt]]
local MUSIC_BACKUP = MUSIC_DIR .. [[\music_backup.txt]]
local LABELS_PATH = MUSIC_DIR .. [[\labels.txt]]
local PLAYER_URL = "file:///" .. (MOD_DIR .. "/Music/LyricPlayer.exe"):gsub("\\", "/"):gsub(" ", "%%20")
local WIDGET_CLASS_PATH = "/Game/PBZContent/Blueprint/FlowGraph/UI/WBP_LyricSubtitle.WBP_LyricSubtitle_C"

local SONGS = {}
local BOSSES = {
    { zh = "癫狂暴徒铁杀", cls = "BP_Monster_MobMan_Elite_C" },
    { zh = "横刀：毕峰", cls = "BP_Monster_GreatBladeMan_C" },
    { zh = "红衣女剑客", cls = "BP_Monster_EMei_Sword_Top_C" },
    { zh = "剑痴：花千笑", cls = "BP_Monster_HuaQianXIao_C" },
    { zh = "昆仑叛教者：荒行子", cls = "BP_Monster_MBoss_C" },
    { zh = "火流星：磷火意识", cls = "BP_Monster_GuiChai_Red_P2_C" },
    { zh = "雷当：独臂虎", cls = "BP_Monster_LeiDang_P2_C" },
    { zh = "梦差：冷荼", cls = "BP_Monster_LengTu_C" },
    { zh = "暗魔天堡之主：魔渊", cls = "BP_Monster_MoTian_C" },
    { zh = "组织少主：沐小葵", cls = "BP_Monster_MuXiaoKui_C" },
    { zh = "沐小葵：铁玉女王", cls = "BP_Monster_MuXiaoKui_P2_C" },
    { zh = "三张脸的诡异魔偶", cls = "BP_Monster_YuCong_FirstTime_C" },
    { zh = "救苦救难梦华圣母娘娘", cls = "BP_Monster_MengHua_C" },
    { zh = "力者：石破天惊之态", cls = "BP_Monster_PowerMan_P2_C" },
    { zh = "巨锤客：万钧", cls = "BP_Monster_WanJun_JinGua_C" },
    { zh = "舞狮尊主：烈焰", cls = "BP_Monster_LionDancer_P2_C" },
    { zh = "吞噬尸体的小雪", cls = "BP_Monster_XiaoXue_C" },
    { zh = "新娘阿花", cls = "BP_Monster_AHua_GuiTouDao_C" },
    { zh = "十二号.偃月刀偶“玉鼎”", cls = "BP_Monster_FemaleVessel_YuDing_C" },
    { zh = "少主护卫：玉妖", cls = "BP_Monster_Yuu_C" },
    { zh = "长鸿：雷电枪骑", cls = "BP_Monster_ChangHong_P2_C" },
    { zh = "火刀：祝原", cls = "BP_Monster_HuoDaoDuiZhang_C" },
    { zh = "猎杀者：追命（序章版）", cls = "BP_Monster_HookMan_HorseCartCombat_C" },
    { zh = "龙体左殇", cls = "BP_Monster_ZuoShang_P2_C" },
    { zh = "组织冥主：左殇", cls = "BP_Monster_ZuoShang_C" },
    { zh = "少年左殇", cls = "BP_Monster_ZuoShang_Young_Tutorial_C" },
    { zh = "组织冥主：左殇（银发）", cls = "BP_Monster_ZuoShang_Ending_C" },
    { zh = "七星剑阵：大师兄", cls = "BP_Monster_HuaShan_Blue_C" },
    { zh = "疯婆子奎艳艳", cls = "BP_Monster_YanYan_Club_C" },
    { zh = "悲痛欲绝的阿瑾", cls = "BP_Monster_HuaShan_RedTroop_BigBro_C" },
    { zh = "天玄派：毕远掌门残躯", cls = "BP_Monster_BiYuan_C" },
    { zh = "苦叶寺：碧海大师残躯", cls = "BP_Monster_CanQu_BiHai_C" },
    { zh = "痴狂暴徒：残钢", cls = "BP_Monster_MobMan_Elite_Sword_C" },
    { zh = "操偶师：荡秽", cls = "BP_Monster_Danghui_C" },
    { zh = "独眼弓客", cls = "BP_Monster_DuYanBoss_C" },
    { zh = "鬼差高手：断肠", cls = "BP_Monster_GuiChai_Cyan_ShuangYue_C" },
    { zh = "风雪刀客", cls = "BP_Monster_FengXueDaoKe_C" },
    { zh = "鬼差高手：勾魂", cls = "BP_Monster_GuiChai_Yellow_ShuangGou_C" },
    { zh = "鬼差队长：火流星", cls = "BP_Monster_GuiChai_Red_C" },
    { zh = "“玉琮”：寒冰", cls = "BP_Monster_YuCong_Bing_C" },
    { zh = "灭法之法：寒岁", cls = "BP_Monster_QiShu_Bing_C" },
    { zh = "“玉琮”：混沌", cls = "BP_Monster_YuCong_HunDun_C" },
    { zh = "亡命徒：荆野", cls = "BP_Monster_JingYe_C" },
    { zh = "组织高手：雷当", cls = "BP_Monster_LeiDang_C" },
    { zh = "软剑乌冷霜", cls = "BP_Monster_WuLengShuang_C" },
    { zh = "斧老大：彭猛", cls = "BP_Monster_PengMeng_Axe_C" },
    { zh = "活人偶清道夫", cls = "BP_Monster_Scavenger_C" },
    { zh = "守门人拙壁", cls = "BP_Monster_Zhuobi_C" },
    { zh = "水行帮主：游龙", cls = "BP_Monster_YouLong_SecondBrother_C" },
    { zh = "少主护卫：铁鬼", cls = "BP_Monster_TieGui_C" },
    { zh = "拳痴：铁狂", cls = "BP_Monster_LuanShi_C" },
    { zh = "女妖骨婉约", cls = "BP_Monster_GuWanYue_C" },
    { zh = "堕落将军武轩", cls = "BP_Monster_WuXuan_C" },
    { zh = "白赤练：献祭之蛇", cls = "BP_Monster_ChiLian_P2_C" },
    { zh = "神医：谢秋冬", cls = "BP_Monster_Maddoctor_Elite_C" },
    { zh = "琴女烟千岁", cls = "BP_Monster_YanQianSui_C" },
    { zh = "灭法之法：炎茹", cls = "BP_Monster_QiShu_Huo_C" },
    { zh = "发狂的水行帮主：游龙", cls = "BP_Monster_YouLong_Harpoon_C" },
    { zh = "廿一号.剑偶：“玉璧”", cls = "BP_Monster_YuBi_C" },
    { zh = "三号.乐师偶：“玉瓒”", cls = "BP_Monster_FemaleVessel_YuZan_C" },
    { zh = "卅四号.混沌魔偶：“玉琮”", cls = "BP_Monster_YuCong_P1_C" },
    { zh = "鬼差高手：斩骑", cls = "BP_Monster_GuiChai_Yellow_MoDao_C" },
    { zh = "组织高手：长鸿", cls = "BP_Monster_ChangHong_Spear_C" },
    { zh = "追命：六绝凶镰", cls = "BP_Monster_HookMan_P2_C" },
    { zh = "白赤练", label = "双蛇夫人：白赤练", cls = "BP_Monster_ChiLian_C" },
    { zh = "烈焰", label = "舞狮尊主：烈焰（基础）", cls = "BP_Monster_LionDancer_C" },
    { zh = "大师兄：绝望剑意", label = "大师兄的绝望剑意", cls = "BP_Monster_HuaShan_JianOu_C" },
    { zh = "荒行子：撕裂锯轮", cls = "BP_Monster_MBossVariants_C" },
    { zh = "呜呜呜", label = "幽怨女娃：呜呜呜（第十章·戏梦山庄）", cls = "BP_Monster_DaTouWaWa_WuWuWu_C" },
    { zh = "囚锋", label = "赤影骨刃：囚锋", cls = "BP_Monster_YingMei_Cyan_C" },
    { zh = "玉琮", label = "卅四号·混沌魔偶：玉琮（基础）", cls = "BP_Monster_YuCong_C" },
    { zh = "力者", label = "力者和锯者", cls = "BP_Monster_PowerMan_C" },
    { zh = "虚空", cls = "BP_Monster_XuKong_C" },
    { zh = "雷婷", label = "灭法之法：雷婷", cls = "BP_Monster_QiShu_Lei_C" },
    { zh = "蛊鹤", label = "灭法之法：蛊鹤", cls = "BP_Monster_QiShu_Du_C" },
    { zh = "玉面郎君", cls = "BP_Monster_JadeMaskMan_C" },
}

local function bossKey(i) return string.format("bossSong_%02d", i) end
local function orderKey(i) return string.format("order_%02d", i) end

-- Full auto-music profile fields. The global profile and every boss share the
-- same shape; "cur*" keys below are only the menu's view of the selected profile.
local PROFILE_FIELDS = {
    { prop = "enabled",       global = "autoEnabled",         boss = "bossEnabled_%02d" },
    { prop = "selfLow",       global = "autoSelfLowSong",     boss = "bossSelfLow_%02d" },
    { prop = "selfDeath",     global = "autoSelfDeathSong",   boss = "bossSelfDeath_%02d" },
    { prop = "selfThreshold", global = "autoSelfThreshold",   boss = "bossSelfThreshold_%02d" },
    { prop = "bossLow",       global = "autoBossLowSong",     boss = "bossSong_%02d" },
    { prop = "bossDeath",     global = "autoBossDeathSong",   boss = "bossBossDeath_%02d" },
    { prop = "bossThreshold", global = "autoBossThreshold",   boss = "bossBossThreshold_%02d" },
    { prop = "bossDelay",     global = "autoBossDeathDelay",  boss = "bossBossDelay_%02d" },
    { prop = "interrupt",     global = "autoInterruptManual", boss = "bossInterrupt_%02d" },
    { prop = "restore",       global = "autoRestoreManual",   boss = "bossRestore_%02d" },
    { prop = "priority",      global = "autoPriority",        boss = "bossPriority_%02d" },
}

local DEFAULT_PROFILE = {
    autoEnabled = false,
    autoSelfLowSong = "",
    autoBossLowSong = "",
    autoSelfDeathSong = "",
    autoBossDeathSong = "",
    autoInterruptManual = false,
    autoRestoreManual = true,
    autoPriority = "boss",
    autoSelfThreshold = 40,
    autoBossThreshold = 25,
    autoBossDeathDelay = 5,
}

local PROFILE_DATA = nil
local PROFILE_DIRTY = false
local CONFIG_MIGRATION_DIRTY = false

local CURRENT_FIELDS = {
    { cur = "curEnabled",       prop = "enabled" },
    { cur = "curSelfLow",       prop = "selfLow" },
    { cur = "curSelfDeath",     prop = "selfDeath" },
    { cur = "curSelfThreshold", prop = "selfThreshold" },
    { cur = "bossSongCurrent",  prop = "bossLow" },
    { cur = "curBossDeath",     prop = "bossDeath" },
    { cur = "curBossThreshold", prop = "bossThreshold" },
    { cur = "curBossDelay",     prop = "bossDelay" },
    { cur = "curInterrupt",     prop = "interrupt" },
    { cur = "curRestore",       prop = "restore" },
    { cur = "curPriority",      prop = "priority" },
}

local PROFILE_BY_PROP = {}
for _, f in ipairs(PROFILE_FIELDS) do PROFILE_BY_PROP[f.prop] = f end

local function profileKey(field, idx)
    if idx then return string.format(field.boss, idx) end
    return field.global
end

local function selectedProfileIdx(c)
    if c.bossPick == "__global__" then return nil end
    local n = tonumber(c.bossPick)
    if not n then return nil end
    n = math.floor(n)
    if n < 1 or n > #BOSSES then return nil end
    return n
end

local function profileFor(c, idx)
    local p = { idx = idx }
    local data = PROFILE_DATA or DEFAULT_PROFILE
    for _, f in ipairs(PROFILE_FIELDS) do
        local v = data[profileKey(f, idx)]
        if v == nil then v = data[f.global] end
        p[f.prop] = v
    end
    return p
end

local DEFAULT_CFG = {
    playing = false, organize = false, song = "", volume = 100, loop = false,
    playMode = "order",
    muteGameMusic = true, showLyrics = true, offsetMs = 0,
    playKey = "N", stopKey = "F9", nextKey = "B", prevKey = "None",
    playPad1 = "None", playPad2 = "None",
    stopPad1 = "None", stopPad2 = "None",
    nextPad1 = "None", nextPad2 = "None",
    prevPad1 = "None", prevPad2 = "None",
    openMusicFolder = false,
    bossPick = "__global__",
    bossSongCurrent = "",
    curEnabled = false,
    curSelfLow = "",
    curSelfDeath = "",
    curSelfThreshold = 40,
    curBossDeath = "",
    curBossThreshold = 25,
    curBossDelay = 5,
    curInterrupt = false,
    curRestore = true,
    curPriority = "boss",
}

pcall(math.randomseed, os.time())

local function stamp()
    local ok, s = pcall(os.date, "[%Y-%m-%d %H:%M:%S] ")
    if ok then return s end
    return ""
end
local function log(line)
    line = tostring(line):gsub("[\r\n]+", " ")
    print("[LyricDriver] " .. line .. "\n")
    local f = io.open(LOG, "a")
    if f then f:write(stamp() .. line .. "\n"); f:close() end
end
local function fullName(o)
    if not o then return "" end
    local ok, n = pcall(function() return o:GetFullName() end)
    if ok and n ~= nil then return tostring(n) end
    return ""
end
local function isValid(o)
    if not o then return false end
    local ok, v = pcall(function() return o:IsValid() end)
    if not ok or v == nil then return false end
    return v and true or false
end

-- ---------- clock ----------
local GS_PATH = "/Script/Engine.Default__GameplayStatics"
local CLOCK_SRC = nil
local function nowSeconds(pc)
    local gs = StaticFindObject(GS_PATH)
    if gs and pc then
        local ok, t = pcall(function() return gs:GetRealTimeSeconds(pc) end)
        if ok and type(t) == "number" then
            if CLOCK_SRC ~= "real" then CLOCK_SRC = "real"; log("clock source: GetRealTimeSeconds") end
            return t
        end
    end
    if CLOCK_SRC ~= "osclock" then CLOCK_SRC = "osclock"; log("clock source: os.clock (fallback)") end
    return os.clock()
end

-- ---------- file helpers ----------
local function writeFile(p, text)
    local f = io.open(p, "w")
    if not f then return false end
    f:write(text); f:close(); return true
end
local function readFile(p)
    local f = io.open(p, "r")
    if not f then return nil end
    local s = f:read("*a"); f:close()
    return s
end
local function removeFile(p) pcall(os.remove, p) end
local function jsonEscape(s)
    return (tostring(s):gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("[\r\n\t]", " "))
end

-- ---------- config (flat JSON) ----------
local function utf8Char(code)
    if code < 0x80 then return string.char(code) end
    if code < 0x800 then return string.char(0xC0 + math.floor(code / 0x40), 0x80 + code % 0x40) end
    if code < 0x10000 then
        return string.char(0xE0 + math.floor(code / 0x1000), 0x80 + math.floor(code / 0x40) % 0x40, 0x80 + code % 0x40)
    end
    return string.char(0xF0 + math.floor(code / 0x40000), 0x80 + math.floor(code / 0x1000) % 0x40,
        0x80 + math.floor(code / 0x40) % 0x40, 0x80 + code % 0x40)
end

local function parseFlatJson(s)
    local t = {}
    if not s then return t end
    s = s:gsub("^\239\187\191", "")
    local i = 1
    while true do
        local keyStart, keyEnd = s:find('"([%w_]+)"%s*:', i)
        if not keyStart then break end
        local key = s:match('"([%w_]+)"', keyStart)
        local vStart = (s:find(":", keyEnd - 1, true) or keyEnd) + 1
        while vStart <= #s and s:sub(vStart, vStart):match("%s") do vStart = vStart + 1 end
        local c = s:sub(vStart, vStart)
        local val
        if c == '"' then
            local j = vStart + 1
            local buf = {}
            while j <= #s do
                local ch = s:sub(j, j)
                if ch == "\\" then
                    local nx = s:sub(j + 1, j + 1)
                    if nx == "u" then
                        local code = tonumber(s:sub(j + 2, j + 5), 16)
                        if code then
                            if code >= 0xD800 and code <= 0xDBFF and s:sub(j + 6, j + 7) == "\\u" then
                                local lo = tonumber(s:sub(j + 8, j + 11), 16)
                                if lo and lo >= 0xDC00 and lo <= 0xDFFF then
                                    code = 0x10000 + (code - 0xD800) * 0x400 + (lo - 0xDC00)
                                    j = j + 12
                                else
                                    j = j + 6
                                end
                            else
                                j = j + 6
                            end
                            buf[#buf + 1] = utf8Char(code)
                        else
                            buf[#buf + 1] = "u"
                            j = j + 2
                        end
                    elseif nx == "n" then buf[#buf + 1] = "\n"; j = j + 2
                    elseif nx == "t" then buf[#buf + 1] = "\t"; j = j + 2
                    elseif nx == "r" then buf[#buf + 1] = "\r"; j = j + 2
                    elseif nx == "b" then buf[#buf + 1] = "\b"; j = j + 2
                    elseif nx == "f" then buf[#buf + 1] = "\f"; j = j + 2
                    else buf[#buf + 1] = nx; j = j + 2 end
                elseif ch == '"' then
                    break
                else
                    buf[#buf + 1] = ch
                    j = j + 1
                end
            end
            val = table.concat(buf)
            i = j + 1
        else
            local vEnd = s:find('[,}]', vStart) or (#s + 1)
            local raw = s:sub(vStart, vEnd - 1):gsub("%s+$", "")
            if raw == "true" then val = true
            elseif raw == "false" then val = false
            else val = tonumber(raw) or raw end
            i = vEnd
        end
        if key then t[key] = val end
    end
    return t
end

local function clamp(n, lo, hi)
    if type(n) ~= "number" then return lo end
    if n < lo then return lo end
    if n > hi then return hi end
    return n
end

local function profileJson()
    local parts = {}
    local function add(k, v)
        local val
        if type(v) == "boolean" then val = tostring(v)
        elseif type(v) == "number" then val = tostring(math.floor(v + 0.5))
        else val = '"' .. jsonEscape(tostring(v)) .. '"' end
        parts[#parts + 1] = '  "' .. k .. '": ' .. val
    end
    for _, f in ipairs(PROFILE_FIELDS) do add(f.global, PROFILE_DATA[f.global]) end
    for i = 1, #BOSSES do
        for _, f in ipairs(PROFILE_FIELDS) do
            add(profileKey(f, i), PROFILE_DATA[profileKey(f, i)])
        end
    end
    return "{\n" .. table.concat(parts, ",\n") .. "\n}\n"
end

local function writeProfilesAtomically()
    if not PROFILE_DATA then return false end
    local tmp = PROFILES_PATH .. ".tmp"
    if not writeFile(tmp, profileJson()) then return false end
    removeFile(PROFILES_PATH)
    local ok = os.rename(tmp, PROFILES_PATH)
    if not ok then log("[profiles] rename failed") end
    return ok and true or false
end

local function normalizeProfileValue(f, raw, fallback)
    if f.prop == "enabled" or f.prop == "interrupt" or f.prop == "restore" then
        return type(raw) == "boolean" and raw or fallback
    elseif f.prop == "selfThreshold" or f.prop == "bossThreshold" then
        return type(raw) == "number" and clamp(raw, 5, 95) or fallback
    elseif f.prop == "bossDelay" then
        return type(raw) == "number" and clamp(raw, 0, 30) or fallback
    elseif f.prop == "priority" then
        return (raw == "boss" or raw == "self") and raw or fallback
    else
        return type(raw) == "string" and raw or fallback
    end
end

-- Profiles live in their own file: LyricDriver.config.json must contain only
-- descriptor keys, or PBZModsMenu adds raw "bossSong_XX" rows for every one.
local function ensureProfiles(t)
    if PROFILE_DATA then return end
    local text = readFile(PROFILES_PATH)
    local p = text and parseFlatJson(text) or nil
    local data = {}
    for _, f in ipairs(PROFILE_FIELDS) do
        local raw = p and p[f.global]
        if raw == nil then raw = t[f.global] end
        data[f.global] = normalizeProfileValue(f, raw, DEFAULT_PROFILE[f.global])
    end
    for i = 1, #BOSSES do
        for _, f in ipairs(PROFILE_FIELDS) do
            local key = profileKey(f, i)
            local raw = p and p[key]
            if raw == nil then raw = t[key] end
            local gv = data[f.global]
            local value
            if f.prop == "bossLow" then
                if type(raw) == "string" then
                    if raw == "__global__" then value = gv else value = raw end
                else
                    value = gv
                end
            else
                value = normalizeProfileValue(f, raw, gv)
            end
            data[key] = value
        end
    end
    PROFILE_DATA = data
    for _, f in ipairs(PROFILE_FIELDS) do
        if t[f.global] ~= nil then CONFIG_MIGRATION_DIRTY = true; break end
    end
    if t.bossSong_01 ~= nil or t.bossEnabled_01 ~= nil or t.autoMode ~= nil then
        CONFIG_MIGRATION_DIRTY = true
    end
    for k in pairs(t) do
        local n = type(k) == "string" and k:match("^order_(%d+)$")
        if n and tonumber(n) > #SONGS then CONFIG_MIGRATION_DIRTY = true end
    end
    if not p then PROFILE_DIRTY = true end
    if PROFILE_DIRTY then
        if writeProfilesAtomically() then PROFILE_DIRTY = false end
    end
end

local function mergeDefaults(t)
    ensureProfiles(t)
    -- Old configs stored one combined pad value (LT+LS). Split it into the two
    -- rows the current menu uses, unless the new fields already exist.
    for _, action in ipairs({ "play", "stop", "next", "prev" }) do
        local k1, k2 = action .. "Pad1", action .. "Pad2"
        if t[k1] == nil and t[k2] == nil then
            local old = t[action .. "Pad"]
            if type(old) == "string" and old ~= "" and old ~= "None" then
                local parts = {}
                for p in old:gmatch("[^+]+") do parts[#parts + 1] = p end
                if parts[1] then t[k1] = parts[1]; t[k2] = parts[2] or "None"; CONFIG_MIGRATION_DIRTY = true end
            end
        end
    end
    local c = {}
    for k, v in pairs(DEFAULT_CFG) do
        local tv = t[k]
        if type(v) == "boolean" then c[k] = type(tv) == "boolean" and tv or v
        elseif type(v) == "number" then c[k] = type(tv) == "number" and tv or v
        else c[k] = type(tv) == "string" and tv or v end
    end
    c.volume = clamp(c.volume, 0, 100)
    c.offsetMs = clamp(c.offsetMs, -2000, 2000)
    -- Music-player style: one play mode covers order, repeat-all,
    -- repeat-one and shuffle. Older configs had separate autoNext/playOrder/
    -- loopMode (or only a boolean loop); migrate them to the closest mode.
    local pm = t.playMode
    if pm ~= "order" and pm ~= "all" and pm ~= "one" and pm ~= "shuffle" then
        if t.loopMode == "one" or t.loop == true then pm = "one"
        elseif t.playOrder == "shuffle" then pm = "shuffle"
        elseif t.loopMode == "all" then pm = "all"
        else pm = "order" end
        CONFIG_MIGRATION_DIRTY = true
    end
    c.playMode = pm
    -- Older configs kept one global modifier and one base key per action.
    -- The new menu records the whole combo in the action field, so fold the
    -- old modifier into each non-empty base value and stop serializing it.
    do
        local km = t.keyModifier
        if type(km) == "string" and km ~= "" and km ~= "None" then
            for _, k in ipairs({ "playKey", "stopKey", "nextKey", "prevKey" }) do
                local v = c[k]
                if type(v) == "string" and v ~= "" and v ~= "None" and not v:find("+", 1, true) then
                    c[k] = km .. "+" .. v
                end
            end
            CONFIG_MIGRATION_DIRTY = true
        end
        local pmd = t.padModifier
        if type(pmd) == "string" and pmd ~= "" and pmd ~= "None" then
            for _, k in ipairs({ "playPad", "stopPad", "nextPad", "prevPad" }) do
                local v = c[k]
                if type(v) == "string" and v ~= "" and v ~= "None" and not v:find("+", 1, true) then
                    c[k] = pmd .. "+" .. v
                end
            end
            CONFIG_MIGRATION_DIRTY = true
        end
    end
    c.loop = (c.playMode == "one")
    -- "loop" is only an internal compatibility field now. Do not serialize it:
    -- PBZModsMenu turns any config key that has no descriptor row into a raw
    -- row, which showed a stray "loop" switch below the new play-mode control.
    if t.loop ~= nil then CONFIG_MIGRATION_DIRTY = true end
    for _, k in ipairs({ "playPad", "stopPad", "nextPad", "prevPad" }) do
        if t[k] == nil then CONFIG_MIGRATION_DIRTY = true end
    end
    do
        local bp = t.bossPick
        if bp == "__global__" then
            c.bossPick = "__global__"
        else
            local n = tonumber(bp)
            if n and n >= 1 and n <= #BOSSES then
                c.bossPick = string.format("%02d", math.floor(n))
            else
                c.bossPick = "__global__"
                CONFIG_MIGRATION_DIRTY = true
            end
        end
    end
    for i = 1, #SONGS do
        local k = orderKey(i)
        local v = t[k]
        c[k] = (type(v) == "number") and math.floor(v) or i
    end
    local prof = profileFor(c, selectedProfileIdx(c))
    for _, f in ipairs(CURRENT_FIELDS) do
        local raw = t[f.cur]
        local value
        if f.prop == "enabled" or f.prop == "interrupt" or f.prop == "restore" then
            if type(raw) ~= "boolean" then value = prof[f.prop]; CONFIG_MIGRATION_DIRTY = true else value = raw end
        elseif f.prop == "selfThreshold" or f.prop == "bossThreshold" then
            if type(raw) ~= "number" then value = prof[f.prop]; CONFIG_MIGRATION_DIRTY = true else value = clamp(raw, 5, 95) end
        elseif f.prop == "bossDelay" then
            if type(raw) ~= "number" then value = prof[f.prop]; CONFIG_MIGRATION_DIRTY = true else value = clamp(raw, 0, 30) end
        elseif f.prop == "priority" then
            if raw ~= "boss" and raw ~= "self" then value = prof[f.prop]; CONFIG_MIGRATION_DIRTY = true else value = raw end
        elseif f.prop == "bossLow" then
            if type(raw) ~= "string" or raw == "__global__" then value = prof[f.prop]; CONFIG_MIGRATION_DIRTY = true else value = raw end
        else
            if type(raw) ~= "string" then value = prof[f.prop]; CONFIG_MIGRATION_DIRTY = true else value = raw end
        end
        c[f.cur] = value
    end
    return c
end

local function configJson(c)
    local parts = {}
    local function add(k, v)
        local val
        if type(v) == "boolean" then val = tostring(v)
        elseif type(v) == "number" then val = tostring(math.floor(v + 0.5))
        else val = '"' .. jsonEscape(tostring(v)) .. '"' end
        parts[#parts + 1] = '  "' .. k .. '": ' .. val
    end
    add("playing", c.playing)
    add("organize", c.organize)
    add("song", c.song)
    add("volume", c.volume)
    add("playMode", c.playMode)
    add("muteGameMusic", c.muteGameMusic)
    add("showLyrics", c.showLyrics)
    add("offsetMs", c.offsetMs)
    add("playKey", c.playKey)
    add("stopKey", c.stopKey)
    add("nextKey", c.nextKey)
    add("prevKey", c.prevKey)
    add("playPad1", c.playPad1)
    add("playPad2", c.playPad2)
    add("stopPad1", c.stopPad1)
    add("stopPad2", c.stopPad2)
    add("nextPad1", c.nextPad1)
    add("nextPad2", c.nextPad2)
    add("prevPad1", c.prevPad1)
    add("prevPad2", c.prevPad2)
    add("openMusicFolder", c.openMusicFolder)
    add("bossPick", c.bossPick)
    add("bossSongCurrent", c.bossSongCurrent)
    add("curEnabled", c.curEnabled)
    add("curSelfLow", c.curSelfLow)
    add("curSelfDeath", c.curSelfDeath)
    add("curSelfThreshold", c.curSelfThreshold)
    add("curBossDeath", c.curBossDeath)
    add("curBossThreshold", c.curBossThreshold)
    add("curBossDelay", c.curBossDelay)
    add("curInterrupt", c.curInterrupt)
    add("curRestore", c.curRestore)
    add("curPriority", c.curPriority)
    for i = 1, #SONGS do add(orderKey(i), c[orderKey(i)] or i) end
    return "{\n" .. table.concat(parts, ",\n") .. "\n}\n"
end

local function writeConfigAtomically(c)
    local tmp = CONFIG_PATH .. ".tmp"
    if not writeFile(tmp, configJson(c)) then return false end
    removeFile(CONFIG_PATH)
    local ok = os.rename(tmp, CONFIG_PATH)
    if not ok then log("[config] rename failed") end
    return ok and true or false
end
local CONFIG_READ_WARNED = false
local function readConfig()
    local raw = readFile(CONFIG_PATH)
    if not raw or #raw < 8 then return nil end
    local t = parseFlatJson(raw)
    -- A config swap by the Mods Menu bridge can leave a partial file for a moment.
    -- Treat it as unreadable instead of falling back to defaults (which used to
    -- reset the manual song to the first one).
    if t.song == nil or t.playing == nil or t.bossPick == nil then
        if not CONFIG_READ_WARNED then
            CONFIG_READ_WARNED = true
            log("[config] incomplete read, skipped this time")
        end
        return nil
    end
    return mergeDefaults(t)
end

-- ---------- songs ----------
local function parseSongs(s)
    local list = {}
    for raw in (s or ""):gmatch("[^\r\n]+") do
        local line = raw:gsub("^%s+", ""):gsub("%s+$", "")
        if line ~= "" then table.insert(list, line) end
    end
    return list
end
SONGS = parseSongs(readFile(SONGS_PATH)) -- load before the first config write, so order_XX survives migration
local LABELS = {}
local function loadLabels()
    LABELS = {}
    local f = io.open(LABELS_PATH, "r")
    if not f then return end
    for line in f:lines() do
        local k, v = line:match("^%s*([^=]+)=(.+)$")
        if k and v then LABELS[k:gsub("%s+$", "")] = v end
    end
    f:close()
end
local function songLabel(id)
    return LABELS[id] or id
end
local function songExists(id)
    if not id or id == "" then return false end
    for _, s in ipairs(SONGS) do if s == id then return true end end
    return false
end
local function sortedSongs(songs, cfg)
    local arr = {}
    for i, s in ipairs(songs) do
        local ord = cfg[orderKey(i)] or i
        arr[#arr + 1] = { id = s, idx = i, ord = ord }
    end
    table.sort(arr, function(a, b)
        if a.ord == b.ord then return a.idx < b.idx end
        return a.ord < b.ord
    end)
    return arr
end
local function bossCurrentSync(c, prev)
    local idx = selectedProfileIdx(c)
    local prof = profileFor(c, idx)
    if not prev then
        local changed = false
        for _, f in ipairs(CURRENT_FIELDS) do
            if c[f.cur] ~= prof[f.prop] then
                c[f.cur] = prof[f.prop]
                changed = true
            end
        end
        return changed
    end
    if c.bossPick ~= prev.bossPick then
        for _, f in ipairs(CURRENT_FIELDS) do c[f.cur] = prof[f.prop] end
        return true
    end
    local changed = false
    for _, f in ipairs(CURRENT_FIELDS) do
        if c[f.cur] ~= prev[f.cur] then
            local key = profileKey(PROFILE_BY_PROP[f.prop], idx)
            if PROFILE_DATA[key] ~= c[f.cur] then
                PROFILE_DATA[key] = c[f.cur]
                PROFILE_DIRTY = true
            end
            changed = true
        end
    end
    return changed
end

-- ---------- descriptor ----------
local function jlabel(en, zh)
    return '{"en":"' .. jsonEscape(en) .. '","zh-Hans":"' .. jsonEscape(zh) .. '"}'
end
local function jhelp(en, zh)
    return ',"help":' .. jlabel(en, zh)
end
local function option(v, l)
    return '{"value":"' .. jsonEscape(v) .. '","label":"' .. jsonEscape(l) .. '"}'
end
local function rowHeading(en, zh)
    return '{"type":"heading","label":' .. jlabel(en, zh) .. '}'
end
local function rowToggle(key, en, zh, def, hen, hzh)
    return '{"type":"toggle","key":"' .. key .. '","label":' .. jlabel(en, zh) .. jhelp(hen or en, hzh or zh) .. ',"default":' .. tostring(def) .. '}'
end
local function rowChoice(key, en, zh, opts, def, hen, hzh)
    return '{"type":"choice","key":"' .. key .. '","label":' .. jlabel(en, zh) .. jhelp(hen or en, hzh or zh) .. ',"options":[' .. table.concat(opts, ",") .. '],"default":"' .. jsonEscape(def) .. '"}'
end
local function rowPick(key, en, zh, opts, def, hen, hzh, whenKey, whenVal)
    local extra = ""
    if whenKey then extra = ',"enabledWhen":{"key":"' .. whenKey .. '","equals":"' .. whenVal .. '"}' end
    return '{"type":"pick","key":"' .. key .. '","label":' .. jlabel(en, zh) .. jhelp(hen or en, hzh or zh) .. ',"options":[' .. table.concat(opts, ",") .. '],"default":"' .. jsonEscape(def) .. '"' .. extra .. '}'
end
local function rowNumber(key, en, zh, minv, maxv, step, def, hen, hzh)
    return '{"type":"number","key":"' .. key .. '","label":' .. jlabel(en, zh) .. jhelp(hen or en, hzh or zh) .. ',"min":' .. tostring(minv) .. ',"max":' .. tostring(maxv) .. ',"step":' .. tostring(step) .. ',"default":' .. tostring(def) .. '}'
end
local function rowKey(key, en, zh, def, hen, hzh)
    return '{"type":"key","key":"' .. key .. '","label":' .. jlabel(en, zh) .. jhelp(hen or en, hzh or zh) .. ',"default":"' .. jsonEscape(def) .. '","capture":"keyboard","combo":true}'
end

local PAD_BUTTONS = {
    { "None", "无" },
    { "Gamepad_FaceButton_Bottom", "A / ×" },
    { "Gamepad_FaceButton_Right", "B / ○" },
    { "Gamepad_FaceButton_Left", "X / □" },
    { "Gamepad_FaceButton_Top", "Y / △" },
    { "Gamepad_LeftShoulder", "LB / L1" },
    { "Gamepad_RightShoulder", "RB / R1" },
    { "Gamepad_LeftTrigger", "LT / L2" },
    { "Gamepad_RightTrigger", "RT / R2" },
    { "Gamepad_LeftThumbstick", "LS / L3" },
    { "Gamepad_RightThumbstick", "RS / R3" },
    { "Gamepad_DPad_Up", "十字键上" },
    { "Gamepad_DPad_Down", "十字键下" },
    { "Gamepad_DPad_Left", "十字键左" },
    { "Gamepad_DPad_Right", "十字键右" },
    { "Gamepad_Special_Left", "视图 / 触摸板" },
    { "Gamepad_Special_Right", "菜单 / Options" },
}

local function rowPad(key, en, zh, def, hen, hzh)
    local opts = {}
    for _, b in ipairs(PAD_BUTTONS) do opts[#opts + 1] = option(b[1], b[2]) end
    return '{"type":"choice","key":"' .. key .. '","label":' .. jlabel(en, zh) .. jhelp(hen or en, hzh or zh) .. ',"options":[' .. table.concat(opts, ",") .. '],"default":"' .. jsonEscape(def) .. '","keyRow":true,"capture":"gamepad","combo":true}'
end

-- The stock Mods Menu only has a full-list picker for third-party settings.
-- One row per controller slot and a keyboard list keeps the original menu.
local function rowPadPick(key, en, zh, def, hen, hzh)
    local opts = {}
    for _, b in ipairs(PAD_BUTTONS) do opts[#opts + 1] = option(b[1], b[2]) end
    return rowPick(key, en, zh, opts, def, hen, hzh)
end
local function rowKeyPick(key, en, zh, def, hen, hzh)
    local opts = { option("None", "无") }
    for c in ("ABCDEFGHIJKLMNOPQRSTUVWXYZ"):gmatch(".") do opts[#opts + 1] = option(c, c) end
    local nums = { "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
    for i, v in ipairs(nums) do opts[#opts + 1] = option(v, tostring(i - 1)) end
    for i = 1, 12 do opts[#opts + 1] = option("F" .. i, "F" .. i) end
    opts[#opts + 1] = option("SpaceBar", "空格")
    opts[#opts + 1] = option("Enter", "Enter")
    opts[#opts + 1] = option("Tab", "Tab")
    opts[#opts + 1] = option("BackSpace", "退格")
    opts[#opts + 1] = option("Left", "左方向键")
    opts[#opts + 1] = option("Up", "上方向键")
    opts[#opts + 1] = option("Right", "右方向键")
    opts[#opts + 1] = option("Down", "下方向键")
    opts[#opts + 1] = option("Home", "Home")
    opts[#opts + 1] = option("End", "End")
    opts[#opts + 1] = option("PageUp", "Page Up")
    opts[#opts + 1] = option("PageDown", "Page Down")
    opts[#opts + 1] = option("Insert", "Insert")
    opts[#opts + 1] = option("Delete", "Delete")
    return rowPick(key, en, zh, opts, def, hen, hzh)
end

local function songOptions(sorted, offLabel, globalLabel)
    local o = {}
    if offLabel then o[#o + 1] = option("", offLabel) end
    if globalLabel then o[#o + 1] = option("__global__", globalLabel) end
    for _, s in ipairs(sorted) do o[#o + 1] = option(s.id, songLabel(s.id)) end
    if #o == 0 then o[1] = option("", "（没有歌曲）") end
    return o
end
local function appendStale(opts, sorted, val)
    if val == nil or val == "" or val == "__global__" then return end
    for _, s in ipairs(sorted) do if s.id == val then return end end
    opts[#opts + 1] = option(val, songLabel(val))
end

local function writeDescriptor(songs, cfg)
    local sorted = sortedSongs(songs, cfg)
    local manualOpts = songOptions(sorted, nil, nil)
    do
        local found = false
        for _, s in ipairs(sorted) do if s.id == cfg.song then found = true; break end end
        if not found and cfg.song ~= "" then manualOpts[#manualOpts + 1] = option(cfg.song, songLabel(cfg.song)) end
    end
    local autoOpts = songOptions(sorted, "无", nil)
    local globalProfile = profileFor(cfg, nil)
    appendStale(autoOpts, sorted, globalProfile.selfLow)
    appendStale(autoOpts, sorted, globalProfile.bossLow)
    appendStale(autoOpts, sorted, globalProfile.selfDeath)
    appendStale(autoOpts, sorted, globalProfile.bossDeath)
    appendStale(autoOpts, sorted, cfg.curSelfLow)
    appendStale(autoOpts, sorted, cfg.curSelfDeath)
    appendStale(autoOpts, sorted, cfg.bossSongCurrent)
    appendStale(autoOpts, sorted, cfg.curBossDeath)
    local rows = {}
    local function add(s) rows[#rows + 1] = s end

    add(rowToggle("playing", "Play (manual)", "播放（手动）", false, "Manual play only; auto music is not affected.", "和播放按键一样；只控制手动播放，自动音乐不受这个开关影响。"))
    add(rowToggle("organize", "Organize songs into folders", "整理歌曲（自动建文件夹）", false, "Moves loose songs and lyrics in Music into folders named after the song, then turns itself off.", "把 Music 根目录散放的音频和歌词按歌名建文件夹并移进去；完成后自动关闭。"))
    add(rowPick("song", "Song", "歌曲", manualOpts, cfg.song or "", "Manual song; one folder per song in Music.", "手动播放的歌；Music 里一首歌一个文件夹，上一首/下一首按下面的播放顺序走。"))
    add(rowToggle("openMusicFolder", "Open music folder", "打开音乐文件夹", false, "Opens the Music folder in Explorer. One folder per song, with its audio and .lrc. The switch turns itself off.", "打开 Music 文件夹，把歌放进去：一首歌一个文件夹，里面放音频和同名 .lrc 歌词；打开后这个开关会自动关掉。"))
    add(rowNumber("volume", "Volume", "音量", 0, 100, 5, cfg.volume, "Player volume.", "播放器音量。"))
    add(rowPick("playMode", "Play mode", "播放模式", {
        option("order", "顺序播放 / In order"),
        option("all", "列表循环 / Repeat all"),
        option("one", "单曲循环 / Repeat one"),
        option("shuffle", "随机播放 / Shuffle"),
    }, cfg.playMode or "order", "Left/right: in order, repeat all, repeat one, shuffle. In order stops at the end; repeat all wraps; repeat one repeats this song; shuffle picks a different song.", "左右选择：顺序播放 / 列表循环 / 单曲循环 / 随机播放。顺序到最后一首停；列表循环回到第一首；单曲循环重复当前；随机每次换一首。"))
    add(rowToggle("muteGameMusic", "Mute game music while playing", "播放时静音游戏音乐", true, "The game volume is restored when playback stops.", "播放时把游戏音乐静音，停止后恢复。"))
    add(rowToggle("showLyrics", "Show lyrics", "显示歌词", true, "Lyrics come from the song's own .lrc.", "显示歌曲的歌词；歌词用歌曲文件夹里的 .lrc。"))
    add(rowNumber("offsetMs", "Lyric offset (ms)", "歌词偏移（毫秒）", -2000, 2000, 50, cfg.offsetMs, "Positive = lyrics later.", "歌词整体提前或延后；正数 = 延后。"))

    add(rowHeading("Song order", "歌曲排序"))
    local maxOrder = math.max(#songs, 1)
    for i, s in ipairs(songs) do
        local ov = cfg[orderKey(i)] or i
        if ov < 1 then ov = 1 elseif ov > maxOrder then ov = maxOrder end
        add(rowNumber(orderKey(i), "Order: " .. s, "顺序：" .. songLabel(s), 1, maxOrder, 1, ov, "Lower numbers play first; next/previous follow this order.", "数字越小越靠前；上一首/下一首按这个顺序循环。"))
    end

    add(rowHeading("Auto music", "自动音乐"))
    local scopeOpts = { option("__global__", "全局（默认整套）") }
    for i, b in ipairs(BOSSES) do
        scopeOpts[#scopeOpts + 1] = option(string.format("%02d", i), b.label or b.zh)
    end
    add(rowPick("bossPick", "Edit settings for", "设置对象", scopeOpts, cfg.bossPick or "__global__",
        "Global = the default full set; each boss = its own full set. The rows below switch with this choice.",
        "全局 = 默认整套；每个 Boss = 这个 Boss 自己的一整套。选谁，下面整页就切到谁。"))
    add(rowToggle("curEnabled", "Auto music (this object)", "自动音乐（当前对象）", cfg.curEnabled,
        "Master switch for the selected object. Global and every boss have their own.",
        "当前对象的总开关；全局和每个 Boss 各有一套。"))
    add(rowPick("curSelfLow", "Self low-HP song (this object)", "自己残血歌（当前对象）", autoOpts, cfg.curSelfLow,
        "Plays while your HP is low in combat for this object.",
        "当前对象下，战斗中自己残血时播放。"))
    add(rowPick("curSelfDeath", "Self death song (this object)", "自己死亡歌（当前对象）", autoOpts, cfg.curSelfDeath,
        "Empty = use this object's self low-HP song; stops on revive.",
        "当前对象下，自己死亡时播放；留空就用这个对象的自己残血歌；复活立即停。"))
    add(rowNumber("curSelfThreshold", "Self low-HP threshold (%) (this object)", "自己残血阈值（%）（当前对象）", 5, 95, 5, cfg.curSelfThreshold,
        "Triggers at or below this HP percentage for this object.",
        "当前对象下，自己血量低于这个百分比就触发。"))
    add(rowPick("bossSongCurrent", "Boss low-HP song (this object)", "Boss 低血歌（当前对象）", autoOpts, cfg.bossSongCurrent,
        "Boss low-HP song for this object.",
        "当前对象下，Boss 残血时播放的歌。"))
    add(rowPick("curBossDeath", "Boss death song (this object)", "Boss 死亡歌（当前对象）", autoOpts, cfg.curBossDeath,
        "Empty = use this object's boss low-HP song; stops after the delay.",
        "当前对象下，Boss 死亡时播放；留空就用这个对象的 Boss 残血歌；按下面的延迟停。"))
    add(rowNumber("curBossThreshold", "Boss low-HP threshold (%) (this object)", "Boss 残血阈值（%）（当前对象）", 5, 95, 5, cfg.curBossThreshold,
        "Triggers at or below this HP percentage for this object.",
        "当前对象下，Boss 血量低于这个百分比就触发。"))
    add(rowNumber("curBossDelay", "Boss death song delay (s) (this object)", "Boss 死后继续播放（秒）（当前对象）", 0, 30, 1, cfg.curBossDelay,
        "How long the boss death song keeps playing for this object.",
        "当前对象下，Boss 死后这首歌继续放几秒再停。"))
    add(rowToggle("curInterrupt", "Auto music interrupts manual (this object)", "自动音乐打断手动（当前对象）", cfg.curInterrupt,
        "Off = a manually playing song wins; auto music waits.",
        "关：手动正在放歌时自动音乐不抢；开：自动音乐优先。"))
    add(rowToggle("curRestore", "Restore manual song afterwards (this object)", "结束后恢复手动播放（当前对象）", cfg.curRestore,
        "Only when auto music interrupted a manual song.",
        "只在自动音乐打断过手动播放时有用：结束后恢复之前那首。"))
    add(rowPick("curPriority", "When both are low (this object)", "同时残血时先放谁（当前对象）", { option("boss", "Boss 优先"), option("self", "自己优先") }, cfg.curPriority,
        "Which low-HP song wins when both conditions are true.",
        "当前对象下，自己和 Boss 同时残血时先放哪一首。"))

    add(rowHeading("Controller bindings", "手柄按键"))
    local padFirstHelpEn = "First button of this action. If the second button is also set, hold both together."
    local padFirstHelpZh = "这个动作的第一个按钮。如果第二个也设了，就要两个同时按住。"
    local padSecondHelpEn = "Second button of this action. Leave None for a single first button; if set, hold both together."
    local padSecondHelpZh = "这个动作的第二个按钮。留 None 就是第一个单键；设了就要两个同时按住。"
    add(rowPadPick("playPad1", "Play · first button", "播放 · 第一键", "None", padFirstHelpEn, padFirstHelpZh))
    add(rowPadPick("playPad2", "Play · second button", "播放 · 第二键", "None", padSecondHelpEn, padSecondHelpZh))
    add(rowPadPick("prevPad1", "Previous · first button", "上一首 · 第一键", "None", padFirstHelpEn, padFirstHelpZh))
    add(rowPadPick("prevPad2", "Previous · second button", "上一首 · 第二键", "None", padSecondHelpEn, padSecondHelpZh))
    add(rowPadPick("nextPad1", "Next · first button", "下一首 · 第一键", "None", padFirstHelpEn, padFirstHelpZh))
    add(rowPadPick("nextPad2", "Next · second button", "下一首 · 第二键", "None", padSecondHelpEn, padSecondHelpZh))
    add(rowPadPick("stopPad1", "Stop · first button", "停止 · 第一键", "None", padFirstHelpEn, padFirstHelpZh))
    add(rowPadPick("stopPad2", "Stop · second button", "停止 · 第二键", "None", padSecondHelpEn, padSecondHelpZh))

    add(rowHeading("Keyboard bindings", "键盘按键"))
    local keyHelpEn = "Confirm opens the keyboard key list; choose one. Keyboard actions are single-key only."
    local keyHelpZh = "按确认打开键盘按键列表，选一个。键盘动作只使用单键。"
    add(rowKeyPick("playKey", "Play key (keyboard)", "播放按键（键盘）", "N", keyHelpEn, keyHelpZh))
    add(rowKeyPick("prevKey", "Previous key (keyboard)", "上一首按键（键盘）", "None", keyHelpEn, keyHelpZh))
    add(rowKeyPick("nextKey", "Next song key (keyboard)", "下一首按键（键盘）", "B", keyHelpEn, keyHelpZh))
    add(rowKeyPick("stopKey", "Stop key (keyboard)", "停止按键（键盘）", "F9", keyHelpEn, keyHelpZh))

    local descEn = "Songs from Music; manual playback with next/previous; low-HP and death auto music; a full set for global and every boss; keyboard keys and controller buttons are chosen from lists."
    local descZh = "Music 里的歌；手动播放/上一首/下一首；残血和死亡自动音乐；全局 + 每个 Boss 各有一整套；键盘键和手柄按钮都从列表里选择。"
    local d = '{\n  "title": ' .. jlabel("Lyric Player", "歌词播放器") .. ',\n  "description": ' .. jlabel(descEn, descZh) .. ',\n  "version": "3.8.0",\n  "settings": [\n' .. table.concat(rows, ",\n") .. '\n  ]\n}\n'
    writeFile(DESCRIPTOR_PATH, d)
end

-- ---------- lrc ----------
local LYRICS = {}
local CREDIT_WORDS = {
    "作词", "作曲", "编曲", "制作人", "监制", "出品", "演唱", "原唱", "翻唱", "歌手", "人声", "合声", "和声",
    "伴唱", "配唱", "电吉他", "吉他", "电贝司", "贝斯", "架子鼓", "鼓", "打击乐", "钢琴", "弦乐",
    "小提琴", "大提琴", "长笛", "二胡", "琵琶", "古筝", "合唱", "乐队", "乐团", "管弦",
    "录音棚", "录音师", "录音", "混音", "母带", "音频", "后期", "制谱", "填词", "企划", "统筹",
    "策划", "宣传", "发行", "版权", "视觉", "美术", "设计", "翻译", "校对", "歌词", "音乐总监",
    "Vocal", "Choir", "Orchestra", "Band", "Guitar", "Bass", "Drums", "Piano", "Strings",
    "Violin", "Cello", "Flute", "Recording", "Studio", "Engineer", "Mixing", "Mastering",
    "Producer", "Produced", "Composer", "Arranger", "Lyricist", "Lyrics", "Copyist", "Editing",
    "Editor", "Backing", "Artist", "Performer", "Music", "Sound"
}
local function isCreditText(s)
    s = (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if s == "" then return false end
    local c = s:find("：", 1, true)
    local c2 = s:find(":", 1, true)
    if not c or (c2 and c2 < c) then c = c2 end
    if not c or c <= 1 then return false end
    local head = s:sub(1, c - 1):gsub("%s+", "")
    for _, w in ipairs(CREDIT_WORDS) do
        if head:find(w, 1, true) then return true end
    end
    return false
end
local function loadLrcFromCurrent()
    local f = io.open(CURRENT_LRC, "r")
    if not f then return false end
    LYRICS = {}
    for line in f:lines() do
        local mm, ss, xx, txt = line:match("^%[(%d+):(%d+)%.(%d+)%](.*)$")
        if mm then
            local t = tonumber(mm) * 60 + tonumber(ss) + tonumber(xx) / (10 ^ #xx)
            txt = txt:gsub("^%s+", ""):gsub("%s+$", "")
            local trans = nil
            local sep = txt:find(string.char(1), 1, true)
            if sep then
                trans = txt:sub(sep + 1):gsub("^%s+", ""):gsub("%s+$", "")
                txt = txt:sub(1, sep - 1):gsub("%s+$", "")
            end
            if txt ~= "" and not isCreditText(txt) then table.insert(LYRICS, { t = t, text = txt, trans = trans }) end
        end
    end
    f:close()
    table.sort(LYRICS, function(a, b) return a.t < b.t end)
    log("[lrc] loaded " .. tostring(#LYRICS) .. " lines from current.lrc")
    return true
end
local function lineIndexAt(sec, offset)
    local i = 0
    while i < #LYRICS and sec >= (LYRICS[i + 1].t + offset) do i = i + 1 end
    return i
end

-- ---------- player control ----------
local function playerAlive()
    local s = readFile(ALIVE_PATH)
    local n = tonumber((s or ""):match("%d+"))
    if not n then return false end
    return math.abs(os.time() - n) <= 2
end
local function launchPlayer()
    local ksl = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
    if not ksl then log("KSL nil"); return false end
    local ok, err = pcall(function() ksl:LaunchURL(PLAYER_URL) end)
    log("LaunchURL ok=" .. tostring(ok) .. (ok and "" or (" err=" .. tostring(err))))
    return ok
end
local function writeSettings(c, loop)
    local l = loop
    if l == nil then l = c.loop end
    writeFile(SETTINGS_PATH, string.format("volume=%d\nloop=%d\n", math.floor(c.volume + 0.5), l and 1 or 0))
end
local function openMusicFolder()
    local ksl = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
    if not ksl then log("[folder] KSL nil"); return false end
    local p = MUSIC_DIR:gsub("\\", "/"):gsub(" ", "%%20")
    local ok, err = pcall(function() ksl:LaunchURL("file:///" .. p) end)
    log("[folder] open " .. p .. " ok=" .. tostring(ok) .. (ok and "" or (" err=" .. tostring(err))))
    return ok
end

-- ---------- cached objects ----------
local CACHE = { settings = nil, widgetClass = nil }
local function getSettingsCached()
    if CACHE.settings and isValid(CACHE.settings) then return CACHE.settings end
    CACHE.settings = nil
    local ok, list = pcall(FindAllOf, "PBZSettingsShared")
    if ok and type(list) == "table" then
        for i = 1, #list do
            local n = fullName(list[i])
            if n ~= "" and not n:find("Default__", 1, true) then CACHE.settings = list[i]; break end
        end
    end
    if not CACHE.settings then CACHE.settings = StaticFindObject("/Script/ProjectPBZ.Default__PBZSettingsShared") end
    return CACHE.settings
end
local function getWidgetClass()
    if CACHE.widgetClass then return CACHE.widgetClass end
    local cls = StaticFindObject(WIDGET_CLASS_PATH)
    if not cls then
        local ok, loaded = pcall(LoadAsset, WIDGET_CLASS_PATH)
        if ok then cls = loaded end
    end
    CACHE.widgetClass = cls
    return cls
end

-- ---------- game music mute ----------
local function readBackup()
    local s = readFile(MUSIC_BACKUP)
    if not s then return nil end
    return tonumber(s)
end
local function restoreMusic()
    local v = readBackup()
    if not v then return end
    local s = getSettingsCached()
    if not s then log("[music] settings not ready, keep backup"); return end
    local ok = pcall(function() s:SetMusicVolume(v) end)
    log("[music] restore volume to " .. tostring(v) .. " ok=" .. tostring(ok))
    if ok then removeFile(MUSIC_BACKUP) end
end
local function muteMusic()
    local s = getSettingsCached()
    if not s then log("[music] settings nil, cannot mute"); return end
    if readBackup() then log("[music] already muted"); return end
    local ok, v = pcall(function() return s:GetMusicVolume() end)
    if not ok or type(v) ~= "number" then log("[music] GetMusicVolume failed"); return end
    writeFile(MUSIC_BACKUP, tostring(v))
    local ok2 = pcall(function() s:SetMusicVolume(0.0) end)
    log("[music] mute: orig=" .. tostring(v) .. " ok=" .. tostring(ok2))
end

-- ---------- widget ----------
local PLAY = { gen = 0, widget = nil, active = false, token = 0, cfg = nil, song = "", source = nil, autoEvent = nil, loop = false, baseFont = nil, diag = 0 }

-- LyricPlayer loads the existing command.txt into lastCmd at startup. If a new
-- session starts at play|1|Song and the previous session left the same line,
-- the player would ignore it as a duplicate (icon appears, no audio/lyrics).
-- Continue the old token, then leave a neutral sentinel for the player to read.
do
    local oldCmd = readFile(COMMAND_PATH)
    local oldToken = oldCmd and tonumber((oldCmd or ""):match("^[^|]+|(%d+)"))
    if oldToken then PLAY.token = oldToken end
    writeFile(COMMAND_PATH, "ready|" .. tostring(os.time()))
end

local function removeWidget(w)
    if not w then return end
    local ok = pcall(function() w:RemoveFromParent() end)
    if not ok then pcall(function() w:RemoveFromViewport() end) end
end
-- Hot reload resets PLAY.widget but the old UMG instance stays on screen. If
-- several sessions/widgets exist, their lyric lines overlap into unreadable
-- text. Remove every instance before creating a new one.
local function lyricWidgetName(o)
    local ok, name = pcall(function() return o:GetFullName() end)
    if not ok then return nil end
    name = tostring(name or "")
    if name:find("WBP_LyricSubtitle_C", 1, true) and not name:find("Default__", 1, true) then
        return name
    end
    return nil
end
local function removeAllLyricWidgets()
    local seen, removed = {}, 0
    local ok, locs = pcall(FindAllOf, "PBZCommonLocText")
    if not ok or type(locs) ~= "table" then return end
    for _, o in ipairs(locs) do
        if o and isValid(o) then
            local n = fullName(o)
            if n:find("WBP_LyricSubtitle_C", 1, true) and not n:find("Default__", 1, true) then
                local p = o
                for _ = 1, 4 do
                    local okp, outer = pcall(function() return p:GetOuter() end)
                    if not okp or not outer then break end
                    p = outer
                    local pn = fullName(p)
                    if pn:find("WBP_LyricSubtitle_C", 1, true) and not pn:find("Default__", 1, true) then
                        if not seen[p] then
                            seen[p] = true
                            pcall(function() p:RemoveFromParent() end)
                            pcall(function() p:SetVisibility(4) end)
                            removed = removed + 1
                        end
                        break
                    end
                end
                pcall(function() o:SetVisibility(4) end)
            end
        end
    end
    if removed > 0 then
        log("[lyric] removed " .. tostring(removed) .. " stale lyric widget(s)")
    end
end
removeAllLyricWidgets()
local function getPc()
    return FindFirstOf("PlayerController")
end
-- LocText is a PBZCommonLocText (UTextBlock subclass). GetFont is not a
-- BlueprintCallable in this UE build, so read the Font struct directly.
local function readLocFont(w)
    if not w then return nil end
    local ok, f = pcall(function() return w.LocText:GetFont() end)
    if ok and f then
        local ok2, sz = pcall(function() return f.Size end)
        if ok2 and sz and sz > 0 then return f, sz end
    end
    local ok3, f2 = pcall(function() return w.LocText.Font end)
    if ok3 and f2 then
        local ok4, sz2 = pcall(function() return f2.Size end)
        if ok4 and sz2 and sz2 > 0 then return f2, sz2 end
    end
    return nil
end
local function createWidget(pc)
    local cls = getWidgetClass()
    if not cls then log("widget class nil"); return nil end
    local lib = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    if not lib then log("umg lib nil"); return nil end
    removeAllLyricWidgets()
    local okw, w = pcall(function() return lib:Create(pc, cls, pc) end)
    if not okw or not w then log("Create FAILED"); return nil end
    local okv = pcall(function() w:AddToViewport(0) end)
    -- HitTestInvisible: the subtitle must show, but never catch the mouse or block Settings.
    pcall(function() w:SetVisibility(3) end)
    local f, sz = readLocFont(w)
    if sz then PLAY.baseFont = sz end
    local clsName = "?"
    pcall(function() clsName = tostring(w.LocText:GetClass():GetFName()) end)
    log("widget created ok=" .. tostring(okv) .. " class=" .. clsName .. " baseFont=" .. tostring(PLAY.baseFont))
    return w
end

local function textUnits(s)
    s = s or ""
    if utf8 and utf8.codes then
        local n = 0
        local ok = pcall(function()
            for _, cp in utf8.codes(s) do
                if cp >= 0x2E80 then n = n + 2 else n = n + 1 end
            end
        end)
        if ok then return n end
    end
    return #s
end

local function estTextWidth(s, base)
    s = s or ""
    local total = 0
    if utf8 and utf8.codes then
        local ok = pcall(function()
            for _, cp in utf8.codes(s) do
                if cp >= 0x2E80 then
                    total = total + base * 1.02
                elseif cp == 32 then
                    total = total + base * 0.30
                elseif cp >= 48 and cp <= 57 then
                    total = total + base * 0.56
                elseif cp >= 65 and cp <= 90 then
                    total = total + base * 0.68
                elseif cp >= 97 and cp <= 122 then
                    total = total + base * 0.54
                else
                    total = total + base * 0.55
                end
            end
        end)
        if ok then return total end
    end
    return #s * base * 0.60
end

local function lyricWidth(w)
    local function widthOf(box)
        if not box then return nil end
        local okg, geo = pcall(function() return box:GetCachedGeometry() end)
        if not okg or not geo then return nil end
        local okz, sz = pcall(function() return geo:GetLocalSize() end)
        if okz and sz and sz.X and sz.X > 0 then return sz.X end
        return nil
    end
    local width = nil
    pcall(function() width = widthOf(w.SizeBox_0) end)
    if not width then pcall(function() width = widthOf(w.ScaleBox_0) end) end
    -- Never use LocText's own width: it is the width of the current short line,
    -- not the available layout width. A 4-5 character line could otherwise make
    -- the fitter think it has a narrow box and shrink that one line.
    if width and width < 240 then width = nil end
    return width
end

local function fitLyricFont(w, text, trans)
    local units = math.max(textUnits(text), textUnits(trans))
    if units <= 0 then return end
    local f, current = readLocFont(w)
    local base = PLAY.baseFont or current
    if not f or not base or base <= 0 then
        if PLAY.diag < 6 then
            PLAY.diag = PLAY.diag + 1
            log("[lyric] font unavailable base=" .. tostring(base))
        end
        return
    end
    PLAY.baseFont = base
    -- Small safety margin: real font advances vary (W, m, CJK punctuation).
    local est = math.max(estTextWidth(text, base), estTextWidth(trans, base)) * 1.12
    local width = lyricWidth(w)
    local scale = 1
    if width and width > 0 then
        local usable = width * 0.92
        if est > usable then scale = usable / est end
    elseif units > 64 then
        scale = 64 / units
    end
    scale = math.max(0.70, math.min(1, scale))
    local size = math.max(16, math.floor(base * scale + 0.5))
    pcall(function() f.Size = size end)
    local okSet = pcall(function() w.LocText:SetFont(f) end)
    if PLAY.diag < 6 then
        PLAY.diag = PLAY.diag + 1
        local afterSize = nil
        pcall(function()
            local cf = w.LocText.Font
            if cf then afterSize = cf.Size end
        end)
        log(string.format("[lyric] fit units=%d est=%.0f base=%d width=%s font=%d after=%s set=%s",
            units, est, base, tostring(width), size, tostring(afterSize), tostring(okSet)))
    end
end

-- English lines that would otherwise hit the widget boundary are split at a
-- word boundary. This keeps the second line intentional instead of letting
-- the text block wrap in the middle of a word.
local function splitEnglishLyric(w, text)
    if not text or text == "" then return text, nil end
    if not text:find(" ", 1, true) or not text:find("%a") then return text, nil end
    local width = lyricWidth(w)
    local f, current = readLocFont(w)
    local base = PLAY.baseFont or current
    if not width or width <= 0 or not base or base <= 0 then return text, nil end
    local usable = width * 0.92
    local minSize = math.max(16, math.floor(base * 0.70 + 0.5))
    -- Only split when the line cannot fit even at the normal font floor.
    if estTextWidth(text, minSize) * 1.12 <= usable then return text, nil end
    local bestAt, bestMax = nil, nil
    for i = 1, #text do
        if text:sub(i, i) == " " then
            local left = text:sub(1, i - 1):gsub("%s+$", "")
            local right = text:sub(i + 1):gsub("^%s+", "")
            if left ~= "" and right ~= "" then
                local m = math.max(estTextWidth(left, base), estTextWidth(right, base))
                if not bestMax or m < bestMax then
                    bestAt, bestMax = i, m
                end
            end
        end
    end
    if not bestAt then return text, nil end
    local left = text:sub(1, bestAt - 1):gsub("%s+$", "")
    local right = text:sub(bestAt + 1):gsub("^%s+", "")
    if left == "" or right == "" then return text, nil end
    return left, right
end

local function setLyric(w, text, trans)
    if not w then return false end
    local line1, line2 = text or "", trans
    if (not line2 or line2 == "") and line1 ~= "" then
        line1, line2 = splitEnglishLyric(w, line1)
    end
    local full = line1
    if line2 and line2 ~= "" then full = full .. "\n" .. line2 end
    local ow1 = pcall(function() w.LocText:SetAutoWrapText(false) end)
    fitLyricFont(w, line1, line2)
    local ok = pcall(function() w.LocText:SetPBZFormatText(FText(full)) end)
    -- SetPBZFormatText may re-enable wrapping; lock it again after the text is in.
    local ow2 = pcall(function() w.LocText:SetAutoWrapText(false) end)
    if PLAY.diag < 6 and (text or "") ~= "" then
        log("[lyric] wrap before=" .. tostring(ow1) .. " after=" .. tostring(ow2) .. " set=" .. tostring(ok))
    end
    return ok
end

-- ---------- play ----------
local function sendCommand(cmd, arg)
    PLAY.token = PLAY.token + 1
    local line = cmd .. "|" .. PLAY.token
    if arg ~= nil then line = line .. "|" .. tostring(arg) end
    writeFile(COMMAND_PATH, line)
    return PLAY.token
end
local function updatePlayField(value)
    local c = readConfig()
    if not c then return end
    if c.playing == value then PLAY.cfg = c; return end
    c.playing = value
    writeConfigAtomically(c)
    PLAY.cfg = c
end

local AUTO = {
    activeEvent = nil, played = {}, suppress = {},
    manualWasPlaying = false, manualSong = "",
    selfDead = false, selfLowOn = false, bossLowOn = false,
    inBattle = false,
    bossKey = nil, bossIdx = nil, bossAlive = false, bossActor = nil,
    bossGoneAt = nil, bossDeathAt = nil, bossDeathKey = nil, bossDeathIdx = nil,
    onEnd = nil,
}

local function runGame(fn)
    local ok = pcall(ExecuteInGameThread, fn)
    if not ok then pcall(fn) end
end

local startSong, stopSong, manualNext

function startSong(song, source, autoEvent, loop)
    if not song or song == "" or not songExists(song) then return false end
    local pc = getPc()
    if not pc then log("[play] no pc"); return false end
    local c = readConfig() or mergeDefaults({})
    PLAY.gen = PLAY.gen + 1
    local gen = PLAY.gen
    if PLAY.widget then removeWidget(PLAY.widget); PLAY.widget = nil end
    removeFile(CURRENT_LRC)
    if c.muteGameMusic then muteMusic() end
    PLAY.loop = (loop ~= nil) and loop or (c.playMode == "one")
    writeSettings(c, PLAY.loop)
    local w = nil
    if c.showLyrics then
        w = createWidget(pc)
        if not w then log("widget create failed, lyrics off"); restoreMusic() end
    end
    PLAY.widget = w
    PLAY.diag = 0
    if w then setLyric(w, "", "") end
    PLAY.active = true
    PLAY.song = song
    PLAY.source = source
    PLAY.autoEvent = autoEvent
    PLAY.cfg = c
    if source == "auto" and autoEvent then AUTO.played[autoEvent] = true end
    if source == "manual" then updatePlayField(true) end
    local sendTick = 0
    local idx = 0
    local ticks = 0
    local sent = false
    local function sendPlayNow()
        if sent or not playerAlive() then return end
        sendCommand("play", song)
        sent = true
        sendTick = ticks
        log("[player] play sent song=" .. song .. " src=" .. tostring(source))
    end
    if playerAlive() then
        sendCommand("play", song)
        sent = true
        log("[player] play sent immediately song=" .. song .. " src=" .. tostring(source))
    else
        launchPlayer()
        log("[player] player not alive yet, play deferred song=" .. song)
    end
    local seenPlaying = false
    local lastState = nil
    local lrcReady = false
    local lrcWait = 0
    local function finish()
        if gen ~= PLAY.gen then return end
        local src, ev = PLAY.source, PLAY.autoEvent
        PLAY.active = false
        if PLAY.widget then removeWidget(PLAY.widget); PLAY.widget = nil end
        restoreMusic()
        if src == "manual" then updatePlayField(false) end
        PLAY.source = nil
        PLAY.autoEvent = nil
        if src == "auto" and AUTO.onEnd then AUTO.onEnd(ev) end
    end
    local function tick()
        if gen ~= PLAY.gen then return true end
        ticks = ticks + 1
        if not sent then
            if playerAlive() then
                sendPlayNow()
            else
                return false
            end
        end
        local cfg = PLAY.cfg or c
        local s = readFile(STATUS_PATH)
        local state, pos = (s or ""):match("^([%a_]+)|(%d+)")
        if not state then return false end
        if state ~= lastState then lastState = state; log("[player] state=" .. state) end
        local sinceSend = sendTick and (ticks - sendTick) or 999
        local posNum = tonumber(pos) or 0
        -- The player process can still be reporting the previous song's last
        -- position for a tick or two after we send "play". Ignore that stale
        -- value instead of jumping to the final lyric line.
        local staleStart = (sinceSend <= 20 and posNum > 5000 and not seenPlaying)
        if state == "failed" then
            log("[player] failed")
            finish()
            return true
        elseif state == "ended" and not PLAY.loop and (seenPlaying or sinceSend > 40) then
            log("[player] ended, lyrics end")
            local src = PLAY.source
            local advance = (src == "manual" and cfg.playMode ~= "one")
            finish()
            if advance then runGame(function() manualNext(1, true) end) end
            return true
        elseif state == "stopped" and seenPlaying then
            log("[player] stopped, lyrics end")
            finish()
            return true
        elseif state == "playing" and not staleStart then
            seenPlaying = true
            if not lrcReady then
                lrcWait = lrcWait + 1
                if loadLrcFromCurrent() then
                    lrcReady = true
                elseif lrcWait > 30 then
                    lrcReady = true
                    log("[lrc] not ready after wait, no lyrics")
                end
            end
            if lrcReady and pos and PLAY.widget then
                local sec = posNum / 1000
                local offset = (cfg.offsetMs or 0) / 1000
                -- Always derive the line from the actual position. This resets
                -- correctly after a seek, a loop, or a corrected stale position;
                -- the old forward-only loop could stay stuck on the last line.
                local target = lineIndexAt(sec, offset)
                if target ~= idx then
                    idx = target
                    if idx == 0 then
                        setLyric(PLAY.widget, "", "")
                    else
                        local line = LYRICS[idx]
                        local ok = setLyric(PLAY.widget, line.text, line.trans)
                        log(string.format("[lyric] pos=%.2fs song=%.2f %s ok=%s", sec, line.t, line.text, tostring(ok)))
                    end
                end
            end
        end
        return false
    end
    local ok, err = pcall(LoopAsync, 70, tick)
    if not ok then log("LoopAsync failed: " .. tostring(err)); finish() end
    return true
end

function stopSong(reason)
    PLAY.gen = PLAY.gen + 1
    local src = PLAY.source
    PLAY.active = false
    if PLAY.widget then removeWidget(PLAY.widget); PLAY.widget = nil end
    sendCommand("stop")
    restoreMusic()
    if src == "manual" then updatePlayField(false) end
    PLAY.source = nil
    PLAY.autoEvent = nil
    log("[play] stopped: " .. tostring(reason or ""))
end

local LAST_CFG = nil

local function manualBegin()
    local ev = AUTO.activeEvent
    if not ev and PLAY.source == "auto" then ev = PLAY.autoEvent end
    if ev then AUTO.suppress[ev] = true; AUTO.played[ev] = true end
    AUTO.manualWasPlaying = false
    AUTO.activeEvent = nil
    if PLAY.source == "auto" then stopSong("manual") end
end

local function manualPlay()
    manualBegin()
    local c = readConfig() or mergeDefaults({})
    if c.song == "" or not songExists(c.song) then return end
    startSong(c.song, "manual", nil, c.playMode == "one")
end

local function manualStop()
    manualBegin()
    if PLAY.source == "manual" then stopSong("manual") end
    local c = readConfig() or mergeDefaults({})
    if c.playing then updatePlayField(false) end
end

local function chooseNextSong(c, dir, wrap)
    local arr = sortedSongs(SONGS, c)
    if #arr == 0 then return nil end
    local idx = 0
    for i, s in ipairs(arr) do if s.id == c.song then idx = i; break end end
    if c.playMode == "shuffle" then
        if #arr == 1 then return wrap and arr[1] or nil end
        local pick
        repeat pick = math.random(#arr) until pick ~= idx
        return arr[pick]
    end
    if idx == 0 then return dir > 0 and arr[1] or arr[#arr] end
    local ni = idx + dir
    if ni < 1 then
        if not wrap then return nil end
        ni = #arr
    elseif ni > #arr then
        if not wrap then return nil end
        ni = 1
    end
    return arr[ni]
end

manualNext = function(dir, autoMode)
    local c = readConfig()
    if not c then return false end
    local target = chooseNextSong(c, dir, (c.playMode == "all") or (not autoMode))
    if not target then return false end
    manualBegin()
    c.song = target.id
    c.playing = true
    writeConfigAtomically(c)
    LAST_CFG = c
    PLAY.cfg = c
    startSong(target.id, "manual", nil, c.playMode == "one")
    return true
end

-- ---------- auto music: game state ----------
local MS_CACHE, MS_WORLD = nil, -1
local function getMusic(worldAddr)
    if MS_CACHE and isValid(MS_CACHE) and MS_WORLD == worldAddr then return MS_CACHE end
    MS_CACHE, MS_WORLD = nil, worldAddr
    local ok, list = pcall(FindAllOf, "MusicSubsystem")
    if ok and type(list) == "table" then
        for _, m in ipairs(list) do
            if isValid(m) then
                local okw, w = pcall(function() return m:GetWorld() end)
                if okw and w and w:GetAddress() == worldAddr then MS_CACHE = m; break end
            end
        end
    end
    return MS_CACHE
end

local function getPlayerPawn()
    local pcs = {}
    local pc = FindFirstOf("PlayerController")
    if isValid(pc) then pcs[#pcs + 1] = pc end
    local ok, list = pcall(FindAllOf, "PlayerController")
    if ok and type(list) == "table" then
        for _, x in ipairs(list) do
            if isValid(x) and x ~= pc then pcs[#pcs + 1] = x end
        end
    end
    for _, x in ipairs(pcs) do
        for _, method in ipairs({ "K2_GetPawn", "GetPawn" }) do
            local okP, p = pcall(function() return x[method](x) end)
            if okP and isValid(p) then return p, x end
        end
    end
    return nil, pc
end

local HP_PATHS = {
    { "AttributeSetBase", "AttributeSetBase" },
    { "AttributeSet Base", "AttributeSetBase(space)" },
    { "AttributeSet", "AttributeSet" },
}
local hpReadPath, hpWarnedOnce = nil, false
local function hpInfo(pawn)
    if not pawn or not isValid(pawn) then return nil, nil, nil, false end
    for _, def in ipairs(HP_PATHS) do
        local okAt, at = pcall(function() return pawn[def[1]] end)
        if not okAt or not isValid(at) then at = nil end
        local ok, hp, hmax, hmin = false, nil, nil, nil
        if at then
            ok, hp, hmax, hmin = pcall(function()
                return at.Health.CurrentValue, at.Health_Max.CurrentValue, at.Health_Min.CurrentValue
            end)
        end
        if ok and type(hp) == "number" then
            if not hpReadPath then hpReadPath = def[2]; log("[auto] HP path OK: " .. def[2]) end
            local lo = (hmin and hmin > 0) and hmin or 1.0
            return hp, hmax, lo, true
        end
    end
    if not hpWarnedOnce then hpWarnedOnce = true; log("[auto] HP read failed: all AttributeSet paths") end
    return nil, nil, nil, false
end

local function actorClass(obj)
    if not obj then return nil end
    local ok, c = pcall(function() return obj:GetClass():GetFName():ToString() end)
    if ok and c then return tostring(c) end
    return nil
end

local function readBossInfo(ms)
    local battle = false
    local out = {}
    if not ms then return battle, out end
    local okB, b = pcall(function() return ms.bInBattle end)
    if okB and b ~= nil then battle = b == true end
    if not battle then
        local okC, cnt = pcall(function() return #ms.EngagedEnemies end)
        if okC and type(cnt) == "number" and cnt > 0 then battle = true end
    end
    local okA, arr = pcall(function() return ms.EngagedSpecialEnemies end)
    if not okA or arr == nil then return battle, out end
    local okN, n = pcall(function() return #arr end)
    n = (okN and type(n) == "number") and n or 0
    for i = 1, math.min(n, 8) do
        local okE, e = pcall(function() return arr[i] end)
        if okE and e then
            local p = e
            local hp, hmax, hmin, okH = hpInfo(e)
            if not okH then
                local okP, p2 = pcall(function() return e.Pawn end)
                if okP and isValid(p2) then p = p2; hp, hmax, hmin, okH = hpInfo(p2) end
            end
            local cls = actorClass(p) or actorClass(e) or "?"
            out[#out + 1] = { key = cls, cls = cls, hp = hp, max = hmax }
        end
    end
    return battle, out
end

local function bossIndexForClass(cls)
    if not cls then return nil end
    for i, b in ipairs(BOSSES) do if b.cls == cls then return i end end
    local base = tostring(cls):gsub("_C$", "")
    for i, b in ipairs(BOSSES) do if b.cls:gsub("_C$", "") == base then return i end end
    return nil
end

local function chooseBoss(bosses, c)
    local best, bestScore = nil, nil
    for _, b in ipairs(bosses) do
        local idx = bossIndexForClass(b.cls)
        b.idx = idx
        local specific = false
        if idx then
            local v = c[bossKey(idx)]
            specific = (type(v) == "string" and v ~= "")
        end
        local pct = (b.hp and b.max and b.max > 0) and (b.hp / b.max) or 1
        local score = (specific and 1000 or 0) - pct
        if not best or score > bestScore then best = b; bestScore = score end
    end
    return best
end

-- ---------- auto music: state machine ----------
local function selfDeathSong(prof)
    local s = prof.selfDeath
    if s == "" then s = prof.selfLow end
    return s
end
local function bossDeathSong(prof)
    local s = prof.bossDeath
    if s == "" then s = prof.bossLow end
    return s
end

local function autoChooseEvent(c, prof)
    if AUTO.selfDead then
        if not AUTO.suppress.selfDeath then
            local s = selfDeathSong(prof)
            if s ~= "" and songExists(s) then return "selfDeath", s end
        end
        return nil
    end
    if AUTO.bossDeathAt then
        if not AUTO.suppress.bossDeath then
            local s = bossDeathSong(prof)
            if s ~= "" and songExists(s) then return "bossDeath", s end
        end
        return nil
    end
    local selfOk = AUTO.selfLowOn
    local bossOk = AUTO.bossLowOn and AUTO.bossAlive
    local function usable(name)
        if AUTO.suppress[name] then return false end
        if AUTO.played[name] and not (AUTO.activeEvent == name and PLAY.source == "auto") then return false end
        return true
    end
    local function try(name)
        if name == "selfLow" and selfOk and usable(name) then
            local s = prof.selfLow
            if s ~= "" and songExists(s) then return s end
        elseif name == "bossLow" and bossOk and usable(name) then
            local s = prof.bossLow
            if s ~= "" and songExists(s) then return s end
        end
        return nil
    end
    if selfOk and bossOk then
        local order = (prof.priority == "self") and { "selfLow", "bossLow" } or { "bossLow", "selfLow" }
        for _, name in ipairs(order) do
            local s = try(name)
            if s then return name, s end
        end
    elseif selfOk then
        local s = try("selfLow"); if s then return "selfLow", s end
    elseif bossOk then
        local s = try("bossLow"); if s then return "bossLow", s end
    end
    return nil
end

local function autoSetEvent(event, song, c, prof)
    prof = prof or profileFor(c, nil)
    if event == nil then
        if PLAY.source == "manual" then
            AUTO.activeEvent = nil
            AUTO.manualWasPlaying = false
            return
        end
        local hadAuto = (PLAY.source == "auto") or (AUTO.activeEvent ~= nil)
        AUTO.activeEvent = nil
        if PLAY.source == "auto" then runGame(function() stopSong("autoEnd") end) end
        if hadAuto and AUTO.manualWasPlaying then
            local restore = prof.restore
            local ms = AUTO.manualSong
            AUTO.manualWasPlaying = false
            if restore and songExists(ms) then
                runGame(function() startSong(ms, "manual", nil, c.playMode == "one") end)
            elseif c.playing then
                updatePlayField(false)
            end
        else
            AUTO.manualWasPlaying = false
        end
        return
    end
    if event == AUTO.activeEvent and AUTO.played[event] and PLAY.source ~= "auto"
        and (event == "selfDeath" or event == "bossDeath") then
        return
    end
    if event == AUTO.activeEvent and PLAY.source == "auto" and PLAY.song == song then return end
    if PLAY.source == "manual" and not prof.interrupt then
        AUTO.activeEvent = nil
        return
    end
    if PLAY.source == "manual" then
        AUTO.manualWasPlaying = true
        AUTO.manualSong = PLAY.song
    elseif PLAY.source ~= "auto" then
        AUTO.manualWasPlaying = false
    end
    local loop = (event == "selfLow" or event == "bossLow")
    AUTO.activeEvent = event
    runGame(function() startSong(song, "auto", event, loop) end)
    log("[auto] start " .. event .. " song=" .. song)
end

AUTO.onEnd = function(event)
    if event == "selfLow" or event == "bossLow" then
        AUTO.played[event] = true
        log("[auto] playback ended " .. tostring(event))
    end
end

-- Legacy reference only: NOT scheduled. The event handlers below replace this
-- polling state machine, so no live pawn / AttributeSet property reads happen
-- from a timer anymore.
local function autoTick()
    local pawn = getPlayerPawn()
    if not pawn or not isValid(pawn) then return end
    local c = readConfig() or mergeDefaults({})
    local now = os.time()
    local hp, hmax = hpInfo(pawn)
    local ms = nil
    if pawn then
        local okw, w = pcall(function() return pawn:GetWorld() end)
        if okw and isValid(w) then ms = getMusic(w:GetAddress()) end
    end
    local battle, bosses = readBossInfo(ms)
    local boss = chooseBoss(bosses, c)

    -- Track the active boss / death independently of its profile.
    if boss then
        if AUTO.bossKey ~= boss.key then
            AUTO.bossKey = boss.key
            AUTO.bossIdx = boss.idx
            AUTO.played.bossLow = false
            AUTO.suppress.bossLow = false
            AUTO.played.bossDeath = false
            AUTO.suppress.bossDeath = false
            AUTO.bossDeathAt = nil
            AUTO.bossDeathKey = nil
            AUTO.bossDeathIdx = nil
            AUTO.bossGoneAt = nil
            log("[auto] boss " .. tostring(boss.key))
        end
        AUTO.bossIdx = boss.idx
        AUTO.bossGoneAt = nil
        if boss.hp == nil then
            -- unknown HP this tick: keep previous state
        elseif boss.hp > 0.001 then
            AUTO.bossAlive = true
            if AUTO.bossDeathAt and boss.key == AUTO.bossDeathKey then
                AUTO.bossDeathAt = nil
                AUTO.played.bossDeath = false
                AUTO.bossDeathKey = nil
                AUTO.bossDeathIdx = nil
                log("[auto] boss reappeared, death cancelled")
            end
        else
            AUTO.bossAlive = false
            AUTO.bossLowOn = false
            if not AUTO.bossDeathAt then
                AUTO.bossDeathAt = now
                AUTO.bossDeathKey = AUTO.bossKey
                AUTO.bossDeathIdx = AUTO.bossIdx
                AUTO.played.bossDeath = false
                AUTO.suppress.bossDeath = false
                log("[auto] boss death (hp0)")
            end
        end
    else
        if AUTO.bossKey and not AUTO.bossDeathAt then
            if not AUTO.bossGoneAt then AUTO.bossGoneAt = now end
            if now - AUTO.bossGoneAt >= 2 and AUTO.bossAlive then
                AUTO.bossDeathAt = now
                AUTO.bossDeathKey = AUTO.bossKey
                AUTO.bossDeathIdx = AUTO.bossIdx
                AUTO.played.bossDeath = false
                AUTO.suppress.bossDeath = false
                log("[auto] boss death (gone)")
            end
        end
        AUTO.bossAlive = false
        AUTO.bossLowOn = false
    end

    local profileIdx = nil
    if AUTO.bossDeathAt then
        profileIdx = AUTO.bossDeathIdx or AUTO.bossIdx
    elseif boss then
        profileIdx = boss.idx
    elseif AUTO.bossAlive and AUTO.bossIdx then
        profileIdx = AUTO.bossIdx
    end
    local prof = profileFor(c, profileIdx)
    if not prof.enabled then
        if AUTO.activeEvent then autoSetEvent(nil, nil, c, prof) end
        AUTO.selfLowOn = false
        AUTO.bossLowOn = false
        return
    end

    if hp and hmax and hmax > 0 then
        local dead = hp <= 0.001
        if dead and not AUTO.selfDead then
            AUTO.selfDead = true
            AUTO.played.selfDeath = false
            AUTO.suppress.selfDeath = false
            log("[auto] self dead")
        elseif not dead and AUTO.selfDead then
            AUTO.selfDead = false
            AUTO.played.selfDeath = false
            AUTO.suppress.selfDeath = false
            log("[auto] self revived")
        end
        local pct = hp / hmax
        if not dead then
            AUTO.selfPct = pct
        end
    end

    if hp and hmax and hmax > 0 and hp > 0.001 then
        local inCombat = battle or (#bosses > 0)
        local pct = hp / hmax
        if inCombat and pct <= prof.selfThreshold / 100 then
            if not AUTO.selfLowOn then
                AUTO.selfLowOn = true
                AUTO.played.selfLow = false
                AUTO.suppress.selfLow = false
                log("[auto] self low")
            end
        elseif (not inCombat) or pct > (prof.selfThreshold + 5) / 100 then
            if AUTO.selfLowOn then
                AUTO.selfLowOn = false
                AUTO.played.selfLow = nil
                AUTO.suppress.selfLow = false
                log("[auto] self low cleared")
            end
        end
    end

    if boss and boss.hp ~= nil and boss.hp > 0.001 then
        local pct = (boss.max and boss.max > 0) and (boss.hp / boss.max) or 0
        if pct <= prof.bossThreshold / 100 then
            if not AUTO.bossLowOn then
                AUTO.bossLowOn = true
                AUTO.played.bossLow = false
                AUTO.suppress.bossLow = false
                log("[auto] boss low")
            end
        elseif pct > (prof.bossThreshold + 5) / 100 then
            if AUTO.bossLowOn then
                AUTO.bossLowOn = false
                AUTO.played.bossLow = nil
                AUTO.suppress.bossLow = false
                log("[auto] boss low cleared")
            end
        end
    end

    if AUTO.bossDeathAt and now - AUTO.bossDeathAt >= prof.bossDelay then
        AUTO.bossDeathAt = nil
        AUTO.played.bossDeath = false
        AUTO.bossDeathKey = nil
        AUTO.bossDeathIdx = nil
        log("[auto] boss death end")
    end

    local event, song = autoChooseEvent(c, prof)
    autoSetEvent(event, song, c, prof)
end

-- ---------- event-driven auto music (no polling) ----------
-- autoTick above is kept only as the old reference state machine. It is NOT
-- scheduled. Everything below is driven by game events and only reads health
-- on those events, never from a 250 ms polling loop.
local EV = {}
local EVENT_DONE = {}
local EVENT_HOOKS_OK, EVENT_HOOKS_FAILED = 0, 0
local HEALTH_WARNED = {}
local BOSS_DEATH_GEN = 0

function EV.eventObject(value)
    if value == nil then return nil end
    local ok, obj = pcall(function() return value:get() end)
    if ok and obj ~= nil then return obj end
    return value
end

function EV.eventNumber(value)
    if type(value) == "number" then return value end
    local ok, n = pcall(function() return value:get() end)
    if ok and type(n) == "number" then return n end
    return tonumber(value)
end

function EV.eventBool(value)
    if type(value) == "boolean" then return value end
    local ok, b = pcall(function() return value:get() end)
    if ok and type(b) == "boolean" then return b end
    return nil
end

function EV.eventClassKey(actor)
    if not actor or not isValid(actor) then return nil end
    local ok, name = pcall(function()
        return actor:GetClass():GetFName():ToString()
    end)
    if ok and name then return tostring(name) end
    return nil
end

function EV.eventHealth(actor)
    if not actor or not isValid(actor) then return nil, nil end
    local okH, hp = pcall(function() return actor:GetHealth() end)
    local okM, mx = pcall(function() return actor:GetMaxHealth() end)
    if not okH or not okM then
        local key = EV.eventClassKey(actor) or "unknown"
        if not HEALTH_WARNED[key] then
            HEALTH_WARNED[key] = true
            log("[auto-event] health unreadable on " .. key)
        end
        return nil, nil
    end
    return EV.eventNumber(hp), EV.eventNumber(mx)
end

function EV.autoProfileIdx()
    if AUTO.bossDeathAt then return AUTO.bossDeathIdx or AUTO.bossIdx end
    if AUTO.bossKey and AUTO.bossAlive then return AUTO.bossIdx end
    return nil
end

function EV.autoEnabledFor(idx)
    local c = readConfig() or mergeDefaults({})
    return profileFor(c, idx).enabled
end

function EV.autoEvalNow()
    local c = readConfig() or mergeDefaults({})
    local prof = profileFor(c, EV.autoProfileIdx())
    if not prof.enabled then
        if AUTO.activeEvent then autoSetEvent(nil, nil, c, prof) end
        AUTO.selfLowOn = false
        AUTO.bossLowOn = false
        return
    end
    local event, song = autoChooseEvent(c, prof)
    autoSetEvent(event, song, c, prof)
end

function EV.resetBossState(key, idx)
    AUTO.bossKey = key
    AUTO.bossIdx = idx
    AUTO.bossAlive = true
    AUTO.bossLowOn = false
    AUTO.bossGoneAt = nil
    AUTO.bossDeathAt = nil
    AUTO.bossDeathKey = nil
    AUTO.bossDeathIdx = nil
    AUTO.played.bossLow = false
    AUTO.suppress.bossLow = false
    AUTO.played.bossDeath = false
    AUTO.suppress.bossDeath = false
    BOSS_DEATH_GEN = BOSS_DEATH_GEN + 1
end

function EV.startBossDeathTimer()
    if not AUTO.bossDeathAt then return end
    BOSS_DEATH_GEN = BOSS_DEATH_GEN + 1
    local gen = BOSS_DEATH_GEN
    local deathAt = AUTO.bossDeathAt
    LoopAsync(500, function()
        if gen ~= BOSS_DEATH_GEN or not AUTO.bossDeathAt then return true end
        local c = readConfig() or {}
        local prof = profileFor(c, AUTO.bossDeathIdx)
        local delay = tonumber(prof.bossDelay) or 5
        if os.time() - deathAt >= delay then
            AUTO.bossDeathAt = nil
            AUTO.bossDeathKey = nil
            AUTO.bossDeathIdx = nil
            AUTO.played.bossDeath = false
            log("[auto-event] boss death end")
            EV.autoEvalNow()
            return true
        end
        return false
    end)
end

function EV.markBossDeath(key, idx, why)
    key = key or AUTO.bossKey
    idx = idx or AUTO.bossIdx
    if AUTO.bossDeathAt and AUTO.bossDeathKey == key then return end
    AUTO.bossAlive = false
    AUTO.bossLowOn = false
    AUTO.bossActor = nil
    AUTO.bossDeathAt = os.time()
    AUTO.bossDeathKey = key
    AUTO.bossDeathIdx = idx
    AUTO.played.bossDeath = false
    AUTO.suppress.bossDeath = false
    if key then AUTO.bossKey = key end
    if idx then AUTO.bossIdx = idx end
    log("[auto-event] boss death " .. tostring(key) .. " (" .. tostring(why) .. ")")
    EV.autoEvalNow()
    EV.startBossDeathTimer()
end

function EV.updateSelfHealth(hp, maxHp)
    if not hp or not maxHp or maxHp <= 0 then return end
    local c = readConfig() or mergeDefaults({})
    local prof = profileFor(c, EV.autoProfileIdx())
    local dead = hp <= 0.001
    if dead then
        if not AUTO.selfDead then
            AUTO.selfDead = true
            AUTO.selfLowOn = false
            AUTO.played.selfDeath = false
            AUTO.suppress.selfDeath = false
            log("[auto-event] self dead")
        end
    elseif AUTO.selfDead then
        AUTO.selfDead = false
        AUTO.played.selfDeath = false
        AUTO.suppress.selfDeath = false
        log("[auto-event] self revived")
    end
    if not dead then
        AUTO.selfPct = hp / maxHp
        local inCombat = AUTO.inBattle or AUTO.bossAlive
        local threshold = tonumber(prof.selfThreshold) or 40
        local pct = hp / maxHp
        if inCombat and pct <= threshold / 100 then
            if not AUTO.selfLowOn then
                AUTO.selfLowOn = true
                AUTO.played.selfLow = false
                AUTO.suppress.selfLow = false
                log("[auto-event] self low")
            end
        elseif (not inCombat) or pct > (threshold + 5) / 100 then
            if AUTO.selfLowOn then
                AUTO.selfLowOn = false
                AUTO.played.selfLow = nil
                AUTO.suppress.selfLow = false
                log("[auto-event] self low cleared")
            end
        end
    end
    EV.autoEvalNow()
end

function EV.updateBossHealth(actor, key, idx, hp, maxHp)
    if not key then return end
    if actor and isValid(actor) then AUTO.bossActor = actor end
    if AUTO.bossKey ~= key or AUTO.bossIdx ~= idx then
        EV.resetBossState(key, idx)
        log("[auto-event] boss " .. tostring(key))
    end
    if not hp or not maxHp or maxHp <= 0 then
        EV.autoEvalNow()
        return
    end
    if hp <= 0.001 then
        EV.markBossDeath(key, idx, "hp0")
        return
    end
    AUTO.bossAlive = true
    if AUTO.bossDeathAt and AUTO.bossDeathKey == key then
        AUTO.bossDeathAt = nil
        AUTO.bossDeathKey = nil
        AUTO.bossDeathIdx = nil
        AUTO.played.bossDeath = false
        AUTO.suppress.bossDeath = false
        BOSS_DEATH_GEN = BOSS_DEATH_GEN + 1
        log("[auto-event] boss reappeared")
    end
    local c = readConfig() or mergeDefaults({})
    local prof = profileFor(c, idx)
    local threshold = tonumber(prof.bossThreshold) or 25
    local pct = hp / maxHp
    if pct <= threshold / 100 then
        if not AUTO.bossLowOn then
            AUTO.bossLowOn = true
            AUTO.played.bossLow = false
            AUTO.suppress.bossLow = false
            log("[auto-event] boss low")
        end
    elseif pct > (threshold + 5) / 100 then
        if AUTO.bossLowOn then
            AUTO.bossLowOn = false
            AUTO.played.bossLow = nil
            AUTO.suppress.bossLow = false
            log("[auto-event] boss low cleared")
        end
    end
    EV.autoEvalNow()
end

-- PBZCharacter.OnHeal cannot be hooked in this UE4SS build. While a low-HP
-- state is active, read HP again on the existing heartbeat tick so a normal
-- heal can clear it. This is inert when neither low state is set.
function EV.refreshLowState()
    if not (AUTO.selfLowOn or AUTO.bossLowOn) then return end
    if not EV.autoEnabledFor(EV.autoProfileIdx()) then
        AUTO.selfLowOn = false
        AUTO.bossLowOn = false
        EV.autoEvalNow()
        return
    end
    if AUTO.selfLowOn then
        local pawn = getPlayerPawn()
        if pawn and isValid(pawn) then
            local hp, maxHp = EV.eventHealth(pawn)
            if hp and maxHp then EV.updateSelfHealth(hp, maxHp) end
        end
    end
    if AUTO.bossLowOn and AUTO.bossActor and isValid(AUTO.bossActor) then
        local hp, maxHp = EV.eventHealth(AUTO.bossActor)
        if hp and maxHp then
            EV.updateBossHealth(AUTO.bossActor, AUTO.bossKey, AUTO.bossIdx, hp, maxHp)
        end
    end
end

function EV.registerBossActor(actor)
    if not actor or not isValid(actor) then return end
    local key = EV.eventClassKey(actor)
    if not key then return end
    local idx = bossIndexForClass(key)
    if AUTO.bossKey == key and AUTO.bossAlive and not AUTO.bossDeathAt then
        AUTO.bossActor = actor
        return
    end
    EV.resetBossState(key, idx)
    AUTO.bossActor = actor
    AUTO.inBattle = true
    log("[auto-event] boss HP bar " .. key)
    local hp, maxHp
    if EV.autoEnabledFor(idx) then
        hp, maxHp = EV.eventHealth(actor)
    end
    if hp and maxHp then
        EV.updateBossHealth(actor, key, idx, hp, maxHp)
    else
        EV.autoEvalNow()
    end
end

function EV.unregisterBossActor(actor, why, force)
    if AUTO.bossDeathAt then return end
    local key = EV.eventClassKey(actor) or AUTO.bossKey
    local idx = key and bossIndexForClass(key) or AUTO.bossIdx
    if not key then return end
    if AUTO.bossKey and key ~= AUTO.bossKey then return end
    if not force and not EV.autoEnabledFor(idx or AUTO.bossIdx) then
        AUTO.bossAlive = false
        return
    end
    if not force then
        local hp = EV.eventHealth(actor)
        if hp == nil then
            log("[auto-event] boss bar removed, health unreadable; waiting for destroy")
            return
        end
        if hp > 0.001 then
            log("[auto-event] boss bar removed while alive, ignored")
            return
        end
    end
    EV.markBossDeath(key, idx, why)
end

function EV.onCharacterActor(actor)
    if not actor or not isValid(actor) then return end
    local okP, playerFlag = pcall(function() return actor:IsPlayerControlled() end)
    local isPlayer = okP and EV.eventBool(playerFlag) == true
    local key = EV.eventClassKey(actor)
    local idx = bossIndexForClass(key)
    if not isPlayer then
        if not idx and not (AUTO.bossKey and key == AUTO.bossKey) then return end
        if not EV.autoEnabledFor(idx or AUTO.bossIdx) then return end
    elseif not EV.autoEnabledFor(EV.autoProfileIdx()) then
        return
    end
    local hp, maxHp = EV.eventHealth(actor)
    if isPlayer then
        EV.updateSelfHealth(hp, maxHp)
        return
    end
    if not AUTO.bossAlive and not AUTO.bossDeathAt then EV.registerBossActor(actor) end
    EV.updateBossHealth(actor, key, idx or AUTO.bossIdx, hp, maxHp)
end

function EV.onCharacterDamage(selfParam)
    EV.onCharacterActor(EV.eventObject(selfParam))
end

function EV.onCharacterHeal(selfParam)
    local actor = EV.eventObject(selfParam)
    if not actor or not isValid(actor) then return end
    local okP, playerFlag = pcall(function() return actor:IsPlayerControlled() end)
    local isPlayer = okP and EV.eventBool(playerFlag) == true
    local key = EV.eventClassKey(actor)
    local idx = bossIndexForClass(key)
    if not isPlayer then
        if not idx and not (AUTO.bossKey and key == AUTO.bossKey) then return end
        if not EV.autoEnabledFor(idx or AUTO.bossIdx) then return end
    elseif not EV.autoEnabledFor(EV.autoProfileIdx()) then
        return
    end
    local hp, maxHp = EV.eventHealth(actor)
    if isPlayer then
        EV.updateSelfHealth(hp, maxHp)
        return
    end
    EV.updateBossHealth(actor, key, idx or AUTO.bossIdx, hp, maxHp)
end

function EV.onBattleMusic(selfParam, battleEndParam)
    local ended = EV.eventBool(battleEndParam)
    if ended == nil then return end
    local inBattle = not ended
    AUTO.inBattle = inBattle
    if not inBattle then
        AUTO.selfLowOn = false
        AUTO.played.selfLow = nil
        AUTO.suppress.selfLow = false
    end
    log("[auto-event] battle=" .. tostring(inBattle))
    EV.autoEvalNow()
end

function EV.onSelfDied()
    if AUTO.selfDead then return end
    -- AddDiedTime is a generic death-timestamp hook in some builds. If the
    -- player is still alive, this event was not ours; do not start a death song.
    local playerPawn = getPlayerPawn()
    if playerPawn and isValid(playerPawn) then
        local hp = EV.eventHealth(playerPawn)
        if hp and hp > 0.001 then
            log("[auto-event] AddDiedTime ignored (player alive)")
            return
        end
    end
    AUTO.selfDead = true
    AUTO.selfLowOn = false
    AUTO.played.selfDeath = false
    AUTO.suppress.selfDeath = false
    log("[auto-event] self death event")
    EV.autoEvalNow()
end

function EV.onSelfRevived()
    if not AUTO.selfDead then return end
    AUTO.selfDead = false
    AUTO.selfLowOn = false
    AUTO.played.selfDeath = false
    AUTO.played.selfLow = nil
    AUTO.suppress.selfDeath = false
    AUTO.suppress.selfLow = false
    log("[auto-event] self revive event")
    EV.autoEvalNow()
end

function EV.onNewCycle()
    AUTO.selfDead = false
    AUTO.selfLowOn = false
    AUTO.bossLowOn = false
    AUTO.inBattle = false
    AUTO.bossKey = nil
    AUTO.bossIdx = nil
    AUTO.bossAlive = false
    AUTO.bossActor = nil
    AUTO.bossDeathAt = nil
    AUTO.bossDeathKey = nil
    AUTO.bossDeathIdx = nil
    AUTO.played = {}
    AUTO.suppress = {}
    BOSS_DEATH_GEN = BOSS_DEATH_GEN + 1
    EV.autoEvalNow()
end

function EV.eventSafe(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if not ok then log("[auto-event] callback error: " .. tostring(err)) end
    end
end

local EVENT_NOOP = function() end
function EV.addEventHook(path, callback, label)
    if EVENT_DONE[path] then return end
    -- All paths below start with /Script/, so the second argument is the pre
    -- callback and the third is the post callback. Use post: health and battle
    -- state must be read after the engine has applied the change.
    local ok, err = pcall(RegisterHook, path, EVENT_NOOP, callback)
    if ok then
        EVENT_DONE[path] = true
        EVENT_HOOKS_OK = EVENT_HOOKS_OK + 1
        log("[auto-event] hooked " .. label .. " (post)")
    else
        EVENT_HOOKS_FAILED = EVENT_HOOKS_FAILED + 1
        log("[auto-event] hook failed " .. label .. ": " .. tostring(err))
    end
end

function EV.registerAutoEvents()
    EV.addEventHook("/Script/ProjectPBZ.PBZHUDLayout:RegisterBossHPBar",
        EV.eventSafe(function(selfParam, bossParam)
            EV.registerBossActor(EV.eventObject(bossParam))
        end), "RegisterBossHPBar")
    EV.addEventHook("/Script/ProjectPBZ.PBZHUDLayout:UnRegisterBossHPBar",
        EV.eventSafe(function(selfParam, bossParam)
            EV.unregisterBossActor(EV.eventObject(bossParam), "barGone", false)
        end), "UnRegisterBossHPBar")
    EV.addEventHook("/Script/ProjectPBZ.PBZHUDLayout:OnBossActorDestroyed",
        EV.eventSafe(function(selfParam, actorParam)
            EV.unregisterBossActor(EV.eventObject(actorParam), "destroyed", true)
        end), "OnBossActorDestroyed")
    EV.addEventHook("/Script/ProjectPBZ.PBZCharacter:OnDamage",
        EV.eventSafe(function(selfParam) EV.onCharacterDamage(selfParam) end), "PBZCharacter.OnDamage")
    EV.addEventHook("/Script/SGameAttributes.AttributeComponent:TakeDamage",
        EV.eventSafe(function(selfParam)
            local comp = EV.eventObject(selfParam)
            if not comp or not isValid(comp) then return end
            local ok, owner = pcall(function() return comp:GetOwner() end)
            if ok then EV.onCharacterActor(EV.eventObject(owner)) end
        end), "AttributeComponent.TakeDamage")
    EV.addEventHook("/Script/ProjectPBZ.PBZCharacter:OnHeal",
        EV.eventSafe(function(selfParam) EV.onCharacterHeal(selfParam) end), "PBZCharacter.OnHeal")
    EV.addEventHook("/Script/ProjectPBZ.PBZGameSystem:AddDiedTime",
        EV.eventSafe(function() EV.onSelfDied() end), "PBZGameSystem.AddDiedTime")
    EV.addEventHook("/Script/ProjectPBZ.PBZRestoreQueryLibrary:ResetHealthToMax",
        EV.eventSafe(function() EV.onSelfRevived() end), "PBZRestoreQueryLibrary.ResetHealthToMax")
    EV.addEventHook("/Script/ProjectPBZ.PBZGameSystem:BeginNewCycle",
        EV.eventSafe(function() EV.onNewCycle() end), "PBZGameSystem.BeginNewCycle")
    EV.addEventHook("/Script/ProjectPBZ.MusicSubsystem:UpdateGameplayMusic",
        EV.eventSafe(function(selfParam, battleEndParam)
            EV.onBattleMusic(selfParam, battleEndParam)
        end), "MusicSubsystem.UpdateGameplayMusic")
    log(string.format("[auto-event] registration pass: hooks=%d failed=%d",
        EVENT_HOOKS_OK, EVENT_HOOKS_FAILED))
end

-- ---------- test text ----------
local TEST_W = nil
local function showTest()
    local pc = getPc()
    if not pc then return end
    local w = createWidget(pc)
    if not w then return end
    TEST_W = w
    setLyric(w, "【测试】水飘飘 在斑斓的湖水中央")
    log("test text shown")
end
local function hideTest()
    if TEST_W then removeWidget(TEST_W); TEST_W = nil; log("test text removed") end
end

-- ---------- monitor ----------
local MON = { active = false, gen = 0 }
local function findLyricTextBlock()
    local ok, list = pcall(FindAllOf, "PBZCommonLocText")
    if not ok or type(list) ~= "table" then return nil end
    for i = 1, #list do
        local o = list[i]
        local n = fullName(o)
        if n ~= "" and n:find("WBP_LyricSubtitle", 1, true) and n:find("WidgetTree", 1, true) and n:find("LocText", 1, true) then
            if n:find("BP_GameInstance", 1, true) or n:find("WBP_LyricSubtitle_C_", 1, true) then
                if isValid(o) then return o, n end
            end
        end
    end
    return nil
end
local function toggleMonitor()
    MON.active = not MON.active
    if MON.active then
        MON.gen = MON.gen + 1
        local gen = MON.gen
        local pc = getPc()
        local t0 = nowSeconds(pc)
        local last = ""
        local found = false
        log("===== MONITOR START =====")
        local function tick()
            if gen ~= MON.gen or not MON.active then return true end
            local o, n = findLyricTextBlock()
            if o then
                if not found then found = true; log("[monitor] found: " .. n) end
                local ok, s = pcall(function() return o:GetText():ToString() end)
                if ok and s ~= nil then
                    s = tostring(s)
                    if s ~= last then
                        local el = nowSeconds(pc) - t0
                        log(string.format("[monitor] +%.2fs text=%s", el, s))
                        last = s
                    end
                end
            end
            return false
        end
        local ok, err = pcall(LoopAsync, 80, tick)
        if not ok then log("monitor LoopAsync failed: " .. tostring(err)); MON.active = false end
    else
        MON.gen = MON.gen + 1
        log("===== MONITOR STOP =====")
    end
end

-- ---------- heartbeat ----------
local BEAT_GEN = 0
local function startHeartbeat()
    BEAT_GEN = BEAT_GEN + 1
    local gen = BEAT_GEN
    LoopAsync(500, function()
        if BEAT_GEN ~= gen then return true end
        writeFile(HEARTBEAT_PATH, tostring(os.time() * 1000))
        if (AUTO.selfLowOn or AUTO.bossLowOn) and EV.refreshLowState then
            local ok, err = pcall(EV.refreshLowState)
            if not ok and not EV.lowRefreshWarned then
                EV.lowRefreshWarned = true
                log("[auto-event] low refresh error: " .. tostring(err))
            end
        end
        return false
    end)
end
startHeartbeat()

-- ---------- config poll ----------
local LAST_ORDER_SIG = nil
local function orderSig(c)
    local t = {}
    for i = 1, #SONGS do t[#t + 1] = tostring(c[orderKey(i)] or i) end
    return table.concat(t, ",")
end
local function pollConfig()
    local c = readConfig()
    if not c then return end
    if not LAST_CFG then
        LAST_CFG = c; PLAY.cfg = c
        local changed = bossCurrentSync(c, nil)
        if changed or CONFIG_MIGRATION_DIRTY then
            if writeConfigAtomically(c) then CONFIG_MIGRATION_DIRTY = false end
            LAST_CFG = c; PLAY.cfg = c
        end
        if PROFILE_DIRTY then
            if writeProfilesAtomically() then PROFILE_DIRTY = false end
        end
        if c.openMusicFolder then
            openMusicFolder()
            c.openMusicFolder = false
            writeConfigAtomically(c)
            LAST_CFG = c; PLAY.cfg = c
        end
        if c.organize then
            sendCommand("organize")
            log("[organize] requested (load)")
            local cc = readConfig() or c
            cc.organize = false
            writeConfigAtomically(cc)
            LAST_CFG = cc; PLAY.cfg = cc
        end
        return
    end
    local prev = LAST_CFG
    LAST_CFG = c
    PLAY.cfg = c
    local changed = bossCurrentSync(c, prev)
    if changed or CONFIG_MIGRATION_DIRTY then
        if writeConfigAtomically(c) then CONFIG_MIGRATION_DIRTY = false end
        LAST_CFG = c; PLAY.cfg = c
    end
    if PROFILE_DIRTY then
        if writeProfilesAtomically() then PROFILE_DIRTY = false end
    end
    if c.openMusicFolder and not (prev and prev.openMusicFolder) then
        openMusicFolder()
        c.openMusicFolder = false
        writeConfigAtomically(c)
        LAST_CFG = c; PLAY.cfg = c
    end
    local osig = orderSig(c)
    if LAST_ORDER_SIG == nil then
        LAST_ORDER_SIG = osig
    elseif osig ~= LAST_ORDER_SIG then
        LAST_ORDER_SIG = osig
        writeDescriptor(SONGS, c)
        log("[order] changed, descriptor refreshed")
    end
    if c.organize and not (prev and prev.organize) then
        sendCommand("organize")
        log("[organize] requested")
        local cc = readConfig() or c
        cc.organize = false
        writeConfigAtomically(cc)
        LAST_CFG = cc; PLAY.cfg = cc
    end
    if c.playing ~= prev.playing then
        if c.playing then
            if PLAY.source ~= "manual" then runGame(manualPlay) end
        else
            if PLAY.source == "manual" then runGame(manualStop) end
        end
    elseif c.song ~= prev.song and PLAY.source == "manual" then
        runGame(function() startSong(c.song, "manual", nil, c.playMode == "one") end)
    end
    if c.playMode ~= prev.playMode then
        if PLAY.source == "manual" then PLAY.loop = (c.playMode == "one") end
    end
    if c.volume ~= prev.volume or c.playMode ~= prev.playMode then
        writeSettings(c, PLAY.source == "auto" and PLAY.loop or (c.playMode == "one"))
    end
    if c.showLyrics ~= prev.showLyrics and PLAY.active then
        if not c.showLyrics then
            if PLAY.widget then removeWidget(PLAY.widget); PLAY.widget = nil end
        else
            local pc = getPc()
            if pc then PLAY.widget = createWidget(pc) end
        end
    end
end
LoopAsync(1000, function()
    pollConfig()
    return false
end)

-- ---------- songs refresh ----------
local LAST_SONGS_KEY = nil
local function refreshSongs()
    local songs = parseSongs(readFile(SONGS_PATH))
    SONGS = songs
    local key = table.concat(songs, "\n")
    local c = readConfig()
    if not c then return end
    if #songs > 0 then
        if c.song ~= "" then
            local found = false
            for _, s in ipairs(songs) do if s == c.song then found = true; break end end
            if not found then
                log("[songs] saved song not found, reset to first: " .. tostring(c.song) .. " -> " .. tostring(songs[1]))
                c.song = songs[1] or ""
                writeConfigAtomically(c)
                LAST_CFG = c
            end
        elseif songs[1] then
            c.song = songs[1]
            writeConfigAtomically(c)
            LAST_CFG = c
        end
    end
    if key ~= LAST_SONGS_KEY then
        LAST_SONGS_KEY = key
        loadLabels()
        local cc = readConfig()
        if cc then
            if writeConfigAtomically(cc) then CONFIG_MIGRATION_DIRTY = false end
            c = cc
        end
        writeDescriptor(songs, c)
        LAST_ORDER_SIG = orderSig(c)
        log("[songs] " .. tostring(#songs) .. " songs")
        local orr = readFile(MUSIC_DIR .. "\\organize_result.txt")
        if orr then log("[organize] " .. orr:gsub("%s+$", "")) end
    end
end
LoopAsync(3000, function()
    refreshSongs()
    return false
end)

-- ---------- prewarm ----------
local PRE_GEN = 0
local function prewarm()
    PRE_GEN = PRE_GEN + 1
    local gen = PRE_GEN
    local step = 0
    LoopAsync(1000, function()
        if PRE_GEN ~= gen then return true end
        step = step + 1
        writeFile(HEARTBEAT_PATH, tostring(os.time() * 1000))
        if step == 2 then
            pcall(getSettingsCached)
            local c = readConfig()
            if not c then
                c = mergeDefaults({})
                writeConfigAtomically(c)
                LAST_CFG = c
            end
        elseif step == 3 then
            if not playerAlive() then pcall(launchPlayer) end
        elseif step == 4 then
            pcall(getWidgetClass)
        elseif step == 5 then
            pcall(refreshSongs)
        elseif step >= 6 then
            log("[prewarm] done")
            return true
        end
        return false
    end)
end
prewarm()

-- ---------- auto music events (no polling) ----------
-- Boss HP bar / damage / heal / death / battle-state hooks. No 250 ms tick.
EV.registerAutoEvents()
if type(RegisterLoadMapPostHook) == "function" then
    RegisterLoadMapPostHook(function()
        EV.registerAutoEvents()
    end)
end
log(string.format("[auto-event] active, hooks=%d failed=%d", EVENT_HOOKS_OK, EVENT_HOOKS_FAILED))

-- ---------- keybindings (from the menu; default None = no keys) ----------
-- Engine key names that PBZModsMenu saves, mapped to UE4SS's Key enum.
local KEY_BINDINGS, KEY_BY_NAME = {}, {}
local function addKey(name, enum)
    if name and enum ~= nil then
        local e = { name = name, key = enum }
        KEY_BINDINGS[#KEY_BINDINGS + 1] = e
        KEY_BY_NAME[name] = e
    end
end
for i = 1, 24 do addKey("F" .. i, Key["F" .. i]) end
for _, name in ipairs({ "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z" }) do
    addKey(name, Key[name])
end
local TOP_NUMBERS = { "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
for _, name in ipairs(TOP_NUMBERS) do addKey(name, Key[string.upper(name)]) end
addKey("SpaceBar", Key.SPACE)
addKey("Enter", Key.RETURN)
addKey("Tab", Key.TAB)
addKey("BackSpace", Key.BACKSPACE)
addKey("CapsLock", Key.CAPS_LOCK)
addKey("PageUp", Key.PAGE_UP)
addKey("PageDown", Key.PAGE_DOWN)
addKey("Home", Key.HOME)
addKey("End", Key.END)
addKey("Insert", Key.INS)
addKey("Delete", Key.DEL)
addKey("Left", Key.LEFT_ARROW)
addKey("Up", Key.UP_ARROW)
addKey("Right", Key.RIGHT_ARROW)
addKey("Down", Key.DOWN_ARROW)
for _, name in ipairs(TOP_NUMBERS) do addKey("NumPad" .. name, Key["NUM_" .. string.upper(name)]) end
addKey("Multiply", Key.MULTIPLY)
addKey("Add", Key.ADD)
addKey("Subtract", Key.SUBTRACT)
addKey("Decimal", Key.DECIMAL)
addKey("Divide", Key.DIVIDE)
addKey("Semicolon", Key.OEM_ONE)
addKey("Equals", Key.OEM_PLUS)
addKey("Comma", Key.OEM_COMMA)
addKey("Hyphen", Key.OEM_MINUS)
addKey("Period", Key.OEM_PERIOD)
addKey("Slash", Key.OEM_TWO)
addKey("Tilde", Key.OEM_THREE)
addKey("LeftBracket", Key.OEM_FOUR)
addKey("Backslash", Key.OEM_FIVE)
addKey("RightBracket", Key.OEM_SIX)
addKey("Apostrophe", Key.OEM_SEVEN)

local pressedPadSet

local function bindingParts(spec)
    local parts = {}
    if not spec or spec == "" or spec == "None" then return parts end
    for p in spec:gmatch("[^+]+") do parts[#parts + 1] = p end
    return parts
end

local function comboSpec(modifier, base)
    if not base or base == "" or base == "None" then return "" end
    if not modifier or modifier == "" or modifier == "None" then return base end
    return modifier .. "+" .. base
end

local function keyDownPart(name, trigger)
    -- SAFE MODE: never read game input from Lua.
    -- IsInputKeyDown / PlayerInput / InputKey all crash UE4SS natively here.
    -- A single registered key still works because the callback itself is the proof.
    return name == trigger
end

local function bindingDown(spec, trigger)
    local parts = bindingParts(spec)
    if #parts == 0 then return false end
    for _, p in ipairs(parts) do
        if not keyDownPart(p, trigger) then return false end
    end
    return true
end

local function handleKey(name)
    local c = PLAY.cfg or LAST_CFG or readConfig()
    if not c then return end
    -- Keyboard is single-key only: the safe Lua path cannot query modifier
    -- state, so a stored keyModifier is deliberately ignored.
    if bindingDown(c.playKey, name) then
        runGame(manualPlay)
    elseif bindingDown(c.stopKey, name) then
        runGame(manualStop)
    elseif bindingDown(c.nextKey, name) then
        runGame(function() manualNext(1) end)
    elseif bindingDown(c.prevKey, name) then
        runGame(function() manualNext(-1) end)
    end
end
local function registerKeys()
    local bound = {}
    for _, kb in ipairs(KEY_BINDINGS) do
        local name = kb.name
        local cb = function() handleKey(name) end
        local ok = pcall(RegisterKeyBindAsync, kb.key, {}, cb)
        if not ok then ok = pcall(RegisterKeyBind, kb.key, cb) end
        if ok then table.insert(bound, name) end
    end
    log("[keys] bound " .. tostring(#bound) .. " keys")
end
registerKeys()

-- Controller buttons are not part of UE4SS's Key enum.
-- PadState.exe reads XInput out-of-process and writes names; Lua only reads the
-- file. No PlayerInput / IsInputKeyDown / InputKey call is made from Lua.
local PAD_STATE_EXE = MUSIC_DIR .. [[\PadState.exe]]
local PAD_STATE_FILE = MUSIC_DIR .. [[\PadState.txt]]
local PAD_STATE_STARTED = false
local PAD_STATE, PAD_WARNED = {}, {}
local function pathExists(p)
    local f = io.open(p, "rb")
    if f then f:close(); return true end
    return false
end
local function ensurePadState()
    if PAD_STATE_STARTED then return end
    if not pathExists(PAD_STATE_EXE) then
        log("[pad] PadState.exe missing")
        return
    end
    local cmd = 'start "" "' .. PAD_STATE_EXE .. '"'
    local ok, err = pcall(os.execute, cmd)
    PAD_STATE_STARTED = ok
    log("[pad] PadState launch ok=" .. tostring(ok) .. (ok and "" or (" err=" .. tostring(err))))
end
pressedPadSet = function()
    local s = readFile(PAD_STATE_FILE)
    if not s then return nil end
    local ts, names = s:match("^(%d+)|(.*)$")
    ts = tonumber(ts)
    if not ts or ts <= 0 then return nil end
    if math.abs(os.time() - ts) > 2 then return nil end
    local set = {}
    for name in names:gmatch("%S+") do set[name] = true end
    return set
end
local function padDownFallback(name)
    -- The external reader is the only runtime gamepad source.
    return false
end
local function padBindingDown(spec, names)
    local parts = bindingParts(spec)
    if #parts == 0 then return false end
    for _, p in ipairs(parts) do
        local down
        if names then down = names[p] == true else down = padDownFallback(p) end
        if not down then return false end
    end
    return true
end
local function padAction(action, spec, fn, names)
    local down = padBindingDown(spec, names)
    if down and not PAD_STATE[action] then
        PAD_STATE[action] = true
        runGame(fn)
    elseif not down then
        PAD_STATE[action] = false
    end
end
local function padSpec(c, action)
    local first = c[action .. "Pad1"]
    local second = c[action .. "Pad2"]
    if not first or first == "" then first = "None" end
    if not second or second == "" then second = "None" end
    if first == "None" and second == "None" then return "" end
    if first == "None" then return second end
    if second == "None" then return first end
    return first .. "+" .. second
end
local function hasPadBindings(c)
    for _, action in ipairs({ "play", "stop", "next", "prev" }) do
        if padSpec(c, action) ~= "" then return true end
    end
    return false
end
local function pollPads()
    local c = PLAY.cfg or LAST_CFG or readConfig()
    if not c then return end
    -- With no controller action bound, do not read the gamepad state at all.
    -- This keeps A/X/B/Y and jump input completely outside this mod.
    if not hasPadBindings(c) then
        PAD_STATE = {}
        return
    end
    local names = pressedPadSet()
    padAction("play", padSpec(c, "play"), manualPlay, names)
    padAction("stop", padSpec(c, "stop"), manualStop, names)
    padAction("next", padSpec(c, "next"), function() manualNext(1) end, names)
    padAction("prev", padSpec(c, "prev"), function() manualNext(-1) end, names)
end
-- XInput is read by the external PadState.exe; this loop only polls a text file.
ensurePadState()
LoopAsync(100, function()
    pcall(pollPads)
    return false
end)
log("[pad] file reader enabled (XInput external, no Lua game input APIs)")

pcall(restoreMusic)
log("READY v38-event: manual + event-driven auto music (boss HP bar/damage/death, no input or object polling), order, next/prev keys, open folder; lyric timing/seek/font fix")
