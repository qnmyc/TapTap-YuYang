-- ============================================================================
-- TestItemData：测试物品定义（仅供测试/开发验证，不进入正式新游戏流程）
-- 注意：注册物品定义 ≠ 注入物品。定义在启动时注册（保证含测试物品的
--       测试存档可被校验/读取）；物品实体只通过 FillTestInventory
--       由测试入口显式注入，正式新游戏背包始终为空。
-- ============================================================================

local InventoryModel = require("Core/InventoryModel")

local TestItemData = {}

-- 测试物品定义（icon 为占位色块标识，正式美术后替换）
local TEST_DEFINITIONS = {
    {
        item_id = "test_talisman",
        name = "测试符纸",
        description = "仅供测试的符纸道具，用于验证堆叠与详情显示。",
        icon = "talisman",
        max_stack = 5,
        category = "consumable",
        usable = true,
        story_flags = { "test_flag_talisman" },
    },
    {
        item_id = "test_note",
        name = "测试字条",
        description = "仅供测试的字条道具，不可堆叠（max_stack=1）。",
        icon = "note",
        max_stack = 1,
        category = "clue",
        usable = false,
        story_flags = { "test_flag_note" },
    },
    {
        item_id = "test_medicine",
        name = "测试药品",
        description = "仅供测试的药品道具，验证数量增减与堆叠上限。",
        icon = "medicine",
        max_stack = 3,
        category = "consumable",
        usable = true,
        story_flags = {},
    },
}

--- 注册全部测试物品定义（启动时调用一次）
function TestItemData.RegisterAll()
    for _, def in ipairs(TEST_DEFINITIONS) do
        InventoryModel.RegisterDefinition(def)
    end
    print("[TestItemData] 已注册 " .. #TEST_DEFINITIONS .. " 个测试物品定义")
end

-- 填充专用物品定义（动态注册，仅供填充夹具使用，不进入正式物品表）：
-- 单堆叠设计下「同一物品只占一格」，要填满多格必须使用不同 item_id。
local FILL_COUNT = 28

local function registerFillDefinitions()
    for i = 1, FILL_COUNT do
        local id = string.format("test_fill_%02d", i)
        if not InventoryModel.GetDefinition(id) then
            InventoryModel.RegisterDefinition({
                item_id = id,
                name = string.format("测试填充物 %02d", i),
                description = "填充背包用的测试物品。",
                icon = "fill",
                max_stack = 1,
                category = "misc",
                usable = false,
                story_flags = {},
            })
        end
    end
end

--- 用测试数据填充背包（仅测试入口调用，不进入正式新游戏）。
--- 填充 30 个堆叠（接近 32 容量上限，保留 2 个空格验证空格显示）：
---   测试符纸 ×5 满堆叠（1 格）+ 测试药品 ×2（1 格）
---   + 28 种不可堆叠填充物（各 1 格）= 30 格。
---@param model InventoryModel
---@return number 填充的堆叠数
function TestItemData.FillTestInventory(model)
    model:Clear()
    registerFillDefinitions()
    local filled = 0
    -- 1 个满堆叠符纸（验证满堆叠显示）
    local ok = model:AddItem("test_talisman", 5)
    filled = filled + (ok and 1 or 0)
    -- 1 组药品（验证普通堆叠显示）
    ok = model:AddItem("test_medicine", 2)
    filled = filled + (ok and 1 or 0)
    -- 28 种填充物各占 1 格（单堆叠设计：不同 item_id 才能占多格）
    for i = 1, FILL_COUNT do
        ok = model:AddItem(string.format("test_fill_%02d", i), 1)
        filled = filled + (ok and 1 or 0)
    end
    print("[TestItemData] 测试背包填充完成：" .. filled .. " 格（容量 "
        .. model:GetCapacity() .. "，保留 2 个空格）")
    return filled
end

return TestItemData
