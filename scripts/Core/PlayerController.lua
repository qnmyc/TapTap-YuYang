-- ============================================================================
-- PlayerController：角色移动控制器（数据与表现分离）
-- 职责：持有角色位置/移动向量等运行时数据，计算八方向归一化移动，
--       统一摇杆与键盘的移动输入接口，钳制角色在场景边界内，并以角色脚底
--       碰撞盒处理场景矩形障碍。
-- 不负责：角色立绘显示（由 GameSceneView 把 position 与移动方向投射到表现层）、
--        HP/SP 数值（属于 GameSession）、碰撞/动画。
--
-- 输入约定（移动向量，屏幕方向，Y 向下为正）：
--   joystick.x/y ∈ [-1,1]：来自虚拟摇杆，包含摇杆偏移量（可控制速度）
--   keyboard.x/y ∈ {-1,0,1}：来自 WASD / 方向键
--   GetMoveVector()：摇杆有输入时优先摇杆，否则取键盘并归一化，
--                     保证对角线速度与水平/垂直一致。
-- ============================================================================

local PlayerController = {}
PlayerController.__index = PlayerController
---@class PlayerController
---@field x number 世界坐标（逻辑像素，16:9 场景内）
---@field y number
---@field speed number 移动速度（逻辑像素/秒）
---@field halfSize number 角色半边长（用于边界钳制）

---@param opts table|nil { x?, y?, speed?, halfSize?, bounds?, collisionRects?, footprint? }
---@return PlayerController
function PlayerController.New(opts)
    opts = opts or {}
    local self = setmetatable({}, PlayerController)
    self.x = opts.x or 0
    self.y = opts.y or 0
    self.speed = opts.speed or 320
    self.halfSize = opts.halfSize or 22
    ---@type { minX: number, maxX: number, minY: number, maxY: number }|nil
    self.bounds = opts.bounds or nil
    self.joystickX = 0
    self.joystickY = 0
    self.keyboardX = 0
    self.keyboardY = 0
    self.joystickDeadZone = 0.05
    ---@type table[] 场景静态碰撞矩形 { minX, minY, maxX, maxY, id? }
    self.collisionRects = opts.collisionRects or {}
    -- 角色只用脚底小矩形参与碰撞；以后替换正式人物立绘时不必让整张透明图撞墙。
    local fp = opts.footprint or {}
    self.footprint = {
        halfW = fp.halfW or math.max(8, self.halfSize * 0.55),
        halfH = fp.halfH or math.max(6, self.halfSize * 0.28),
        offsetX = fp.offsetX or 0,
        offsetY = fp.offsetY or math.max(0, self.halfSize * 0.65),
    }
    self.maxCollisionStep = opts.maxCollisionStep or 8
    return self
end

--- 替换当前场景的静态碰撞矩形。
---@param rects table[]|nil
function PlayerController:SetCollisionRects(rects)
    self.collisionRects = rects or {}
end

--- 角色脚底用于深度排序的世界 Y。
---@return number
function PlayerController:GetFootY()
    return self.y + self.footprint.offsetY + self.footprint.halfH
end

--- 指定位置的脚底碰撞盒是否与任一场景障碍相交。
---@param x number
---@param y number
---@return boolean
function PlayerController:IsBlockedAt(x, y)
    local fp = self.footprint
    local cx = x + fp.offsetX
    local cy = y + fp.offsetY
    local minX, maxX = cx - fp.halfW, cx + fp.halfW
    local minY, maxY = cy - fp.halfH, cy + fp.halfH
    for _, rect in ipairs(self.collisionRects) do
        if maxX > rect.minX and minX < rect.maxX
            and maxY > rect.minY and minY < rect.maxY then
            return true
        end
    end
    return false
end

--- 分轴移动；某一轴遇阻时仍允许另一轴移动，角色会自然沿家具边缘滑行。
---@param dx number
---@param dy number
function PlayerController:MoveWithCollisions(dx, dy)
    local distance = math.sqrt(dx * dx + dy * dy)
    local steps = math.max(1, math.ceil(distance / self.maxCollisionStep))
    local stepX, stepY = dx / steps, dy / steps
    for _ = 1, steps do
        local nextX = self.x + stepX
        if not self:IsBlockedAt(nextX, self.y) then
            self.x = nextX
        end
        self:ClampToBounds()

        local nextY = self.y + stepY
        if not self:IsBlockedAt(self.x, nextY) then
            self.y = nextY
        end
        self:ClampToBounds()
    end
end

--- 虚拟摇杆输入（屏幕方向，Y 向下为正，幅度 = 摇杆偏移比例）
---@param x number
---@param y number
function PlayerController:SetJoystickVector(x, y)
    self.joystickX = x
    self.joystickY = y
end

--- 键盘输入（屏幕方向，Y 向下为正）
---@param x number
---@param y number
function PlayerController:SetKeyboardVector(x, y)
    self.keyboardX = x
    self.keyboardY = y
end

--- 清除全部移动输入（暂停 / 覆盖层 / 切 MENU 模式时调用）
function PlayerController:ClearInput()
    self.joystickX = 0
    self.joystickY = 0
    self.keyboardX = 0
    self.keyboardY = 0
end

--- 合并后的移动向量（已保证归一化：对角线速度与水平/垂直一致）
--- 摇杆优先（含幅度可控制速度）；无摇杆输入时取键盘并归一化。
---@return number moveX, number moveY, number magnitude 0~1
function PlayerController:GetMoveVector()
    local lenJ = math.sqrt(self.joystickX * self.joystickX + self.joystickY * self.joystickY)
    if lenJ > self.joystickDeadZone then
        return self.joystickX, self.joystickY, math.min(lenJ, 1)
    end
    local kx, ky = self.keyboardX, self.keyboardY
    local lenK = math.sqrt(kx * kx + ky * ky)
    if lenK <= 0 then
        return 0, 0, 0
    end
    -- 键盘方向：始终归一化为单位向量（对角 (1,1) → (0.707, 0.707)）
    return kx / lenK, ky / lenK, 1
end

--- 每帧更新：移动 + 边界钳制
---@param dt number
function PlayerController:Update(dt)
    local moveX, moveY, _ = self:GetMoveVector()
    self:MoveWithCollisions(moveX * self.speed * dt, moveY * self.speed * dt)
end

--- 将位置钳制在场景边界内（防止角色走出测试场景）
function PlayerController:ClampToBounds()
    if not self.bounds then
        return
    end
    self.x = math.max(self.bounds.minX, math.min(self.bounds.maxX, self.x))
    self.y = math.max(self.bounds.minY, math.min(self.bounds.maxY, self.y))
end

--- 设置出生点（直接放置，不清输入）
---@param x number
---@param y number
function PlayerController:SetSpawn(x, y)
    self.x = x
    self.y = y
    self:ClampToBounds()
end

return PlayerController
