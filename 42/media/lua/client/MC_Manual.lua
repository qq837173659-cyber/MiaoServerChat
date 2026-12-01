local MC_Data = require("MC_ManualData")
local MC_Incident = require("MC_Incident")
local MC_PageClose = require("MC_PageClose")
local MC_Theme = require("MC_Theme")
local MC_StringUtils = require("MC_StringUtils")

local MC_Manual = { instance = nil }
local Manual = ISPanel:derive("MC_Manual")

local PAD, HEADER_H, GAP, TAB_MIN, TAB_MAX = 12, 36, 8, 120, 180
local LINE_GAP, BLOCK_GAP = 3, 14

local function clamp(value, low, high)
    if value < low then return low end
    if value > high then return high end
    return value
end

local function metrics(font, text)
    local tm = getTextManager()
    return tm:MeasureStringX(font, text), tm:getFontHeight(font)
end

local function font(kind, fallback)
    return MC_Theme.font(kind, fallback)
end

function MC_Manual.layout(width, height, contentHeight, scrollY)
    local top = HEADER_H + PAD
    local bottom = PAD
    local tabsW = clamp(math.floor(width * 0.23), TAB_MIN, TAB_MAX)
    local tabs = { x=PAD, y=top, w=tabsW, h=math.max(1, height-top-bottom) }
    local contentX = tabs.x + tabs.w + GAP
    local content = {
        x=contentX, y=top, w=math.max(1, width-contentX-PAD),
        h=math.max(1, height-top-bottom),
    }
    local clip = { x=content.x, y=content.y, w=content.w, h=content.h }
    local maximum = math.max(0, (contentHeight or 0) - clip.h)
    return {
        tabs=tabs, content=content, clip=clip,
        scrollY=clamp(scrollY or 0, 0, maximum), maxScroll=maximum,
    }
end

