-- ============================================================================
-- InputDebug：输入链路调试开关（默认关闭，不影响正常运行）
-- 用途：排查「选项/按钮可显示但无法点击」类问题时，用
--   `-debug-input` 启动参数打开，打印完整输入链路：
--     原始屏幕坐标 → 归一化基准坐标 → 安全画面过滤 → 状态栈顶 →
--     选项可见/可用/矩形/HitRect → 命中控件 → 选择提交 → 跳转目标。
-- 修复完成且确认无回归后，正常启动不带该参数，日志不会刷屏。
-- ============================================================================

local InputDebug = {}

---@type boolean|nil 首次调用后缓存（启动参数不会变化）
local enabled_ = nil

--- 是否启用输入链路调试日志
---@return boolean
function InputDebug.IsEnabled()
    if enabled_ == nil then
        enabled_ = false
        local ok, args = pcall(GetArguments)
        if ok and type(args) == "table" then
            for _, arg in ipairs(args) do
                if arg == "-debug-input" then
                    enabled_ = true
                    break
                end
            end
        end
    end
    return enabled_
end

--- 带前缀的调试日志（未启用时零开销）
---@param ... any
function InputDebug.Log(...)
    if not InputDebug.IsEnabled() then
        return
    end
    print("[InputDebug] " .. string.format(...))
end

return InputDebug
