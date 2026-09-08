-- ============================================================================
-- SettingsManager：全局设置管理（独立于游戏存档）
-- 职责：读取/保存全局偏好（音乐音量 / 亮度 / 音效音量）、
--       应用设置到运行时（Audio master gain、画面亮度蒙层）。
-- 设置不属于 GameSession，不随存读档走；缺失/损坏时回退默认值。
-- ============================================================================

---@class SettingsManager
---@field app table
---@field values table<string, number>
local SettingsManager = {}
SettingsManager.__index = SettingsManager

SettingsManager.FILE = "saves/settings.json"

-- 默认值（0-100）
SettingsManager.DEFAULTS = {
    musicVolume = 100,   -- 音乐音量
    brightness = 100,    -- 亮度
    soundEffectsVolume = 100, -- 音效音量
}

---@param app table
---@return table
function SettingsManager.New(app)
    local self = setmetatable({}, SettingsManager)
    self:Init(app)
    return self
end

---@param app table
function SettingsManager:Init(app)
    self.app = app
    self.values = {}
    for k, v in pairs(SettingsManager.DEFAULTS) do
        self.values[k] = v
    end
    self:Load()
    self:ApplyAll()
end

-- ---------------------------------------------------------------------------
-- 持久化
-- ---------------------------------------------------------------------------

--- 确保设置目录存在
function SettingsManager:EnsureDir()
    if not fileSystem:DirExists("saves") then
        fileSystem:CreateDir("saves")
    end
end

--- 从磁盘读取设置（缺失/损坏时保留默认值）
function SettingsManager:Load()
    if not fileSystem:FileExists(SettingsManager.FILE) then
        return
    end
    local ok, data = pcall(function()
        local file = File(SettingsManager.FILE, FILE_READ)
        if not file:IsOpen() then
            error("open failed")
        end
        local content = file:ReadString()
        file:Close()
        return cjson.decode(content)
    end)
    if not ok or type(data) ~= "table" then
        print("[SettingsManager] 设置文件损坏，使用默认值")
        return
    end
    -- 兼容原型阶段的旧字段，首次保存后会写入新字段。
    if type(data.soundEffectsVolume) ~= "number" and type(data.voiceVolume) == "number" then
        data.soundEffectsVolume = data.voiceVolume
    end
    for k in pairs(SettingsManager.DEFAULTS) do
        if type(data[k]) == "number" then
            self.values[k] = math.max(0, math.min(100, data[k]))
        end
    end
    print("[SettingsManager] 已读取设置: music=" .. self.values.musicVolume
        .. " brightness=" .. self.values.brightness
        .. " sfx=" .. self.values.soundEffectsVolume)
end

--- 保存设置到磁盘
function SettingsManager:Save()
    self:EnsureDir()
    local ok, err = pcall(function()
        local file = File(SettingsManager.FILE, FILE_WRITE)
        if not file:IsOpen() then
            error("无法打开设置文件")
        end
        file:WriteString(cjson.encode(self.values))
        file:Close()
    end)
    if ok then
        print("[SettingsManager] 设置已保存")
    else
        print("[SettingsManager] 设置保存失败: " .. tostring(err))
    end
end

-- ---------------------------------------------------------------------------
-- 读写与应用
-- ---------------------------------------------------------------------------

--- 读取某个设置值（0-100）
---@param key string
---@return number
function SettingsManager:Get(key)
    return self.values[key]
end

--- 更新设置值并立即应用到运行时（不落盘，落盘由 Save 负责）
---@param key string
---@param value number
function SettingsManager:Set(key, value)
    if SettingsManager.DEFAULTS[key] == nil then
        return
    end
    self.values[key] = math.max(0, math.min(100, value))
    self:Apply(key)
end

--- 应用全部设置
function SettingsManager:ApplyAll()
    for k in pairs(SettingsManager.DEFAULTS) do
        self:Apply(k)
    end
end

--- 应用单项设置到运行时
---@param key string
function SettingsManager:Apply(key)
    if key == "musicVolume" then
        self:ApplyAudioGain(SOUND_MUSIC, self.values.musicVolume)
    elseif key == "soundEffectsVolume" then
        self:ApplyAudioGain(SOUND_EFFECT, self.values.soundEffectsVolume)
    elseif key == "brightness" then
        local ui = self.app:GetUI()
        if ui and ui.SetBrightness then
            ui:SetBrightness(self.values.brightness)
        end
    end
end

--- 音频 master gain（audio 不可用时静默忽略，不打断游戏）
---@param soundType string
---@param volume number 0-100
function SettingsManager:ApplyAudioGain(soundType, volume)
    if not audio then
        return
    end
    local ok, err = pcall(function()
        audio:SetMasterGain(soundType, volume / 100)
    end)
    if not ok then
        print("[SettingsManager] 音量应用失败 type=" .. tostring(soundType)
            .. " err=" .. tostring(err))
    end
end

return SettingsManager
