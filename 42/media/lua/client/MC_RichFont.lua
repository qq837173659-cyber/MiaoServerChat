local M = {}

local ROOT = "media/fonts/MongooseChat/"
local cache = {}
local descriptors = {}

local function sizeName(font)
    if type(UIFont) ~= "table" then return nil end
    if font == UIFont.Small then return "Small" end
    if font == UIFont.Medium then return "Medium" end
    if font == UIFont.Large then return "Large" end
    return nil
end

local function styleName(run)
    if run.bold and run.italic then return "BoldItalic" end
    if run.bold then return "Bold" end
    if run.italic then return "SemiBoldItalic" end
    return nil
end

local function load(style, size)
    local key = style .. "-" .. size
    local face = cache[key]
    if face == false then return nil end
    if type(AngelCodeFont) ~= "table" or type(AngelCodeFont.new) ~= "function" then
        cache[key] = false
        return nil
    end
    if face == nil then
        local stem = ROOT .. "NotoSans-" .. key
        local ok
        ok, face = pcall(AngelCodeFont.new, stem .. ".fnt", stem .. ".png")
        if not ok or face == nil then
            cache[key] = false
            return nil
        end
        cache[key] = face
    end
    local loadingOK, loading = pcall(face.isLoading, face)
    if not loadingOK or loading then return nil end
    cache[key] = face
    return face
end

function M.faceFor(run, normalFont)
    local style = run and styleName(run)
    local size = sizeName(normalFont)
    if not style or not size then return nil end
    local face = load(style, size)
    if not face then return nil end
    local key = style .. "-" .. size
    if not descriptors[key] then
        descriptors[key] = {_mcRichFont=true, face=face}
    end
    return descriptors[key]
end

function M.isFace(value)
    return type(value) == "table" and value._mcRichFont == true
        and value.face ~= nil
end

local function dyslexicEnabled()
    local ok, core = pcall(getCore)
    if ok and core and type(core.getOptionEnableDyslexicFont) == "function" then
        local readOK, enabled = pcall(core.getOptionEnableDyslexicFont, core)
        if readOK then return enabled == true end
    end
    return false
end

function M.useLiteralMarkers(document, normalFont)
    if dyslexicEnabled() then return true end
    for _, run in ipairs(document and document.runs or {}) do
        if (run.bold or run.italic) and M.faceFor(run, normalFont) == nil then
            return true
        end
    end
    return false
end

function M.projectionKey(normalFont)
    if dyslexicEnabled() then return "dyslexic-literal" end
    local styles = {
        {bold=true}, {italic=true}, {bold=true, italic=true},
    }
    for _, run in ipairs(styles) do
        if M.faceFor(run, normalFont) == nil then return "literal" end
    end
    return "rich"
end

function M.measure(value, text)
    local face = value and value.face
    local ok, width = pcall(face.getWidth, face, text or "")
    return ok and tonumber(width) or nil
end

function M.draw(panel, value, text, x, y, r, g, b, a)
    local face = value and value.face
    local okX, absoluteX = pcall(panel.getAbsoluteX, panel)
    local okY, absoluteY = pcall(panel.getAbsoluteY, panel)
    local okSX, scrollX = pcall(panel.getXScroll, panel)
    local okSY, scrollY = pcall(panel.getYScroll, panel)
    absoluteX = okX and tonumber(absoluteX) or nil
    absoluteY = okY and tonumber(absoluteY) or nil
    if absoluteX == nil or absoluteY == nil then return false end
    scrollX = okSX and tonumber(scrollX) or 0
    scrollY = okSY and tonumber(scrollY) or 0
    return pcall(face.drawString, face,
        absoluteX + scrollX + x,
        absoluteY + scrollY + y,
        1, text, r, g, b, a)
end

return M
