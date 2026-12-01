local MC_StringUtils = require("MC_StringUtils")

local M = {}

local function finiteNumber(value, minimum, maximum)
    return type(value) == "number" and value == value
        and value ~= math.huge and value ~= -math.huge
        and value >= minimum and value <= maximum
end

local function copyColor(value)
    if type(value) ~= "table"
        or not finiteNumber(value[1], 0, 255)
        or not finiteNumber(value[2], 0, 255)
        or not finiteNumber(value[3], 0, 255)
    then return nil end
    return { value[1], value[2], value[3] }
end

local function copyAlpha(value)
    if value == nil then return nil end
    if not finiteNumber(value, 0, 1) then return nil end
    return value
end

local function isSpace(ch)
    return ch ~= nil and ch:match("%s") ~= nil
end

local function opensAt(chars, index, marker)
    local before = chars[index - 1] and chars[index - 1].text
    local after = chars[index + 1] and chars[index + 1].text
    if after == nil or isSpace(after) or after == marker then return false end
    if before == nil or isSpace(before) then return true end
    return before:match("[%(%[%{%\"'%.,!%?;]") ~= nil
end

local function closesAt(chars, index, marker)
    local before = chars[index - 1] and chars[index - 1].text
    local after = chars[index + 1] and chars[index + 1].text
    if before == nil or isSpace(before) or before == marker then return false end
    if after == nil or isSpace(after) then return true end
    return after:match("[%)%]%}%.,!%?;:%*/%\"']") ~= nil
end

local function findClose(chars, first, last, marker)
    for index = first + 1, last do
        if not chars[index].literal and not chars[index].emoteMarker
            and chars[index].text == marker
            and closesAt(chars, index, marker) then
            if marker ~= "/" then return index end
            local clean = true
            for inner = first + 1, index - 1 do
                if chars[inner].text == "/" or chars[inner].text == "\\" then
                    clean = false
                    break
                end
            end
            if clean then return index end
        end
    end
    return nil
end

local function markerCluster(chars, first, last)
    local index = first
    local bold, italic = false, false
    while index <= last and not chars[index].literal and not chars[index].emoteMarker do
        local marker = chars[index].text
        if marker == "*" then bold = true
        elseif marker == "/" then italic = true
        else break end
        index = index + 1
    end
    return index - 1, bold, italic
end

local function isNumericOperatorContext(chars, first, contentFirst, contentLast, closeLast)
    local left = first - 1
    while left >= 1 and isSpace(chars[left].text) and chars[left].text ~= "\n" do
        left = left - 1
    end
    local right = closeLast + 1
    while right <= #chars and isSpace(chars[right].text) and chars[right].text ~= "\n" do
        right = right + 1
    end
    if not chars[left] or not chars[right]
        or not chars[left].text:match("%d") or not chars[right].text:match("%d") then
        return false
    end
    for index = contentFirst, contentLast do
        if not chars[index].text:match("[%d%.,%s]") then return false end
    end
    return true
end

local function tolerantSpan(chars, first, last)
    local openLast, openBold, openItalic = markerCluster(chars, first, last)

    local before = chars[first - 1] and chars[first - 1].text
    if before ~= nil and not isSpace(before)
        and before:match("[%(%[%{%\"'%.,!%?;]") == nil then return nil end

    local contentFirst = openLast + 1
    while contentFirst <= last and isSpace(chars[contentFirst].text)
        and chars[contentFirst].text ~= "\n" do contentFirst = contentFirst + 1 end
    local hasOpenPadding = contentFirst > openLast + 1

    local index = contentFirst
    local partial
    local seenBold, seenItalic = false, false
    while index <= last do
        local marker = chars[index].text
        if not chars[index].literal and not chars[index].emoteMarker
            and (marker == "*" or marker == "/") then
            local closeLast, runBold, runItalic = markerCluster(chars, index, last)
            local after = chars[closeLast + 1] and chars[closeLast + 1].text
            local closes = after == nil or isSpace(after)
                or after:match("[%)%]%}%.,!%?;:%\"']") ~= nil
            if closes then
                local contentEdge = index - 1
                while contentEdge >= contentFirst and isSpace(chars[contentEdge].text)
                    and chars[contentEdge].text ~= "\n" do contentEdge = contentEdge - 1 end
                local hasClosePadding = contentEdge < index - 1
                -- Leave ordinary single-marker pairs to the strict parser.  If
                -- tolerant parsing keeps scanning here, later independent
                -- emphasis spans can be swallowed into one long run.
                if openLast == first and closeLast == index
                    and chars[index].text == chars[first].text
                    and not hasOpenPadding and not hasClosePadding then
                    return nil
                end
                local closeBold, closeItalic = false, false
                local exact
                for closeFirst = closeLast, index, -1 do
                    if chars[closeFirst].text == "*" then closeBold = true
                    else closeItalic = true end
                    local shares = openBold and closeBold or openItalic and closeItalic
                    local hasExtraMark = openLast > first or closeLast > closeFirst
                    local closesNested = closeFirst > index
                        and (chars[index].text == "*" and seenBold
                            or chars[index].text == "/" and seenItalic)
                    local contentLast = closeFirst == index and contentEdge or closeFirst - 1
                    if contentLast >= contentFirst and shares
                        and (hasExtraMark or closesNested
                            or hasOpenPadding or hasClosePadding)
                        and not isNumericOperatorContext(chars, first,
                            contentFirst, contentLast, closeLast) then
                        local candidate = { contentFirst, contentLast, closeLast,
                            openBold or closeBold, openItalic or closeItalic }
                        if openBold == closeBold and openItalic == closeItalic then
                            exact = candidate
                        end
                        if closeFirst == index then partial = partial or candidate end
                    end
                end
                if exact then
                    return exact[1], exact[2], exact[3], exact[4], exact[5]
                end
                local mayCloseInner = runBold and seenBold or runItalic and seenItalic
                if partial and not mayCloseInner then
                    return partial[1], partial[2], partial[3], partial[4], partial[5]
                end
            end
            seenBold = seenBold or runBold
            seenItalic = seenItalic or runItalic
            index = closeLast + 1
        else
            if chars[index].text == "\n" or chars[index].text == "\\" then
                if partial then
                    return partial[1], partial[2], partial[3], partial[4], partial[5]
                end
                return nil
            end
            index = index + 1
        end
    end
    if partial then
        return partial[1], partial[2], partial[3], partial[4], partial[5]
    end
    return nil
