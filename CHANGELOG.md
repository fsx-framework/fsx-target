# Changelog

## 0.2.0

- New default eye: smaller brackets that turn over a target. Lines in `settings.cfg` and choices of players stay.
- Zones: `anyHeight = true` leaves out the height.
- `exists(id)` and `setCursor(on)`.
- The eye finds plants, wire fences and glass that have options, when there is nothing to choose behind them.
- [Older functions](docs/migrating.md#older-functions): 7 metres without a distance, zones without a height, a zone takes the place of one with its name, `RemoveZone` for entity zones, `AddComboZone`, `AddGlobalType`, options as a map, `job = 'all'`, and `addCheck` for fields of your own.
- Zones: `through = true` also counts when the player looks through the zone at something behind it, as with the bars of a cell.

## 0.1.0

First version. Needs FSX Core 1.0 and fsx_lib 0.1.0 or newer.

- **Targets:** people, players, vehicles, objects, models, entities, parts of a vehicle, spheres, boxes and polygons.
- **Options:** groups, duty, items, own checks, reach, order, menus, hold to confirm, cooldown, progress bar.
- **The eye:** 17 shapes or a picture, with size, colours, position, opacity and animation.
- **The list:** four layouts on any side, with mouse, mouse wheel, arrow keys and number keys.
- **Marks:** marks on places nearby, an outline around the target.
- **Vehicle doors:** open and close doors, hood and trunk.
- **For owners:** settings in `settings.cfg`, targets without a script in `config.lua`.
- **For players:** `/eye` for their own eye. The server can lock it.
- **Scripting:** exports for the client, checks for the server, and the exports older scripts use.
- **Languages:** English, German, Spanish, French.
