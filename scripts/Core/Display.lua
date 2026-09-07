-- ============================================================================
-- Display：16:9 安全画面与触摸坐标映射
-- 坐标系：UI 基准像素（base pixel = 物理像素 / UI scale）
-- 安全画面 = 在当前屏幕内以 contain 方式适配 16:9 的居中矩形，
--           剩余区域由 UIController 填充纯黑色（禁止拉伸 / 禁止裁切）。
-- ============================================================================

local UI = require("urhox-libs/UI")

local Display = {}

--- 获取 16:9 安全画面矩形（基准像素坐标）
---@return { x: number, y: number, w: number, h: number }
function Display.GetSafeRect()
    local baseW, baseH = UI.GetViewportSize()
    local targetRatio = 16 / 9
    local safeW, safeH
    if baseW / baseH > targetRatio then
        -- 屏幕比 16:9 更宽：左右留黑边
        safeH = baseH
        safeW = baseH * targetRatio
    else
        -- 屏幕比 16:9 更窄/更高：上下留黑边
        safeW = baseW
        safeH = baseW / targetRatio
    end
    return {
        x = (baseW - safeW) * 0.5,
        y = (baseH - safeH) * 0.5,
        w = safeW,
        h = safeH,
    }
end

--- 判断基准像素坐标点是否在 16:9 安全画面内
---@param x number
---@param y number
---@return boolean
function Display.IsPointInSafeArea(x, y)
    local r = Display.GetSafeRect()
    return x >= r.x and y >= r.y and x <= r.x + r.w and y <= r.y + r.h
end

--- 将屏幕基准像素坐标映射到 16:9 安全画面的逻辑坐标
---@param x number
---@param y number
---@return number safeX, number safeY
function Display.ToSafeLocal(x, y)
    local r = Display.GetSafeRect()
    return x - r.x, y - r.y
end

return Display