local function wrap(text, fontValue, width)
    local lines, line = {}, ""
    for word in tostring(text):gmatch("%S+") do
        if metrics(fontValue, word) > width then
            if line ~= "" then lines[#lines + 1], line = line, "" end
            local part = ""
            for character in MC_StringUtils.utf8chars(word) do
                local nextPart = part .. character
                if part ~= "" and metrics(fontValue, nextPart) > width then
                    lines[#lines + 1] = part
                    part = character
                else
                    part = nextPart
                end
            end
            line = part
        else
            local nextLine = line == "" and word or (line .. " " .. word)
            if line ~= "" and metrics(fontValue, nextLine) > width then
                lines[#lines + 1] = line
                line = word
            else
                line = nextLine
            end
        end
    end
    if line ~= "" then lines[#lines + 1] = line end
    return lines
end

function Manual:new(x, y, width, height)
    local o = ISPanel:new(x, y, width, height)
    setmetatable(o, self)
    self.__index = self
    o.chapter = 1
    o.scrollY, o.tabScrollY = 0, 0
    o.contentHeight = 0
    o.wrapKey, o.lines = nil, {}
    o.tabKey, o.tabLines, o.tabH = nil, {}, 28
    o.dragging = nil
    o.wantMouseEvents = true
    o.backgroundColor = {r=0,g=0,b=0,a=0}
    o.borderColor = {r=0,g=0,b=0,a=0}
    return o
end

local function setRootKeyEvents(root, want)
    local ok = type(root.setWantKeyEvents) == "function"
        and pcall(root.setWantKeyEvents, root, want)
    if not ok then
        MC_Incident.report("MANUAL_WINDOW_FAILED",
            want and "operation=key-register" or "operation=key-release")
    end
    return ok
end

function Manual:initialise()
    ISPanel.initialise(self)
    return setRootKeyEvents(self, true)
end

function Manual:close()
    if not setRootKeyEvents(self, false) then return false end
    local removed = type(self.removeFromUIManager) == "function"
        and pcall(self.removeFromUIManager, self)
    if not removed then
        MC_Incident.report("MANUAL_WINDOW_FAILED", "operation=remove")
        setRootKeyEvents(self, true)
        return false
    end
    MC_PageClose.unregister(self)
    self.dragging = nil
    if self.setCapture then pcall(self.setCapture, self, false) end
    if MC_Manual.instance == self then MC_Manual.instance = nil end
    return true
end

function Manual:_prepare(layout)
    local bodyFont = font("window", UIFont.Medium)
    local headFont = font("window", UIFont.Medium)
    local bodyH = select(2, metrics(bodyFont, "Ag"))
    local headH = select(2, metrics(headFont, "Ag"))
    local textW = math.max(20, layout.clip.w - PAD * 2 - 10)
    local key = tostring(self.chapter) .. ":" .. tostring(textW) .. ":"
        .. tostring(bodyFont) .. ":" .. tostring(headFont)
    if key == self.wrapKey then return end
    self.wrapKey = key
    local out, y = {}, PAD
    local chapter = MC_Data.chapters[self.chapter]
    for _, block in ipairs(chapter and chapter.blocks or {}) do
        if block.heading then
            for _, line in ipairs(wrap(block.heading, headFont, textW)) do
                out[#out + 1] = {text=line, y=y, font=headFont, heading=true}
                y = y + headH + LINE_GAP
            end
        end
        for _, line in ipairs(wrap(block.text, bodyFont, textW)) do
            out[#out + 1] = {text=line, y=y, font=bodyFont}
            y = y + bodyH + LINE_GAP
        end
        y = y + BLOCK_GAP
    end
    self.lines = out
    self.contentHeight = y + PAD
    local final = MC_Manual.layout(self.width, self.height, self.contentHeight, self.scrollY)
    self.scrollY = final.scrollY
end

function Manual:_prepareTabs(layout)
    local tabFont = font("window", UIFont.Small)
    local tabFontH = select(2, metrics(tabFont, "Ag"))
    local key = tostring(layout.tabs.w) .. ":" .. tostring(tabFont)
    if key == self.tabKey then return end
    self.tabKey = key
    local maximumLines = 1
    for index, chapter in ipairs(MC_Data.chapters) do
        self.tabLines[index] = wrap(chapter.title, tabFont, layout.tabs.w-16)
        maximumLines = math.max(maximumLines, #self.tabLines[index])
    end
    self.tabFont = tabFont
    self.tabH = math.max(28, maximumLines * (tabFontH+LINE_GAP) + 6)
end

function Manual:_layout()
    local layout = MC_Manual.layout(self.width, self.height, self.contentHeight, self.scrollY)
    self:_prepare(layout)
    layout = MC_Manual.layout(self.width, self.height, self.contentHeight, self.scrollY)
    self:_prepareTabs(layout)
    return layout
end

function Manual:_select(index)
    index = clamp(index, 1, #MC_Data.chapters)
    if index == self.chapter then return false end
    self.chapter, self.scrollY, self.wrapKey = index, 0, nil
    local tabs = MC_Manual.layout(self.width, self.height, 0, 0).tabs
    local top, bottom = (index-1)*self.tabH, index*self.tabH
    if top < self.tabScrollY then self.tabScrollY = top end
    if bottom > self.tabScrollY + tabs.h then self.tabScrollY = bottom-tabs.h end
    return true
end

function Manual:_tabAt(x, y, layout)
    local box = layout.tabs
    if x < box.x or x > box.x + box.w or y < box.y or y > box.y + box.h then return nil end
    local index = math.floor((y - box.y + self.tabScrollY) / self.tabH) + 1
    if MC_Data.chapters[index] then return index end
    return nil
end

local function colors()
    local surface = MC_Theme.windowSurfaceRGB("slate")
    local ink = MC_Theme.readableColor(MC_Theme.windowControlColor())
    local heading = MC_Theme.readableColor(MC_Theme.Brand.mongoose)
    return surface[1]/255, surface[2]/255, surface[3]/255,
        ink[1]/255, ink[2]/255, ink[3]/255,
        ink[1]/255, ink[2]/255, ink[3]/255,
        heading[1]/255, heading[2]/255, heading[3]/255
end

function Manual:prerender()
    if ISPanel.prerender then ISPanel.prerender(self) end
    local layout = self:_layout()
    local sr,sg,sb, ir,ig,ib, ar,ag,ab, hr,hg,hb = colors()
    local alpha = MC_Theme.backgroundAlpha(MC_Theme.access().opacity)
    local textures = MC_Theme.textures("window", "frame")
    local curved = not MC_Theme.isSquareSkin(true)
    local framed = textures and textures.center
    if curved and framed then
        MC_Theme.slice(self, textures, 0, 0, self.width, self.height, alpha, true)
    else
        self:drawRect(0, 0, self.width, self.height, alpha, sr,sg,sb)
        if framed then
            MC_Theme.slice(self, textures, 0, 0, self.width, self.height, alpha, true)
        end
    end
    if framed then
        MC_Theme.drawSliceEdge(self, "window", "frame", 0, 0,
            self.width, self.height, alpha, nil, "content", nil, nil, nil, true)
    else
        self:drawRectBorder(0, 0, self.width, self.height, 1, ar,ag,ab)
    end
    local titleFont = font("window", UIFont.Medium)
    local closeW = metrics(titleFont, "X")
    self:drawText("MongooseChat manual", PAD, 9, ir,ig,ib, 1, titleFont)
    self:drawText("X", self.width-PAD-closeW, 9, ir,ig,ib, 1, titleFont)

    local tabMax = math.max(0, #MC_Data.chapters * self.tabH - layout.tabs.h)
    self.tabScrollY = clamp(self.tabScrollY, 0, tabMax)
    self:setStencilRect(layout.tabs.x, layout.tabs.y, layout.tabs.w, layout.tabs.h)
    for index, chapter in ipairs(MC_Data.chapters) do
        local y = layout.tabs.y + (index-1)*self.tabH - self.tabScrollY
        if y + self.tabH > layout.tabs.y and y < layout.tabs.y + layout.tabs.h then
            if index == self.chapter then
                self:drawRect(layout.tabs.x, y, layout.tabs.w, self.tabH, 0.35, ar,ag,ab)
                self:drawRect(layout.tabs.x, y, 3, self.tabH, 1, ar,ag,ab)
            end
            local lineY = y + 3
            local lineH = select(2, metrics(self.tabFont, "Ag")) + LINE_GAP
            for _, line in ipairs(self.tabLines[index]) do
                self:drawText(line, layout.tabs.x+8, lineY, ir,ig,ib, 1, self.tabFont)
                lineY = lineY + lineH
            end
        end
    end
    self:clearStencilRect()
    self:drawRectBorder(layout.content.x, layout.content.y,
        layout.content.w, layout.content.h, 0.75, ar,ag,ab)

    self:setStencilRect(layout.clip.x, layout.clip.y, layout.clip.w, layout.clip.h)
    for _, line in ipairs(self.lines) do
        local y = layout.content.y + line.y - layout.scrollY
        if y > layout.clip.y - 24 and y < layout.clip.y + layout.clip.h then
            self:drawText(line.text, layout.content.x+PAD, y,
                line.heading and hr or ir, line.heading and hg or ig,
                line.heading and hb or ib, 1, line.font)
        end
    end
    if layout.maxScroll > 0 then
        local trackX, trackH = layout.content.x + layout.content.w - 7, layout.content.h
        local thumbH = math.max(24, math.floor(trackH * layout.clip.h / self.contentHeight))
        local thumbY = layout.content.y + math.floor((trackH-thumbH) * layout.scrollY / layout.maxScroll)
        self:drawRect(trackX, layout.content.y, 5, trackH, 0.22, ir,ig,ib)
        self:drawRect(trackX, thumbY, 5, thumbH, 0.9, ar,ag,ab)
        self.scrollThumb = {x=trackX,y=thumbY,w=5,h=thumbH,trackY=layout.content.y,trackH=trackH}
    else
        self.scrollThumb = nil
    end
    self:clearStencilRect()
end

function Manual:render() end

function Manual:onMouseWheel(delta)
    local layout = self:_layout()
    local x, y = self:getMouseX(), self:getMouseY()
    if x >= layout.tabs.x and x <= layout.tabs.x + layout.tabs.w
        and y >= layout.tabs.y and y <= layout.tabs.y + layout.tabs.h then
        local maximum = math.max(0, #MC_Data.chapters * self.tabH - layout.tabs.h)
        self.tabScrollY = clamp(self.tabScrollY + (delta > 0 and self.tabH or -self.tabH), 0, maximum)
        return true
    end
    if x >= layout.content.x and x <= layout.content.x + layout.content.w
        and y >= layout.content.y and y <= layout.content.y + layout.content.h then
        self.scrollY = clamp(self.scrollY + (delta > 0 and 60 or -60), 0, layout.maxScroll)
        return true
    end
    return true
end

function Manual:onMouseDown(x, y)
    local closeW = metrics(font("window", UIFont.Medium), "X")
    if y >= 0 and y <= HEADER_H
        and x >= self.width-PAD-math.max(24, closeW+12) then
        self:close()
        return true
    end
    local layout = self:_layout()
    local tab = self:_tabAt(x, y, layout)
    if tab then self:_select(tab); return true end
    local thumb = self.scrollThumb
    if thumb and x >= thumb.x-4 and x <= thumb.x+thumb.w+4
        and y >= thumb.trackY and y <= thumb.trackY+thumb.trackH then
        if y >= thumb.y and y <= thumb.y+thumb.h then
            self.dragging = {startY=y, startScroll=self.scrollY}
            if self.setCapture then pcall(self.setCapture, self, true) end
        else
            self.scrollY = clamp(self.scrollY + (y < thumb.y and -layout.clip.h or layout.clip.h),
                0, layout.maxScroll)
        end
        return true
    end
    return true
end

function Manual:onMouseMoveOutside(dx, dy)
    return self:onMouseMove(dx, dy)
end

function Manual:onMouseMove(dx, dy)
    if not self.dragging or not self.scrollThumb then return false end
    local travel = self.scrollThumb.trackH - self.scrollThumb.h
    if travel > 0 then
        self.scrollY = clamp(self.dragging.startScroll
            + (self:getMouseY()-self.dragging.startY) * self:_layout().maxScroll / travel,
            0, self:_layout().maxScroll)
    end
    return true
end

function Manual:onMouseUp(x, y)
    self.dragging = nil
    if self.setCapture then pcall(self.setCapture, self, false) end
    return true
end

function Manual:onMouseUpOutside(x, y)
    return self:onMouseUp(x, y)
end

local function keyIs(key, name)
    return Keyboard and key == Keyboard[name]
end

local function recognizedKey(key)
    return keyIs(key, "KEY_ESCAPE") or keyIs(key, "KEY_LEFT")
        or keyIs(key, "KEY_RIGHT") or keyIs(key, "KEY_PRIOR")
        or keyIs(key, "KEY_NEXT") or keyIs(key, "KEY_HOME")
        or keyIs(key, "KEY_END")
end

local function nativeRootIsLive(root)
    if not root or MC_Manual.instance ~= root then return false end
    if type(root.isVisible) == "function" then
        local ok, visible = pcall(root.isVisible, root)
        if not ok or visible ~= true then return false end
    end
    return true
end

function Manual:isKeyConsumed(key)
    return nativeRootIsLive(self) and recognizedKey(key)
end

function Manual:onKeyRelease(key)
    if not nativeRootIsLive(self) or not recognizedKey(key) then return false end
    local layout = self:_layout()
    if keyIs(key, "KEY_ESCAPE") then self:close(); return true end
    if keyIs(key, "KEY_LEFT") then self:_select(self.chapter-1); return true end
    if keyIs(key, "KEY_RIGHT") then self:_select(self.chapter+1); return true end
    if keyIs(key, "KEY_PRIOR") then
        self.scrollY = clamp(self.scrollY-layout.clip.h, 0, layout.maxScroll); return true
    end
    if keyIs(key, "KEY_NEXT") then
        self.scrollY = clamp(self.scrollY+layout.clip.h, 0, layout.maxScroll); return true
    end
    if keyIs(key, "KEY_HOME") then self.scrollY = 0; return true end
    if keyIs(key, "KEY_END") then self.scrollY = layout.maxScroll; return true end
    return false
end

function MC_Manual.open()
    if MC_Manual.instance then
        MC_Manual.instance:bringToTop()
        return MC_Manual.instance
    end
    local core = getCore()
    local sw, sh = core:getScreenWidth(), core:getScreenHeight()
    local width = math.min(820, math.max(360, sw-40))
    local height = math.min(660, math.max(300, sh-40))
    width, height = math.min(width, sw), math.min(height, sh)
    local win = Manual:new(math.floor((sw-width)/2), math.floor((sh-height)/2), width, height)
    if win:initialise() ~= true then return nil end
    win:addToUIManager()
    win:bringToTop()
    MC_Manual.instance = win
    MC_PageClose.register(win, {
        live=function(root) return MC_Manual.instance == root end,
        close=function(root) return root:close() end,
    })
    return win
end

return MC_Manual
