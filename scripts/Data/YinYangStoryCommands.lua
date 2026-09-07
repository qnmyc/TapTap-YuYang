-- ============================================================================
-- YinYangStoryCommands：阴阳眼剧情命令（通过 StoryRunner.RegisterCommand 接入）
-- 职责：让数据驱动的剧情系统能控制阴阳眼，但逻辑不进 StoryRunner 核心。
--   本文件在 GameApp 中于 StoryRunner.New 之前 require，
--   StoryRunner 的静态注册表（pendingCustom_）会在创建时自动合并。
--
-- 已注册命令（遵循 RegisterCommand 约定：handler(runner, cmd) → 阻塞事件|nil）：
--   set_yinyang_available { available = true/false }
--       控制当前场景是否允许玩家主动使用阴阳眼。非阻塞。
--   set_yinyang { mode = "on" / "off" }
--       剧情强制开启或关闭。强制开启仍检查 SP；失败返回明确结果，不阻塞剧情。非阻塞。
--   require_yinyang { then_goto?, else_goto? }
--       检查当前是否开启阴阳眼，供条件分支使用。非阻塞（命中则跳转）。
--
-- 供后续剧情条件直接引用：GameSession flag "yinyang_active"
--   （YinYangSystem 每次状态变化都会同步该 flag，可用标准 condition 判断）。
-- ============================================================================

local StoryRunner = require("Core/StoryRunner")

-- set_yinyang_available { available = boolean }
StoryRunner.RegisterCommand("set_yinyang_available", function(runner, cmd)
    local app = runner.app
    local yinyang = app and app:GetYinYang()
    if not yinyang then
        return nil
    end
    yinyang:SetAvailable(cmd.available ~= false, "STORY")
    return nil -- 非阻塞，继续执行
end)

-- set_yinyang { mode = "on" / "off" }
StoryRunner.RegisterCommand("set_yinyang", function(runner, cmd)
    local app = runner.app
    local yinyang = app and app:GetYinYang()
    if not yinyang then
        return nil
    end
    local mode = cmd.mode or cmd.value
    if mode == "on" or mode == true then
        local ok, failReason = yinyang:TryEnable("STORY")
        if not ok then
            -- 强制开启失败（场景不可用 / SP 不足）：记录结果，不阻塞剧情
            print("[YinYangStory] 剧情强制开启阴阳眼失败: " .. tostring(failReason))
        end
    else
        yinyang:Disable("STORY")
    end
    return nil -- 非阻塞
end)

-- require_yinyang { then_goto?, else_goto? }
StoryRunner.RegisterCommand("require_yinyang", function(runner, cmd)
    local app = runner.app
    local yinyang = app and app:GetYinYang()
    local active = yinyang ~= nil and yinyang:IsActive() or false
    local target = active and cmd.then_goto or cmd.else_goto
    if target then
        print("[YinYangStory] require_yinyang = " .. tostring(active) .. " → " .. tostring(target))
        runner:LoadNode(target, 1)
    else
        print("[YinYangStory] require_yinyang = " .. tostring(active) .. "（无跳转目标，继续）")
    end
    return nil -- 非阻塞
end)

return {}
