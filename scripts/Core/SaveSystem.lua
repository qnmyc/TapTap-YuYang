-- ============================================================================
-- SaveSystem：本地存档管理
-- 职责：将 GameSession 序列化为存档 / 从存档恢复 GameSession、
--       管理人工存档槽位（32 个）、检查存档版本、安全处理
--       不存在/损坏/版本不兼容的存档。
-- 人工槽位：slot01 ～ slot32（内部 ID 与界面编号统一两位格式）；
--           自动槽 auto 独立，不计入 32 个人工槽位。
--
-- 兼容策略（16 → 32 槽升级）：
--   1. 一个槽位只对应一个文件，按「存在即优先」解析：旧格式文件
--      （slot1.json…slot16.json）存在 → 它就是该槽位的文件（原地升级，
--      不批量改名、不复制为两份）；否则用规范文件名（slot01.json…）。
--      这样损坏测试等直接按 FileName 写入的夹具也落在槽位真实文件上，
--      不会出现「新文件影子遮住旧文件」的错位。
--   2. 不批量改名、不删除旧存档。
--   3. slot17 ～ slot32 一律使用规范文件名；无存档时显示空槽。
--   4. 存档版本号向前兼容：v1 ～ v4 均可读取（缺失字段走默认值），
--      高于当前版本视为不兼容拒绝。
-- ============================================================================

local GameSession = require("Core/GameSession")

local SaveSystem = {}
SaveSystem.__index = SaveSystem
---@class SaveSystem

-- 存档结构版本跟随 GameSession（v4 = 战斗回合快照）。
SaveSystem.SAVE_VERSION = GameSession.SAVE_VERSION
SaveSystem.SAVE_DIR = "saves"
SaveSystem.SLOT_COUNT = 32
SaveSystem.AUTO_SLOT = "auto"

---@param app table
---@return table
function SaveSystem.New(app)
    local self = setmetatable({}, SaveSystem)
    self.app = app
    ---@type number|nil 最近使用的人工槽位（仅运行时记忆，不写存档）
    self.lastUsedManualSlot_ = nil
    self:EnsureDir()
    return self
end

-- ---------------------------------------------------------------------------
-- 槽位标识与文件解析
-- ---------------------------------------------------------------------------

--- 规范化槽位 ID：数字/裸数字字符串统一为两位格式（1 → "01"）；
--- auto 原样返回；其他字符串原样返回。
---@param slotId string|number
---@return string
function SaveSystem.NormalizeSlotId(slotId)
    if slotId == SaveSystem.AUTO_SLOT then
        return SaveSystem.AUTO_SLOT
    end
    local n = tonumber(slotId)
    if n then
        return string.format("%02d", n)
    end
    return tostring(slotId)
end

--- 槽位的当前文件路径：旧格式文件存在即返回它（槽位身份 = 文件所在处，
--- 原地升级不复制两份）；否则返回规范文件名（新建位置）。
--- 自动槽固定 auto.json。
---@param slotId string|number
---@return string
function SaveSystem:FileName(slotId)
    local id = SaveSystem.NormalizeSlotId(slotId)
    if id == SaveSystem.AUTO_SLOT then
        return SaveSystem.SAVE_DIR .. "/auto.json"
    end
    local legacy = SaveSystem.SAVE_DIR .. "/slot" .. tostring(tonumber(id) or id) .. ".json"
    if tonumber(id) and fileSystem:FileExists(legacy) then
        return legacy
    end
    return SaveSystem.SAVE_DIR .. "/slot" .. id .. ".json"
end

--- 旧格式文件名（slot1.json …），仅人工槽位存在
---@param slotId string|number
---@return string|nil
function SaveSystem:LegacyFileName(slotId)
    local id = SaveSystem.NormalizeSlotId(slotId)
    if id == SaveSystem.AUTO_SLOT then
        return nil
    end
    local n = tonumber(id)
    if not n then
        return nil
    end
    return SaveSystem.SAVE_DIR .. "/slot" .. tostring(n) .. ".json"
end

--- 解析槽位当前实际使用的文件（旧格式文件存在即优先：槽位的文件就是它，
--- 原地升级不复制为两份；否则用规范文件）。
---@param slotId string|number
---@return string|nil 实际文件路径（不存在返回 nil）
function SaveSystem:ResolveSlotFile(slotId)
    local legacy = self:LegacyFileName(slotId)
    if legacy and fileSystem:FileExists(legacy) then
        return legacy
    end
    local canonical = self:FileName(slotId)
    if fileSystem:FileExists(canonical) then
        return canonical
    end
    return nil
end

--- 写入目标文件：与 ResolveSlotFile 同一语义——已有旧格式文件的槽位继续
--- 写旧文件名（原地升级，不产生重复文件）；否则写规范文件名。
---@param slotId string|number
---@return string
function SaveSystem:WriteFileName(slotId)
    local legacy = self:LegacyFileName(slotId)
    if legacy and fileSystem:FileExists(legacy) then
        return legacy
    end
    return self:FileName(slotId)
end

function SaveSystem:EnsureDir()
    if not fileSystem:DirExists(SaveSystem.SAVE_DIR) then
        fileSystem:CreateDir(SaveSystem.SAVE_DIR)
    end
end

