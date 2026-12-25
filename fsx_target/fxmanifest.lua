-- SPDX-License-Identifier: Apache-2.0
-- fsx_target: the third eye. Look at a person, a vehicle, an object or a
-- place and choose what to do there.
fx_version 'cerulean'
game 'gta5'

version '0.1.0'
fsx_sdk '>=1.0.0 <2.0.0'
description 'FSX third eye: options on people, vehicles, objects and places'

-- Core access: none. The client SDK reads the player's own `groups`, `job`
-- and `inventory` fields, as `[adapter] client_fields` lists them.
--
-- fsx_core cannot be a `dependency` here: it is server only, and this
-- package has client scripts. Ensure it before this one in server.cfg.
dependency 'fsx_lib'
nui_callback_strict_mode 'true'

fsx_settings 'settings.json'
shared_script 'config.lua'
shared_script '@fsx_lib/modules/options/shared.lua'

server_script 'server/check.lua'
server_script 'server/doors.lua'
server_script 'server/watch.lua'

client_script '@fsx_core/client/sdk.lua'
client_script '@fsx_lib/modules/base/shared.lua'
client_script '@fsx_lib/modules/keys/client.lua'
client_script '@fsx_lib/modules/style/theme.lua'
client_script 'client/shapes.lua'
client_script 'client/options.lua'
client_script 'client/registry.lua'
client_script 'client/filter.lua'
client_script 'client/actions.lua'
client_script 'client/game.lua'
client_script 'client/page.lua'
client_script 'client/markers.lua'
client_script 'client/eye.lua'
client_script 'client/debug.lua'
client_script 'client/input.lua'
client_script 'client/doors.lua'
client_script 'client/watch.lua'
client_script 'client/api.lua'
client_script 'client/oldstyle.lua'
client_script 'client/start.lua'

ui_page 'html/index.html'

files {
    'settings.json',
    'locales/*.json',
    'images/*.png',
    'html/index.html',
    'html/css/*.css',
    'html/app.js',
    'html/lib/*.js',
    'html/ui/*.js',
}
