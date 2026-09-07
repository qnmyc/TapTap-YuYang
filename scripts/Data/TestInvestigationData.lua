-- ============================================================================
-- 测试调查目标数据（占位）
-- 职责：集中存放调查目标与完成规则，与调查流程逻辑分离。
--       该结构未来可被 EXPLORATION 状态复用：由角色靠近物体触发调查，
--       但调查数据本身无需重写。
-- ============================================================================

local M = {}

-- 调查目标通用结构：
--   id               唯一标识
--   displayName      显示名称
--   firstDialogueId  首次调查播放的剧情节点
--   repeatDialogueId 重复调查播放的剧情节点
--   requiredFlag     可选：前置条件 flag（v1 未使用）
--   setFlag          调查完成后设置的 flag
--   isRequired       是否必要目标（影响流程完成判定）
M.targets = {
    {
        id = "test_item",
        displayName = "旧档案盒",
        firstDialogueId = "investigate_item_first",
        repeatDialogueId = "investigate_item_repeat",
        requiredFlag = nil,
        setFlag = "investigated_test_item",
        isRequired = true,
    },
    -- 后续需要更多目标时按相同结构追加即可。
}

-- 调查流程完成规则（仅用于占位测试）
M.completionRule = {
    requireAllRequired = true,  -- 所有必要目标均已调查
    requireRepeatRead = true,   -- 且所有必要目标的重复调查文本均已播放
}

-- 必要调查完成后播放的结束剧情节点
M.COMPLETION_NODE = "investigation_complete"

-- 结束剧情播放完毕后设置的完成 flag（避免重复触发结束剧情）
M.FLOW_DONE_FLAG = "test_flow_completed"

return M
