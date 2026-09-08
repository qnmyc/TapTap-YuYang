-- ============================================================================
-- HudLayout：HUD 美术稿坐标的唯一换算入口
-- 设计稿为 3840x2160；运行时所有位置使用百分比，适配任意 16:9 安全画面。
-- 探索场景统一压入右上游戏框；室内正式分层场景使用该框的完整可视尺寸。
-- ============================================================================

local HudLayout = {}

HudLayout.DESIGN_W = 3840
HudLayout.DESIGN_H = 2160

-- 右页黑色游戏框与内部可视区域（依据用户提供的合成效果图）。
HudLayout.SCENE_FRAME = { x = 1086, y = 94, w = 2644, h = 1877 }
HudLayout.SCENE_VIEW = { x = 1140, y = 310, w = 2580, h = 1580 }

-- 对话框：赵叶的头像1框在画面上方；其他角色与旁白位于下方。
HudLayout.DIALOGUE = { x = 923, y = 1800, w = 2846, h = 321 }
HudLayout.DIALOGUE_ZHAO = { x = 1086, y = 39, w = 2683, h = 321 }

-- 右侧菜单的双击呼出热区。只保留菜单四个按钮将要滑入的附近区域，
-- 避免在场景其余位置双击时误开菜单。
HudLayout.PAUSE_MENU_TRIGGER = { x = 3100, y = 350, w = 740, h = 1040 }

-- 左侧常驻 HUD。坐标来自 3840x2160 分层稿中各图层的不透明包围框。
HudLayout.LEFT_FRAME = { x = 28, y = 47, w = 947, h = 2077 }
HudLayout.PLAYER_PORTRAIT = { x = 49, y = 62, w = 910, h = 911 }
HudLayout.HS_FILL = { x = 66, y = 967, w = 851, h = 141 }
HudLayout.HS_FRAME = { x = 66, y = 974, w = 875, h = 134 }
HudLayout.HS_LABELS = { x = 85, y = 974, w = 144, h = 131 }

-- 阴阳眼按钮：源图透明画布中的 alpha 包围框。运行时使用裁切资源，
-- 但仍按这里的原始 3840x2160 坐标放置，保证裁切前后位置完全一致。
HudLayout.YINYANG_BUTTON = { x = 912, y = 138, w = 233, h = 601 }

-- 中轴滚轮的中心选中项。素材「对话.png」给出的就是该项吸附后的最终位置。
HudLayout.CHOICE_SELECTED = { x = 947, y = 553, w = 1312, h = 782 }

HudLayout.BOTTOM_ITEM_FRAME = { x = 68, y = 1147, w = 872, h = 940 }
HudLayout.BOTTOM_MOVE_FRAME = { x = 68, y = 1151, w = 872, h = 936 }
HudLayout.INVENTORY_ENTRY = { x = 81, y = 1258, w = 477, h = 791 }
HudLayout.REASONING_ENTRY = { x = 540, y = 1317, w = 179, h = 734 }
HudLayout.LORE_ENTRY = { x = 744, y = 1308, w = 171, h = 750 }

-- 摇杆两张图层只有裁切稿，居中放入移动态边框。
HudLayout.JOYSTICK_FRAME = { x = 90, y = 1270, w = 828, h = 735 }
HudLayout.JOYSTICK_KNOB = { x = 320, y = 1468, w = 367, h = 340 }

local function Pct(value, total)
    return string.format("%.4f%%", value / total * 100)
end

---@param rect table {x,y,w,h}（3840x2160 设计坐标）
---@return table Yoga 百分比样式
function HudLayout.RectStyle(rect)
    return {
        left = Pct(rect.x, HudLayout.DESIGN_W),
        top = Pct(rect.y, HudLayout.DESIGN_H),
        width = Pct(rect.w, HudLayout.DESIGN_W),
        height = Pct(rect.h, HudLayout.DESIGN_H),
    }
end

---@param safeRect table|nil {w,h}
---@param rect table
---@return table {x,y,w,h}
function HudLayout.ResolveRect(safeRect, rect)
    local sw = safeRect and safeRect.w or HudLayout.DESIGN_W * 0.5
    local sh = safeRect and safeRect.h or HudLayout.DESIGN_H * 0.5
    return {
        x = sw * rect.x / HudLayout.DESIGN_W,
        y = sh * rect.y / HudLayout.DESIGN_H,
        w = sw * rect.w / HudLayout.DESIGN_W,
        h = sh * rect.h / HudLayout.DESIGN_H,
    }
end

return HudLayout
