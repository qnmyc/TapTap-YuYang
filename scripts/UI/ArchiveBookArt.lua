local UI = require("urhox-libs/UI")
local Layout = require("UI/HudLayout")
local M = {}
M.INK = { 88, 54, 40, 255 }
M.DIR = "image/Assets/Knowledge/"
function M.Place(widget, x, y, w, h)
    local style = Layout.RectStyle({x=x,y=y,w=w,h=h})
    style.position = "absolute"
    widget:SetStyle(style)
    return widget
end
function M.Art(id, path, x, y, w, h)
    return M.Place(UI.Panel { id=id, backgroundImage=path, backgroundFit="fill",
        pointerEvents="none" }, x,y,w,h)
end
-- Every call creates a fresh widget tree; only immutable texture paths are shared with HUD.
function M.Build(id, page)
    local root = UI.Panel { id=id, position="absolute", left=0,top=0,right=0,bottom=0,
        backgroundColor={8,9,12,255}, pointerEvents="auto", overflow="hidden" }
    local bookId = id=="loreRoot" and "loreBook" or (id=="reasoningRoot" and "reasoningBook" or id.."Cover")
    root:AddChild(M.Art(bookId, "image/Assets/HUD/HUD_0029_笔记本背景.png",991,33,2821,2104))
    root:AddChild(M.Art(id.."Paper", "image/Assets/HUD/HUD_0028_页面.png",1078,86,2661,1911))
    root:AddChild(M.Art(id.."PageArt", M.DIR..page,0,0,3840,2160))
    root:AddChild(M.Art(id.."Spine", "image/Assets/HUD/HUD_0027_笔记本缝.png",2404,84,66,2020))
    return root
end
function M.Label(text, size)
    return UI.Label {text=text,fontFamily="sans",fontSize=size or 18,fontColor=M.INK,
        whiteSpace="normal",wordBreak="break-word",pointerEvents="none"}
end
function M.Button(id,text,fn)
    return UI.Button {id=id,text=text,fontFamily="sans",fontSize=16,height=38,
        minWidth=0,paddingHorizontal=6,backgroundColor={110,67,51,255},
        hoverBackgroundColor={145,88,66,255},pressedBackgroundColor={80,47,38,255},
        textColor={255,245,211,255},borderRadius=3,borderWidth=0,onClick=fn}
end
return M