--- 界面显示用槽位编号（"01" ～ "32"）
---@param slotId string|number
---@return string
function SaveSystem.SlotLabel(slotId)
    return SaveSystem.NormalizeSlotId(slotId)
end

-- ---------------------------------------------------------------------------
-- 保存 / 读取 / 删除
-- ---------------------------------------------------------------------------

--- 将当前 GameSession 保存到指定槽位
---@param slotId string|number
---@return boolean ok, string|nil err
function SaveSystem:Save(slotId)
    local session = self.app:GetSession()
    if not session then
        return false, "当前没有可保存的游戏进度"
    end
    local data = session:ToSaveData()
    data.savedAt = os.time()
    local name = self:WriteFileName(slotId)
    local ok, err = pcall(function()
        local file = File(name, FILE_WRITE)
        if not file:IsOpen() then
            error("无法打开存档文件")
        end
        file:WriteString(cjson.encode(data))
        file:Close()
    end)
    if not ok then
        return false, "保存失败：" .. tostring(err)
    end
    if slotId ~= SaveSystem.AUTO_SLOT then
        self.lastUsedManualSlot_ = tonumber(SaveSystem.NormalizeSlotId(slotId))
    end
    print("[SaveSystem] 已保存到 " .. name .. "（state=" .. tostring(session.currentState) .. "）")
    return true, nil
end

--- 自动存档（剧情检查点专用槽位）
---@return boolean, string|nil
function SaveSystem:SaveAutosave()
    return self:Save(SaveSystem.AUTO_SLOT)
end

--- 从指定槽位读取存档并恢复 GameSession
---@param slotId string|number
---@return GameSession|nil session
---@return string|nil err
function SaveSystem:Load(slotId)
    local name = self:ResolveSlotFile(slotId)
    if not name then
        return nil, "存档不存在"
    end
    local file = File(name, FILE_READ)
    if not file or not file:IsOpen() then
        return nil, "无法打开存档文件"
    end
    local content = file:ReadString()
    file:Close()

    local ok, data = pcall(cjson.decode, content)
    if not ok or type(data) ~= "table" then
        return nil, "存档文件损坏"
    end
    -- 向前兼容：v1 ～ 当前版本均可读取（缺失字段走默认值）；
    -- 高于当前版本或无版本号视为不兼容。
    local version = data.saveVersion
    if type(version) ~= "number" or version > SaveSystem.SAVE_VERSION then
        return nil, "存档版本不兼容（存档 v" .. tostring(version)
            .. "，当前最高支持 v" .. tostring(SaveSystem.SAVE_VERSION) .. "）"
    end

    local session = GameSession.New()
    local ok2, err2 = session:RestoreFromSaveData(data)
    if not ok2 then
        return nil, err2
    end
    if slotId ~= SaveSystem.AUTO_SLOT then
        self.lastUsedManualSlot_ = tonumber(SaveSystem.NormalizeSlotId(slotId))
    end
    print("[SaveSystem] 已读取 " .. name .. "（state=" .. tostring(session.currentState)
        .. " node=" .. tostring(session.currentStoryNode) .. "）")
    return session, nil
end

--- 删除指定槽位存档（调用方必须先经过确认流程；不存在视为成功）
---@param slotId string|number
---@return boolean ok, string|nil err
function SaveSystem:Delete(slotId)
    if slotId == SaveSystem.AUTO_SLOT then
        return false, "自动存档槽位不允许删除"
    end
    local name = self:ResolveSlotFile(slotId)
    if not name then
        return true, nil
    end
    local ok = fileSystem:Delete(name)
    if not ok then
        return false, "删除失败：" .. tostring(name)
    end
    print("[SaveSystem] 已删除存档 " .. name)
    return true, nil
end

--- 查询槽位信息（用于存读档界面显示）
---@param slotId string|number
---@return table info { exists, corrupt?, currentState?, currentStoryNode?, savedAt?, saveVersion? }
function SaveSystem:GetSlotInfo(slotId)
    local name = self:ResolveSlotFile(slotId)
    if not name then
        return { exists = false }
    end
    local ok, data = pcall(function()
        local file = File(name, FILE_READ)
        if not file:IsOpen() then
            error("open failed")
        end
        local content = file:ReadString()
        file:Close()
        return cjson.decode(content)
    end)
    if not ok or type(data) ~= "table" then
        return { exists = true, corrupt = true }
    end
    return {
        exists = true,
        corrupt = false,
        saveVersion = data.saveVersion,
        currentState = data.currentState,
        currentStoryNode = data.currentStoryNode,
        playTime = data.playTime,
        savedAt = data.savedAt,
        inventoryCount = type(data.inventory) == "table" and #data.inventory or 0,
    }
end

--- 批量查询全部人工槽位信息（1 ～ SLOT_COUNT）
---@return table[] infos 下标 = 槽位序号
function SaveSystem:GetAllSlotInfos()
    local infos = {}
    for i = 1, SaveSystem.SLOT_COUNT do
        infos[i] = self:GetSlotInfo(i)
    end
    return infos
end

-- ---------------------------------------------------------------------------
-- 最近使用槽位（暂停进入存读档时的默认定位，仅运行时记忆）
-- ---------------------------------------------------------------------------

---@return number|nil
function SaveSystem:GetLastUsedManualSlot()
    return self.lastUsedManualSlot_
end

return SaveSystem
