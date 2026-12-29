# Scripting

- [First steps](#first-steps)
- [Functions](#functions)
- [Zones](#zones)
- [Options](#options)
- [What an option does](#what-an-option-does)
- [Who may use it](#who-may-use-it)
- [Parts of an entity](#parts-of-an-entity)
- [Menus](#menus)
- [Hold, wait, progress](#hold-wait-progress)
- [Icons](#icons)
- [Checks on the server](#checks-on-the-server)
- [Events](#events)

## First steps

Add targets from a client script. Add `dependency 'fsx_target'` to the `fxmanifest.lua` of your script.

```lua
exports.fsx_target:addModel('prop_atm_01', {
    label = 'Use the ATM',
    icon = 'card',
    onSelect = function(data)
        print('ATM at', data.coords)
    end,
})
```

- Every function that adds something returns an ID, or `false` and the reason. The reason also shows in the F8 console.
- When your script stops, its options go.
- An option with the same `name`, from the same script, for the same target and the same `bones`, takes the place of the one before.

## Functions

All of them are client exports: `exports.fsx_target:addModel(...)`. `options` is one option or a list of up to 32.

**Add**

| Function | Where the options show |
|---|---|
| `addModel(models, options)` | On everything with this model. A name, a hash or a list |
| `addEntity(netIds, options)` | On the entity with this network ID, for entities every player sees |
| `addLocalEntity(entities, options)` | On an entity that only this player has |
| `addGlobalPed(options)` | On all people who are not players |
| `addGlobalPlayer(options)` | On all other players |
| `addGlobalVehicle(options)` | On all vehicles |
| `addGlobalObject(options)` | On all objects |
| `addGlobalOption(options)` | Everywhere, also when looking at nothing |
| `addSphereZone(zone)`, `addBoxZone(zone)`, `addPolyZone(zone)` | In a [zone](#zones) |

**Change and remove**

| Function | What it does | Returns |
|---|---|---|
| `remove(id)` | Removes what one call added | How many options went |
| `replace(id, options)` | Gives a target other options, under the same ID | `true` |
| `removeZone(id)` or `removeZone(name)` | Removes a zone, or all zones with this name | How many zones went |
| `removeModel(models, names)`, `removeEntity(netIds, names)`, `removeLocalEntity(entities, names)` | Removes options by `name`, a name or a list. Without `names`, all options of these targets | How many options went |
| `removeGlobalPed(names)`, `removeGlobalPlayer(names)`, `removeGlobalVehicle(names)`, `removeGlobalObject(names)`, `removeGlobalOption(names)` | The same for the global ones | How many options went |

Removing by name also removes options that other scripts added under this name. To remove only your own, use the ID.

```lua
local id = exports.fsx_target:addEntity(netId, {
    { name = 'crate_open', label = 'Open the crate', serverEvent = 'crates:open' },
    { name = 'crate_push', label = 'Push it', event = 'crates:push' },
})

exports.fsx_target:removeEntity(netId, 'crate_push')
exports.fsx_target:remove(id)
```

**Read and control**

| Function | Returns |
|---|---|
| `isActive()` | `true` while the eye is open |
| `getTarget()` | What the player looks at: `{ entity, netId, model, type, coords, distance, options }`, or `nil`. `options` is how many show |
| `getTargetOptions(entity)` | What scripts added for an entity: `{ global, model, entity, localEntity }`, each a list of options |
| `zoneExists(id)` or `zoneExists(name)` | `true` or `false` |
| `exists(id)` | `true` while something of this add is left |
| `disableTargeting(on)` | Nothing. `true` closes the eye and keeps it shut until your script says `false` or stops |
| `open()`, `close()` | `true` if it opened or closed |
| `setCursor(on)` | `true` if the cursor went into the list, or out of it |
| `openSettings()` | `true` if the [player's settings](controls.md#your-own-eye) opened, `false` if [you locked them](configuration.md#one-eye-for-everyone) or another menu is open |

```lua
exports.fsx_target:disableTargeting(true)
playCutscene()
exports.fsx_target:disableTargeting(false)
```

## Zones

```lua
exports.fsx_target:addSphereZone({
    name = 'bench',
    coords = vector3(195.2, -933.8, 30.7),
    radius = 1.2,
    options = { label = 'Sit down', icon = 'user', event = 'benches:sit' },
})

exports.fsx_target:addBoxZone({
    coords = vector3(24.5, -1346.3, 29.5),
    size = vector3(1.0, 2.5, 1.0),
    rotation = 270,
    options = { label = 'Pay', icon = 'cart', serverEvent = 'store:pay' },
})

exports.fsx_target:addPolyZone({
    points = { vector3(10.0, 10.0, 30.0), vector3(14.0, 10.0, 30.0), vector3(12.0, 15.0, 30.0) },
    thickness = 3.0,
    options = { label = 'Search the floor', icon = 'search', event = 'scene:search' },
})
```

| Field | Zone | Default | Meaning |
|---|---|---|---|
| `coords` | sphere, box | | The middle |
| `radius` | sphere | 2 | In metres |
| `size` | box | 2, 2, 2 | Width, length and height in metres |
| `rotation` | box | 0 | In degrees |
| `points` | poly | | 3 to 64 corners, in order |
| `thickness` | poly | 4 | Height in metres, half above and half below the points |
| `minZ`, `maxZ` | poly | | Bottom and top, instead of `thickness` |
| `anyHeight` | all | `false` | No top and no bottom. `minZ` or `maxZ` beside it limits one side |
| `options` | all | | One option or a list |
| `name` | all | | For `removeZone` and `zoneExists` |
| `through` | all | false | Also counts when the player looks through it at something behind, as with the bars of a cell |
| `marker` | all | `true` | Show a [mark](configuration.md#marks) while the player can use the zone |
| `debug` | all | `false` | Outline this zone |

## Options

Only `label` and one [action](#what-an-option-does) or `openMenu` are required.

| Field | Type | Meaning |
|---|---|---|
| `label` | text | The name in the list, up to 80 characters |
| `description` | text | A second line |
| `name` | text | For removing and replacing |
| `icon` | text | An [icon](#icons) |
| `iconColour` | text | Its colour: `#cb0219`, `red`, `rgb(203, 2, 25)` |
| `order` | number | Smaller numbers come first. 0 without one |
| `distance` | number | Reach in metres. Without it, `aim.reach` of the [settings](configuration.md#looking) counts |
| `onSelect`, `export`, `event`, `serverEvent`, `command` | | [What it does](#what-an-option-does) |
| `args` | any | Handed to the action |
| `groups`, `notGroups`, `onDuty`, `items`, `anyItem`, `canInteract` | | [Who may use it](#who-may-use-it) |
| `showUnavailable`, `reason` | | [Show it with the reason](#show-the-reason) |
| `bones`, `nearest`, `offset`, `offsetAbsolute`, `offsetSize` | | [Parts of an entity](#parts-of-an-entity) |
| `menuName`, `openMenu` | text | [Menus](#menus) |
| `hold`, `cooldown`, `progress`, `keepOpen` | | [Hold, wait, progress](#hold-wait-progress) |

## What an option does

With more than one of these, the first in this order counts:

| Field | What happens |
|---|---|
| `onSelect` | Your function runs with `data` |
| `export` | `'resource.name'` calls `exports.resource:name(data)`. `'name'` is an export of your own script |
| `event` | `TriggerEvent(event, data)` |
| `serverEvent` | `TriggerServerEvent(serverEvent, data)`. Read [Checks on the server](#checks-on-the-server) |
| `command` | Runs the command, without a slash |

```lua
exports.fsx_target:addGlobalPlayer({
    { label = 'Give the keys', icon = 'key', export = 'my_keys.give' },
    { label = 'Wave', icon = 'hand', command = 'e wave' },
    { label = 'Show my card', icon = 'id-card', serverEvent = 'cards:show', args = { side = 'front' } },
})
```

`data` has these fields. What does not apply is `nil`.

| Field | Meaning |
|---|---|
| `entity` | The entity. In a server event, its network ID, or 0 |
| `netId` | Its network ID |
| `model`, `type` | Its model, and `ped`, `player`, `vehicle` or `object` |
| `coords`, `distance` | The point looked at, and how far it is |
| `zone`, `zoneId` | The name of the zone, or its ID without one, and its ID |
| `bone`, `door` | The bone, and the number of its vehicle door |
| `name`, `label`, `args` | From the option |
| `resource` | The script that added it |
| Fields of your own | Every other field you put into the option, such as `shopId = 4` |

## Who may use it

```lua
exports.fsx_target:addGlobalVehicle({
    { label = 'Impound', groups = { police = 2, mechanic = 0 }, onDuty = true, serverEvent = 'impound:take' },
    { label = 'Pick the lock', items = { lockpick = 1, gloves = 1 }, event = 'locks:pick' },
    { label = 'Break the window', items = { 'hammer', 'crowbar' }, anyItem = true, event = 'locks:smash' },
    {
        label = 'Refuel',
        event = 'fuel:start',
        canInteract = function(entity, distance, coords, name, bone)
            return GetVehicleFuelLevel(entity) < 95.0
        end,
    },
})
```

| Field | Meaning |
|---|---|
| `groups` | A group, a list, or `{ group = grade }` with the lowest grade. One of them is enough |
| `notGroups` | Not for members of these |
| `onDuty` | `true`: only on duty in one of `groups`, or in any job without `groups` |
| `items` | An item, a list, or `{ item = quantity }`. The player needs all of them |
| `anyItem` | `true`: one of the items is enough |
| `canInteract` | Your function, called with `(entity, distance, coords, name, bone)`. The option shows when it returns `true`. It runs several times per second while the player looks at the target, so keep it short and without `Wait` |

These fields decide what shows. They do not protect the server: [check there](#checks-on-the-server) too.

### Show the reason

An option the player cannot use is hidden. It shows with a lock and the reason when:

- `showUnavailable = true` is in the option, or `list.unavailable` in the [settings](configuration.md#list) is on, and a group, duty or an item is missing. `reason` in the option replaces the text.
- `canInteract` returns `false` and a text.
- its `cooldown` runs.

```lua
exports.fsx_target:addModel('v_ilev_gb_vauldr', {
    label = 'Open the vault',
    icon = 'lock',
    items = 'thermite',
    showUnavailable = true,
    reason = 'You need thermite',
    event = 'bank:vault',
    canInteract = function()
        if GetClockHours() < 20 then return false, 'Not before 20:00' end
        return true
    end,
})
```

## Parts of an entity

| Field | The option shows near |
|---|---|
| `bones` | One of these bones, a name or a list. `aim.bone` in the [settings](configuration.md#looking) is how near |
| `nearest` | `true`: only the option whose bone is closest, of the options that were added together |
| `offset` | A point of the model. 0 to 1 on each axis, from left to right, back to front, bottom to top |
| `offsetAbsolute` | A point in metres from the middle of the entity |
| `offsetSize` | How near the offset, in metres. 1 without it |

```lua
exports.fsx_target:addGlobalVehicle({
    { label = 'Check the wheel', bones = { 'wheel_lf', 'wheel_rf', 'wheel_lr', 'wheel_rr' }, event = 'wheels:check' },
    { label = 'Look under the hood', offset = vector3(0.5, 1.0, 0.5), offsetSize = 1.2, event = 'engine:look' },
})
```

## Menus

`openMenu` opens a menu, `menuName` puts an option into one. `openMenu = 'home'` leads back to the start. "Back" is there on its own.

```lua
exports.fsx_target:addGlobalPlayer({
    { label = 'Police', icon = 'shield', openMenu = 'police', groups = 'police' },
    { label = 'Cuff', icon = 'handcuffs', menuName = 'police', serverEvent = 'police:cuff', groups = 'police' },
    { label = 'Search', icon = 'search', menuName = 'police', serverEvent = 'police:search', groups = 'police' },
})
```

- A menu can open another menu.
- Scripts can add options to the menus of other scripts.
- An option with `openMenu` does not show while its menu is empty.
- An option with `openMenu` can have an action too. Both happen.

## Hold, wait, progress

| Field | Meaning |
|---|---|
| `hold` | Milliseconds the player must hold the button on the row |
| `cooldown` | Milliseconds until this player can choose it again |
| `progress` | A progress bar of [fsx_lib](https://github.com/fsx-framework/fsx-lib) before the action. If the player cancels it, nothing happens |
| `keepOpen` | `true`: the eye stays open after the choice |

```lua
exports.fsx_target:addModel('prop_bin_05a', {
    label = 'Search the bin',
    icon = 'trash',
    hold = 600,
    cooldown = 30000,
    progress = { label = 'Searching', duration = 4000 },
    serverEvent = 'bins:search',
})
```

The cooldown counts on the player's computer and ends when they leave. If it matters, keep the time on the server.

## Icons

`icon` is one of these:

- A name: `eye`, `hand`, `card`, `bag`, `handcuffs`, `trash`, `food`, `medical`, `leaf`, `fire`, `sword`, `dice`, `bed`, `bin`, `spray`, or an icon of fsx_lib such as `car`, `door`, `key`, `lock`, `user`, `users`, `money`, `box`, `wrench`, `gear`, `phone`, `chat`, `search`, `shield`, `star`.
- A class such as `'fas fa-car'`. The closest drawing shows.
- The address of a picture: `nui://my_script/icon.png` or `https://…`

Without an icon, or with an unknown one, a dot shows.

## Checks on the server

A modified game can send any event at any time, with any entity. So the server event must check for itself who sends it, where they stand and what they may do. Two server exports help with the place:

```lua
RegisterNetEvent('impound:take', function(data)
    local src = source
    if type(data) ~= 'table' then return end
    local vehicle, problem = exports.fsx_target:checkEntity(src, data.netId, { type = 'vehicle', distance = 6.0 })
    if not vehicle then return end
    if not isPolice(src) then return end
    DeleteEntity(vehicle)
end)
```

| Function | Returns |
|---|---|
| `checkEntity(source, netId, rules)` | The entity on the server, or `false` and a code |
| `checkPoint(source, coords, distance, bucket)` | `true`, or `false` and a code. Take `coords` from your server script, not from the event |

| Rule | Meaning |
|---|---|
| `distance` | Metres between the player and the middle of the entity. 10 without it |
| `type` | `ped`, `player`, `vehicle` or `object` |
| `model` | A name or a hash |

Both also check that player and target are in the same routing bucket. For `checkPoint` that needs `bucket`.

| Code | Meaning |
|---|---|
| `NO_PLAYER` | The player is gone |
| `NO_ENTITY` | There is no such entity |
| `WRONG_TYPE`, `WRONG_MODEL` | It is something else |
| `WRONG_BUCKET` | It is in another routing bucket |
| `TOO_FAR` | The player is not there |
| `BAD_POINT` | `coords` is not a position |

Do not use `data.coords`, `data.distance`, `data.args`, `data.resource` or fields of your own to decide anything on the server. Check groups, duty and items again there, with the [functions of the core](https://github.com/fsx-framework/fsx-core/blob/main/docs/scripting.md#server-functions).

## Events

Both are for client scripts:

| Event | When | Data |
|---|---|---|
| `fsx_target:active` | The eye opens or closes | `true` or `false` |
| `fsx_target:selected` | The player chose an option | The `data` of [the option](#what-an-option-does) |

```lua
AddEventHandler('fsx_target:active', function(open)
    SetHudVisible(not open)
end)
```
