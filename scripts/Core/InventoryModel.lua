-- ============================================================================
-- InventoryModel：背包数据模型（纯功能框架）
-- 职责：背包容器数据结构 + 增删改查 + 堆叠规则 + 存档序列化/校验。
--
-- 堆叠设计（本轮明确为「可溢出多堆叠」，以支持测试数据填满 32 格）：
--   1. 最大容量 CAPACITY=32 格；每格是一个堆叠（stack）。
--   2. 相同物品优先合并进「还有空间」的现有堆叠（quantity+count<=max_stack）；
--      合并不下时新数量占用下一个空格（第二个堆叠）——即「达到单格上限后
--      新数量占用第二格」，不静默丢失物品。
--   3. 背包 32 格全部占满且无法合并时，新增返回明确错误 FULL。
--   4. 物品以 item_id（稳定机器 ID）为唯一标识，禁止用名称作为标识。
--   5. 界面（InventoryView）只读模型 + 经模型修改；模型变化后通过
--      变更监听器通知界面刷新。模型写入挂载的 GameSession（存档数据源），
--      界面不直接改存档数据。
--   6. 背包 UI 临时状态（选中项/详情开关/滚动位置）不进模型、不进存档。
-- ============================================================================

local UI = require("urhox-libs/UI")

local InventoryModel = {}
InventoryModel.__index = InventoryModel
---@class InventoryModel

InventoryModel.CAPACITY = 32
InventoryModel.INVENTORY_SAVE_VERSION = 1

-- 错误码（添加/移除/修改失败时返回，调用方可据此提示）
InventoryModel.ERR = {
    UNKNOWN_ITEM = "unknown_item",   -- 未注册的物品 ID
    INVALID_COUNT = "invalid_count", -- 数量非法（非正整数/单次超单格上限）
    FULL = "full",                   -- 背包已满（32 格占满且无法合并）
    NOT_FOUND = "not_found",         -- 背包中没有该物品
    INSUFFICIENT = "insufficient",   -- 移除数量超过持有数量
}

-- 物品定义注册表（静态元数据，不属于存档内容）
---@type table<string, table>
InventoryModel.DEFINITIONS = {}

--- 注册一个物品定义。
---@param def table { item_id, name, description, icon, max_stack,
---                  category, usable, story_flags }
function InventoryModel.RegisterDefinition(def)
    if type(def) ~= "table" or type(def.item_id) ~= "string" or def.item_id == "" then
        log:Write(LOG_WARNING, "InventoryModel: 非法物品定义已忽略")
        return
    end
    local normalized = {
        item_id = def.item_id,
        name = type(def.name) == "string" and def.name or def.item_id,
        description = type(def.description) == "string" and def.description or "",
        icon = type(def.icon) == "string" and def.icon or "",
        image = type(def.image) == "string" and def.image or nil,
        max_stack = (type(def.max_stack) == "number" and def.max_stack >= 1)
            and math.floor(def.max_stack) or 1,
        category = type(def.category) == "string" and def.category or "misc",
        usable = def.usable == true,
        story_flags = type(def.story_flags) == "table" and def.story_flags or {},
    }
    InventoryModel.DEFINITIONS[normalized.item_id] = normalized
end

---@param itemId string
---@return table|nil
function InventoryModel.GetDefinition(itemId)
    return InventoryModel.DEFINITIONS[itemId]
end

