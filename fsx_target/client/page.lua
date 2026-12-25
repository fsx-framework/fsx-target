-- SPDX-License-Identifier: Apache-2.0
-- The page of this package: its texts, its settings, and what it shows.

TargetPage = { drawer = false }

local RES = GetCurrentResourceName()
local ready = false
local texts = {}

function TargetPage.send(kind, data)
    local message = { fsx = 1, type = kind }
    for k, v in pairs(data or {}) do message[k] = v end
    SendNUIMessage(message)
end

local function readTexts(lang, into)
    local ok, all = pcall(json.decode, LoadResourceFile(RES, ('locales/%s.json'):format(lang)) or 'null')
    for key, text in pairs(ok and type(all) == 'table' and all or {}) do
        if type(text) == 'string' then into[key] = text end
    end
end

local lang = GetConvar('fsx_locale', 'en')
readTexts('en', texts)
if lang ~= 'en' and lang:match('^[%a_-]+$') then readTexts(lang, texts) end

--- A text in the server's language, otherwise in English.
function TargetPage.text(key)
    return texts[key] or key
end

local SECTIONS = { 'eye', 'list', 'choose', 'sound', 'screen' }

local function settings()
    local out = {}
    for _, name in ipairs(SECTIONS) do out[name] = Config[name] end
    TargetPage.send('settings', out)
end

RegisterNUICallback('ready', function(_, cb)
    ready = true
    TargetPage.send('texts', { texts = texts, language = lang })
    settings()
    cb({ ok = true })
end)

-- ------------------------------------------------------------ the player's settings

--- Whether the server leaves the player anything to set.
local function hasOwn() return #FSXOptions.view().groups > 0 end

local function sayLocked()
    exports.fsx_lib:toast({ title = TargetPage.text('drawer.title'), text = TargetPage.text('drawer.locked') })
end

-- { key, value } changes one, { key } goes back to the server's value,
-- { all = true } does that for all. Nothing only reads.
RegisterNUICallback('setting', function(data, cb)
    if type(data) ~= 'table' then return cb({ ok = false }) end
    local ok = true
    if data.all == true or type(data.key) == 'string' then
        local key = data.all ~= true and data.key or nil
        ok = FSXOptions.choose(key, key and data.value) == true
    end
    cb({ ok = ok, view = FSXOptions.view() })
end)

function TargetPage.closeDrawer()
    if not TargetPage.drawer then return end
    TargetPage.drawer = false
    SetNuiFocus(false, false)
    TargetPage.send('drawer', { on = false })
end

--- Open the player's own settings of the eye. Returns whether they opened.
function TargetPage.openDrawer()
    if TargetPage.drawer or (TargetGame.yes(IsNuiFocused()) and not TargetEye.cursor) then return false end
    if not hasOwn() then
        sayLocked()
        return false
    end
    TargetEye.close()
    TargetPage.drawer = true
    SetNuiFocus(true, true)
    TargetPage.send('drawer', { on = true })
    return true
end

RegisterNUICallback('drawerClose', function(_, cb)
    TargetPage.closeDrawer()
    cb({ ok = true })
end)

FSXOptions.onChange(function()
    if ready then settings() end
    if TargetPage.drawer and not hasOwn() then
        TargetPage.closeDrawer()
        sayLocked()
    end
end)

if Config.settings.command:match('^[%w_%-]+$') then
    RegisterCommand(Config.settings.command, function() TargetPage.openDrawer() end, false)
    TriggerEvent('chat:addSuggestion', '/' .. Config.settings.command, TargetPage.text('drawer.help'))
end
