# Migrating

For scripts that were written for another target script.

- [Without changing a script](#without-changing-a-script)
- [Change a script](#change-a-script)
- [Fields](#fields)
- [Older functions](#older-functions)
- [What is different](#what-is-different)

## Without changing a script

1. Remove the other target script from `server.cfg`. While it runs, its own functions answer.
2. Put its resource name into `names.also`:

   ```cfg
   setr fsx:fsx_target:names.also "old_target"
   ```

3. If the `fxmanifest.lua` of a script has the old name under `dependency` or `dependencies`, change it to `fsx_target`.
4. Restart the server.

Calls such as `exports.old_target:addModel(...)` or `exports['old_target']:AddBoxZone(...)` now reach this package. Several names are separated by commas.

## Change a script

Replace the name of the other target script with `fsx_target` in the calls and in the `fxmanifest.lua`:

```lua
exports.fsx_target:addModel('prop_atm_01', { label = 'Use the ATM', icon = 'fas fa-credit-card', event = 'bank:open' })
```

## Fields

These other spellings work as well:

| Field | Same as |
|---|---|
| `iconColor` | `iconColour` |
| `drawSprite = false` in a zone | `marker = false` |
| `absoluteOffset = true` with `offset` | `offsetAbsolute` |
| `icon = 'fas fa-car'` | `icon = 'car'` |

## Older functions

Scripts that hand over `{ options = { ... }, distance = 2.0 }` use functions with capital letters. They work too:

| Function | |
|---|---|
| `AddCircleZone(name, centre, radius, more, targets)` | `more`: `useZ`, `debugPoly`. Without `useZ = true` the height does not count |
| `AddBoxZone(name, centre, length, width, more, targets)` | `more`: `heading`, `minZ`, `maxZ`, `debugPoly`. Without `minZ` or `maxZ` there is no limit on that side |
| `AddPolyZone(name, points, more, targets)` | `more`: `minZ`, `maxZ`, `debugPoly` |
| `AddComboZone(zones, more, targets)` | `more.name`. Each zone is a table with `center` and `radius`, with `center`, `length` and `width`, or with `points` |
| `AddTargetEntity(entities, targets)`, `AddEntityZone(name, entity, more, targets)` | |
| `AddTargetModel(models, targets)` | |
| `AddTargetBone(bones, targets)` | On all vehicles |
| `Ped(targets)`, `Player(targets)`, `Vehicle(targets)`, `Object(targets)` | Also as `AddGlobalPed` and so on |
| `AddGlobalType(type, targets)`, `RemoveGlobalType(type, labels)` | 1 for people, 2 for vehicles, 3 for objects |
| `RemoveZone(name)`, `RemoveTargetEntity(entities, labels)`, `RemoveTargetModel(models, labels)`, `RemoveTargetBone(bones, labels)`, `RemovePed(labels)`, `RemovePlayer(labels)`, `RemoveVehicle(labels)`, `RemoveObject(labels)` | Also as `RemoveGlobalPed` and so on |
| `AllowTargeting(on)`, `DisableTarget(on)`, `IsTargetActive()`, `IsTargetSuccess()` | |

A zone with a name that is there already takes its place.

Their options can have `label`, `icon`, `event`, `type` (`client`, `server` or `command`), `action`, `canInteract(entity, distance, option)`, `job`, `gang`, `excludejob`, `excludegang`, `item`, `required_item`, `num` and `distance`. `job = 'all'` is for everyone. The smaller `distance` of the option and its target counts, and 7 metres (`aim.distance`) without one.

```lua
exports.fsx_target:AddTargetModel({ 'prop_atm_01' }, {
    options = { { type = 'client', event = 'bank:open', icon = 'fas fa-credit-card', label = 'Use the ATM' } },
    distance = 2.0,
})
```

### Other fields

Options may have fields that this package does not know, such as `jobType`. A client script can say how one is checked:

```lua
exports.fsx_target:addCheck('jobType', function(value, entity, distance, option)
    return value == myJobType()
end)
```

The options with this field show when the function returns `true`. It counts for the older functions only, and until your script stops.

## What is different

| | Here |
|---|---|
| Reach without `distance` | 2 metres, and 7 for the older functions. For another reach, set `aim.reach` in the [settings](configuration.md#looking) |
| Farthest reach | 7 metres. For options with a larger `distance`, set `aim.distance` |
| `entity` in a server event | The network ID, or 0 |
| Groups and items | From the core. Their names must be those of your groups and items in `fsx.toml` |
| `citizenid`, `jobType` in an option | Not known. The option stays hidden and the F8 console names it. Use `canInteract`, or [say how to check it](#other-fields) |
| Functions that make people, such as `SpawnPed` | Not there. Create the person in your script and use `addLocalEntity` |
| A server event with an `entity` as handle | Use `NetworkGetEntityFromNetworkId` or [`checkEntity`](scripting.md#checks-on-the-server) |