--- 校验存档中的背包槽位列表（旧存档缺字段/非法数据统一走这里）。
--- 多堆叠设计：允许同一物品出现多条（各为独立堆叠），每条独立校验；
--- 未知物品、非正整数数量、零数量、超过该物品堆叠上限 → 丢弃该条；
--- 超过容量上限的多余条目丢弃。
---@param saved table|nil
---@return table[] 合法的 { item_id, quantity } 列表
function InventoryModel.ValidateSavedSlots(saved)
    ---@type table[]
    local result = {}
    if type(saved) ~= "table" then
        return result
    end
    for _, entry in ipairs(saved) do
        if type(entry) == "table" and type(entry.item_id) == "string" then
            local def = InventoryModel.DEFINITIONS[entry.item_id]
            local q = entry.quantity
            local valid = def ~= nil
                and type(q) == "number"
                and q == math.floor(q)
                and q >= 1
                and q <= def.max_stack
            if valid then
                if #result >= InventoryModel.CAPACITY then
                    print("[Inventory] 存档校验：超出容量上限的条目已丢弃")
                else
                    result[#result + 1] = { item_id = entry.item_id, quantity = q }
                end
            else
                print("[Inventory] 存档校验：丢弃非法条目 item_id="
                    .. tostring(entry.item_id) .. " quantity=" .. tostring(q))
            end
        end
    end
    return result
end

---@return InventoryModel
function InventoryModel.New()
    local self = setmetatable({}, InventoryModel)
    ---@type table[] 堆叠列表 { item_id, quantity }（槽位顺序）
    self.stacks_ = {}
    ---@type GameSession|nil 挂载的存档数据源
    self.session_ = nil
    ---@type function[]
    self.listeners_ = {}
    return self
end

-- ---------------------------------------------------------------------------
-- 会话绑定（新游戏/读档时调用）
-- ---------------------------------------------------------------------------

--- 从 GameSession 收养背包数据（新游戏 = 空背包；读档 = 存档数据）。
---@param session GameSession|nil
function InventoryModel:AdoptFromSession(session)
    self.session_ = session
    if session and type(session.inventory) == "table" then
        -- RestoreFromSaveData 已校验，这里再做一次防御性校验
        self.stacks_ = InventoryModel.ValidateSavedSlots(session.inventory)
    else
        self.stacks_ = {}
    end
    print("[Inventory] 收养会话背包数据：" .. #self.stacks_ .. " 格占用")
    self:Notify()
end

--- 把当前堆叠写回挂载的 GameSession（存档数据源）
function InventoryModel:WriteToSession()
    if not self.session_ then
        return
    end
    self.session_.inventory = self:SerializeSlots()
    self.session_.inventoryVersion = InventoryModel.INVENTORY_SAVE_VERSION
end

--- 序列化为存档结构（纯数据）
---@return table[]
function InventoryModel:SerializeSlots()
    local out = {}
    for i, stack in ipairs(self.stacks_) do
        out[i] = { item_id = stack.item_id, quantity = stack.quantity }
    end
    return out
end

-- ---------------------------------------------------------------------------
-- 查询
-- ---------------------------------------------------------------------------

---@param itemId string
---@return boolean
function InventoryModel:HasItem(itemId)
    return self:FindStackIndex(itemId) ~= nil
end

--- 某物品的总持有数量（跨所有堆叠求和）
---@param itemId string
---@return number
function InventoryModel:GetItemCount(itemId)
    local total = 0
    for _, stack in ipairs(self.stacks_) do
        if stack.item_id == itemId then
            total = total + stack.quantity
        end
    end
    return total
end

--- 第一个含该物品的堆叠下标
---@param itemId string
---@return number|nil
function InventoryModel:FindStackIndex(itemId)
    for i, stack in ipairs(self.stacks_) do
        if stack.item_id == itemId then
            return i
        end
    end
    return nil
end

--- 第一个「还能容纳 count 个该物品」的堆叠下标
---@param itemId string
---@param count number
---@return number|nil
function InventoryModel:FindStackIndexWithRoom(itemId, count)
    local def = InventoryModel.DEFINITIONS[itemId]
    if not def then
        return nil
    end
    for i, stack in ipairs(self.stacks_) do
        if stack.item_id == itemId and stack.quantity + count <= def.max_stack then
            return i
        end
    end
    return nil
end

--- 取得指定槽位的堆叠（拷贝；空格返回 nil）
---@param index number 1-based
---@return table|nil
function InventoryModel:GetStack(index)
    local stack = self.stacks_[index]
    if not stack then
        return nil
    end
    return { item_id = stack.item_id, quantity = stack.quantity }
end

---@return number 已占用格数
function InventoryModel:GetUsedSlots()
    return #self.stacks_
end

---@return number 剩余容量
function InventoryModel:GetFreeSlots()
    return InventoryModel.CAPACITY - #self.stacks_
end

---@return number
function InventoryModel:GetCapacity()
    return InventoryModel.CAPACITY
end

---@return table[] 堆叠列表拷贝
function InventoryModel:GetStacks()
    local out = {}
    for i, stack in ipairs(self.stacks_) do
        out[i] = { item_id = stack.item_id, quantity = stack.quantity }
    end
    return out
end

-- ---------------------------------------------------------------------------
-- 修改（全部经模型；完成后写回会话并通知界面）
-- ---------------------------------------------------------------------------

--- 添加物品（多堆叠溢出语义）：
---   1. 若有「能完整容纳本次数量」的现有堆叠 → 合并进该堆叠；
---   2. 否则若还有空格 → 占用下一个空格（新堆叠，即达到单格上限后占用第二格）；
---   3. 否则（32 格满且无处合并）→ 返回 FULL，不静默丢失物品。
--- 单次添加数量不得超过该物品 max_stack（超出视为非法，不分拆）。
---@param itemId string
---@param count number|nil 默认 1
---@return boolean ok
---@return string|nil err 错误描述
---@return string|nil code InventoryModel.ERR.*
function InventoryModel:AddItem(itemId, count)
    count = count or 1
    local def = InventoryModel.DEFINITIONS[itemId]
    if type(itemId) ~= "string" or not def then
        return false, "未知物品：" .. tostring(itemId), InventoryModel.ERR.UNKNOWN_ITEM
    end
    if type(count) ~= "number" or count ~= math.floor(count) or count < 1 then
        return false, "数量非法", InventoryModel.ERR.INVALID_COUNT
    end
    if count > def.max_stack then
        return false, string.format("超过单格上限（%d/%d）", count, def.max_stack),
            InventoryModel.ERR.INVALID_COUNT
    end
    -- 1. 合并进有空间的现有堆叠
    local mergeIndex = self:FindStackIndexWithRoom(itemId, count)
    if mergeIndex then
        self.stacks_[mergeIndex].quantity = self.stacks_[mergeIndex].quantity + count
    else
        -- 2. 占用下一个空格（达到单格上限后新数量占用第二格）
        if #self.stacks_ >= InventoryModel.CAPACITY then
            return false, "背包已满", InventoryModel.ERR.FULL
        end
        self.stacks_[#self.stacks_ + 1] = { item_id = itemId, quantity = count }
    end
    self:WriteToSession()
    self:Notify()
    return true, nil, nil
end

--- 移除物品（跨该物品的所有堆叠扣除；数量不足时整体拒绝，不部分移除）
---@param itemId string
---@param count number|nil 默认 1
---@return boolean ok, string|nil err, string|nil code
function InventoryModel:RemoveItem(itemId, count)
    count = count or 1
    if type(count) ~= "number" or count ~= math.floor(count) or count < 1 then
        return false, "数量非法", InventoryModel.ERR.INVALID_COUNT
    end
    local total = self:GetItemCount(itemId)
    if total == 0 then
        return false, "背包中没有该物品", InventoryModel.ERR.NOT_FOUND
    end
    if count > total then
        return false, string.format("数量不足（持有 %d，需要移除 %d）",
            total, count), InventoryModel.ERR.INSUFFICIENT
    end
    -- 从后往前扣除，清空的堆叠删除
    local remaining = count
    for i = #self.stacks_, 1, -1 do
        if remaining <= 0 then
            break
        end
        local stack = self.stacks_[i]
        if stack.item_id == itemId then
            local take = math.min(stack.quantity, remaining)
            stack.quantity = stack.quantity - take
            remaining = remaining - take
            if stack.quantity <= 0 then
                table.remove(self.stacks_, i)
            end
        end
    end
    self:WriteToSession()
    self:Notify()
    return true, nil, nil
end

--- 移除整个槽位（1-based）
---@param index number
---@return boolean ok, string|nil err
function InventoryModel:RemoveStack(index)
    if not self.stacks_[index] then
        return false, "该槽位为空"
    end
    table.remove(self.stacks_, index)
    self:WriteToSession()
    self:Notify()
    return true, nil
end

--- 直接设置某物品总数量（0 = 移除该物品全部堆叠）。
--- 内部先清空该物品现有堆叠，再按 max_stack 分块重新入格；所需格数超过
--- 可用容量时返回 FULL（不改动背包）。
---@param itemId string
---@param quantity number
---@return boolean ok, string|nil err, string|nil code
function InventoryModel:SetQuantity(itemId, quantity)
    local def = InventoryModel.DEFINITIONS[itemId]
    if type(itemId) ~= "string" or not def then
        return false, "未知物品：" .. tostring(itemId), InventoryModel.ERR.UNKNOWN_ITEM
    end
    if type(quantity) ~= "number" or quantity ~= math.floor(quantity) or quantity < 0 then
        return false, "数量非法", InventoryModel.ERR.INVALID_COUNT
    end
    -- 计算分块（每块 <= max_stack）
    local chunks = {}
    local remaining = quantity
    while remaining > 0 do
        local c = math.min(remaining, def.max_stack)
        chunks[#chunks + 1] = c
        remaining = remaining - c
    end
    -- 清空该物品现有堆叠后可释放的格数
    local ownSlots = 0
    for _, stack in ipairs(self.stacks_) do
        if stack.item_id == itemId then
            ownSlots = ownSlots + 1
        end
    end
    local freeAfter = self:GetFreeSlots() + ownSlots
    if #chunks > freeAfter then
        return false, "背包已满", InventoryModel.ERR.FULL
    end
    -- 移除现有堆叠
    for i = #self.stacks_, 1, -1 do
        if self.stacks_[i].item_id == itemId then
            table.remove(self.stacks_, i)
        end
    end
    -- 重新入格
    for _, c in ipairs(chunks) do
        self.stacks_[#self.stacks_ + 1] = { item_id = itemId, quantity = c }
    end
    self:WriteToSession()
    self:Notify()
    return true, nil, nil
end

--- 清空背包（测试/调试用；正式流程请逐件移除）
function InventoryModel:Clear()
    self.stacks_ = {}
    self:WriteToSession()
    self:Notify()
end

-- ---------------------------------------------------------------------------
-- 变更通知
-- ---------------------------------------------------------------------------

---@param fn fun()
---@return number listenerId
function InventoryModel:AddChangeListener(fn)
    self.listeners_[#self.listeners_ + 1] = fn
    return #self.listeners_
end

---@param fn fun()
function InventoryModel:RemoveChangeListener(fn)
    for i, listener in ipairs(self.listeners_) do
        if listener == fn then
            table.remove(self.listeners_, i)
            return
        end
    end
end

function InventoryModel:Notify()
    for _, listener in ipairs(self.listeners_) do
        local ok, err = pcall(listener)
        if not ok then
            print("[Inventory][ERROR] 变更监听器失败: " .. tostring(err))
        end
    end
end

-- ---------------------------------------------------------------------------
-- UI 便捷（调用方统一入口：添加结果的 Toast 提示，只提示一次）
-- ---------------------------------------------------------------------------

--- 按 AddItem 的返回结果显示一次 Toast（背包满等明确反馈）。
---@param ok boolean
---@param err string|nil
---@param code string|nil
---@return boolean ok 原样返回，便于链式使用
function InventoryModel.ReportAddResult(ok, err, code)
    if ok then
        return true
    end
    local toastType = "warning"
    if code == InventoryModel.ERR.UNKNOWN_ITEM then
        toastType = "error"
    end
    if UI and UI.Toast then
        UI.Toast.Show(tostring(err or "添加失败"), { type = toastType, duration = 1.8 })
    end
    print("[Inventory] 添加失败: " .. tostring(err) .. "（code=" .. tostring(code) .. "）")
    return false
end

return InventoryModel