end

local function sameRun(a, atom, bold, italic)
    local color = atom.color
    local old = a.color
    local sameColor = color == nil and old == nil
        or color ~= nil and old ~= nil
        and color[1] == old[1] and color[2] == old[2] and color[3] == old[3]
    return sameColor and a.alpha == atom.alpha
        and (a.literal == true) == (atom.literal == true)
        and a.bold == bold and a.italic == italic
end

local function append(out, atom, bold, italic, accepted)
    if accepted then accepted[atom.sourceIndex] = atom.text end
    local last = out[#out]
    if last and sameRun(last, atom, bold, italic) then
        last.text = last.text .. atom.text
        return
    end
    out[#out + 1] = {
        text = atom.text,
        color = copyColor(atom.color),
        alpha = copyAlpha(atom.alpha),
        literal = atom.literal == true,
        bold = bold == true,
        italic = italic == true,
    }
end

local function parseRange(chars, out, accepted, first, last, bold, italic)
    local index = first
    while index <= last do
        local marker = chars[index].text
        local contentFirst, contentLast, spanLast, spanBold, spanItalic
        if not chars[index].literal and not chars[index].emoteMarker
            and (marker == "*" or marker == "/") then
            contentFirst, contentLast, spanLast, spanBold, spanItalic =
                tolerantSpan(chars, index, last)
        end
        if spanLast then
            parseRange(chars, out, accepted, contentFirst, contentLast,
                bold or spanBold, italic or spanItalic)
            index = spanLast + 1
        elseif not chars[index].literal and not chars[index].emoteMarker
            and (marker == "*" or marker == "/")
            and opensAt(chars, index, marker)
        then
            local close = findClose(chars, index, last, marker)
            if close then
                parseRange(chars, out, accepted, index + 1, close - 1,
                    marker == "*" and not bold or bold,
                    marker == "/" and not italic or italic)
                index = close + 1
            else
                append(out, chars[index], bold, italic, accepted)
                index = index + 1
            end
        else
            append(out, chars[index], bold, italic, accepted)
            index = index + 1
        end
    end
end

function M.parse(text, sourceRuns)
    if type(text) ~= "string" then return nil, "message field unavailable" end

    local chars = {}
    if sourceRuns then
        for _, run in ipairs(sourceRuns) do
            for ch in MC_StringUtils.utf8chars(run.text) do
                chars[#chars + 1] = {
                    text = ch,
                    sourceIndex = #chars + 1,
                    color = run.color,
                    alpha = run.alpha,
                    literal = run.literal,
                }
            end
        end
    else
        for ch in MC_StringUtils.utf8chars(text) do
            chars[#chars + 1] = { text = ch, sourceIndex = #chars + 1 }
        end
    end

    -- A lone star belongs to the long-standing emote-colour syntax.  Rich
    -- bold owns paired stars only; keeping lone stars literal here also makes
    -- receiver-side parsing unable to steal the emote marker back.
    for index, atom in ipairs(chars) do
        if atom.text == "*" and not atom.literal then
            local before = chars[index - 1]
            local after = chars[index + 1]
            if (not before or before.text ~= "*")
                and (not after or after.text ~= "*") then
                atom.emoteMarker = true
            end
        end
    end

    local literalRuns = {}
    for _, atom in ipairs(chars) do append(literalRuns, atom, false, false) end
    local runs = {}
    local acceptedByLiteralChar = {}
    for index = 1, #chars do acceptedByLiteralChar[index] = "" end
    parseRange(chars, runs, acceptedByLiteralChar, 1, #chars, false, false)
    local parts = {}
    for index, run in ipairs(runs) do parts[index] = run.text end
    local literalParts = {}
    for index, run in ipairs(literalRuns) do literalParts[index] = run.text end
    return { text = table.concat(parts), runs = runs,
        literalText = table.concat(literalParts), literalRuns = literalRuns,
        acceptedByLiteralChar = acceptedByLiteralChar }
end

function M.accept(message, chunks)
    if type(message) ~= "string" then return nil, "message field unavailable" end

    if type(chunks) == "table" then
        local sourceRuns = {}
        local parts = {}
        for index, chunk in ipairs(chunks) do
            if type(chunk) ~= "table" or type(chunk.text) ~= "string" then
                return nil, "receiver chunks unavailable"
            end
            parts[index] = chunk.text
            sourceRuns[index] = {
                text = chunk.text,
                color = copyColor(chunk.color),
                alpha = copyAlpha(chunk.alpha),
                literal = chunk.isGeneratedStatic == true,
            }
        end
        return M.parse(table.concat(parts), sourceRuns)
    elseif chunks ~= nil then
        return nil, "receiver chunks unavailable"
    end

    return M.parse(message)
end

return M
