-- SPDX-License-Identifier: Apache-2.0
-- Targets of your own, without a script. Everything else is a setting: see
-- settings.example.cfg and docs/configuration.md.
Config = {
    targets = {
        -- Each names what it is for, and its options. An option does one
        -- thing: event, serverEvent, command or export. Every field is in
        -- docs/scripting.md.
        --
        -- {
        --     models = { 'prop_atm_01', 'prop_atm_02' },
        --     options = { { label = 'Use the ATM', icon = 'card', command = 'atm' } },
        -- },
        -- {
        --     box = { name = 'desk', coords = vector3(441.1, -981.9, 30.7), size = vector3(1.0, 2.0, 1.0), rotation = 0 },
        --     options = { { label = 'Ask for help', icon = 'bell', serverEvent = 'police:help', cooldown = 60000 } },
        -- },
        -- {
        --     global = 'peds', -- or players, vehicles, objects, everywhere
        --     options = { { label = 'Say hello', icon = 'chat', event = 'talk:hello' } },
        -- },
    },
}
