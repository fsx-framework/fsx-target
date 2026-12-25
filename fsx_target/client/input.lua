-- SPDX-License-Identifier: Apache-2.0
-- The keys of the eye: the one that opens it, and while it is open the
-- mouse buttons, the wheel and the number keys. The game's own use of them
-- is held off meanwhile.

TargetInput = {}

local eye = TargetEye
local yes = TargetGame.yes

-- Held off while the eye is open: attacks, aiming, the weapon wheel, and
-- what shares the usual keys for an eye (crouching, the character wheel).
local HELD = { 19, 24, 25, 36, 37, 47, 58, 140, 141, 142, 143, 257, 263, 264 }
-- With the cursor in the list also the camera, pause, Enter, the arrow and
-- weapon slot keys, chat and the phone.
local FOCUSED = {
    1, 2, 14, 15, 16, 17, 18, 81, 82, 99, 100, 157, 158, 159, 160, 161, 162, 163, 164, 165,
    172, 173, 174, 175, 176, 177, 191, 199, 200, 201, 245,
}
-- With the wheel or the arrows moving the mark: what else they do.
local DIRECT = { 14, 15, 16, 17, 81, 82, 99, 100, 172, 173, 27 }
local LEFT, RIGHT, ENTER = 24, 25, 201
local NEXT, PREVIOUS = { 14, 173 }, { 15, 172 }        -- the wheel and the arrows
local NUMBERS = { 157, 158, 160, 164, 165, 159, 161, 162, 163 } -- keys 1 to 9

local function pressed(control) return yes(IsDisabledControlJustPressed(0, control)) end

local function holdOff(controls)
    for _, control in ipairs(controls) do DisableControlAction(0, control, true) end
end

local function anyPressed(controls)
    for _, control in ipairs(controls) do
        if pressed(control) then return true end
    end
    return false
end

-- ------------------------------------------------------------ rows without a cursor

local fill -- the row being held: { row, control, ends }

local function stopFill()
    if not fill then return end
    fill = nil
    TargetPage.send('fill', { index = 0 })
end

--- Choose row `index`; one with `hold` once its key was held long enough.
local function pick(index, control)
    local row = eye.rows[index]
    if not row or row.state ~= 'ok' then return end
    local ms = row.option.hold or 0
    if ms == 0 then return eye.choose(index) end
    fill = { row = row, control = control, ends = GetGameTimer() + ms }
    TargetPage.send('fill', { index = index, ms = ms })
end

local function watchFill()
    local index = eye.find(fill.row)
    if not index or eye.rows[index].state ~= 'ok' or not yes(IsDisabledControlPressed(0, fill.control)) then return stopFill() end
    if GetGameTimer() < fill.ends then return end
    stopFill()
    eye.choose(index)
end

--- Move the mark to the next row that can be chosen.
local function move(by)
    local count = #eye.rows
    for step = 1, count do
        local i = (eye.index - 1 + by * step) % count + 1
        if eye.rows[i].state == 'ok' then
            eye.index = i
            TargetPage.send('focus', { index = i })
            return
        end
    end
end

--- The one row to choose when there is no choice, or nil.
local function onlyRow()
    if not Config.choose.single or #eye.rows ~= 1 or eye.rows[1].state ~= 'ok' then return nil end
    return 1
end

local function numbers()
    if not Config.choose.quick then return end
    for i, control in ipairs(NUMBERS) do
        if pressed(control) then return pick(i, control) end
    end
end

--- One frame without a cursor.
local function plain()
    holdOff({ ENTER })
    if fill then return watchFill() end
    if #eye.rows == 0 then return end
    local direct = Config.choose.mode == 'direct'
    local button = Config.choose.button == 'right' and RIGHT or LEFT
    if Config.choose.quick then holdOff(NUMBERS) end
    if direct then
        holdOff(DIRECT)
        if anyPressed(NEXT) then move(1) elseif anyPressed(PREVIOUS) then move(-1) end
    end
    for _, control in ipairs({ button, ENTER }) do
        if pressed(control) then
            local index = direct and eye.index or onlyRow()
            if index then return pick(index, control) end
            return eye.focus()
        end
    end
    if pressed(button == LEFT and RIGHT or LEFT) then return eye.back() end
    numbers()
end

--- Each frame while the eye is open.
function TargetInput.frames(run)
    fill = nil
    while eye.run == run do
        holdOff(HELD)
        if eye.cursor then holdOff(FOCUSED) else plain() end
        TargetMarkers.draw()
        TargetMarkers.drawHighlight()
        if TargetDebug then TargetDebug.draw() end
        Wait(0)
    end
end

-- ------------------------------------------------------------ the key

local function toggles() return Config.key.mode == 'toggle' end

-- `inMenus`: with the cursor in the list the page has the keyboard, and the
-- key must still close the eye. eye.open() checks for other pages itself.
local key = FSXKeys.add({
    name = 'eye', label = TargetPage.text('key.eye'), key = Config.key.eye, inMenus = true,
    onPress = function()
        if eye.held then
            if toggles() then eye.close() end
        else
            eye.open()
        end
    end,
    onRelease = function()
        if not toggles() then eye.close() end
    end,
})

local PAGE_NAMES = {
    ['Left Ctrl'] = 'control', LCONTROL = 'control', RCONTROL = 'control', ['Left Alt'] = 'alt', LMENU = 'alt', RMENU = 'alt',
    ['Left Shift'] = 'shift', LSHIFT = 'shift', RSHIFT = 'shift', ['Caps Lock'] = 'capslock', CAPITAL = 'capslock', Space = ' ', SPACE = ' ',
}

--- The player's key as a page calls it.
function TargetInput.keyName()
    local name = key:text()
    return PAGE_NAMES[name] or tostring(name):lower()
end
