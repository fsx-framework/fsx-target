# Installation

- [Before you start](#before-you-start)
- [Install](#install)
- [Groups and items](#groups-and-items)
- [Check that it works](#check-that-it-works)
- [Leave parts out](#leave-parts-out)
- [Update](#update)
- [Remove](#remove)

## Before you start

| You need | |
|---|---|
| [FSX Core](https://github.com/fsx-framework/fsx-core) | 1.0 or newer |
| [fsx_lib](https://github.com/fsx-framework/fsx-lib) | 0.1.0 or newer |
| FXServer | The build FSX Core needs, with OneSync enabled |

**Run only one target script.** Remove others from `server.cfg`. If your scripts were written for one of them, read [Migrating](migrating.md).

## Install

1. Copy the `fsx_target` folder into your server's `resources`. Keep the folder name.

2. Add it to `server.cfg`, after the core and the library and before the scripts that use it:

   ```cfg
   exec settings.cfg

   ensure fsx_core
   ensure fsx_lib
   ensure fsx_target
   ```

3. Restart the server.

The package needs no permissions in the core.

## Groups and items

Options can ask for a group, for duty or for items. For that the core must send these fields to the player's game. Check this line in `fsx.toml`:

```toml
client_fields = ["job", "groups", "balance", "accounts", "inventory"]
```

| Field | For |
|---|---|
| `groups` | `groups` and `notGroups` |
| `job` | `onDuty`, and `groups` for the job |
| `inventory` | `items` |

Without `groups` and `job`, options for groups stay hidden. Without `inventory`, options do not ask for items.

Check the file, then restart the core:

```sh
fsx-server check --config fsx.toml
```

## Check that it works

1. Join and walk to a vehicle that is not locked.
2. Hold Left Ctrl and look at the driver's door. The eye turns red and "Front left door" shows beside it.
3. Click. The cursor is in the list.
4. Click the row. The door opens.

## Leave parts out

| Without | How |
|---|---|
| Vehicle doors | `setr fsx:fsx_target:doors.enabled "false"` |
| Marks on places | `setr fsx:fsx_target:markers.style "none"` |
| Sounds | `setr fsx:fsx_target:sound.enabled "false"` |
| The command `/eye` | `setr fsx:fsx_target:settings.command ""` |
| Players' own settings | `setr fsx:fsx_target:locked "*"`. See [One eye for everyone](configuration.md#one-eye-for-everyone) |

## Update

1. Read the [changelog](../CHANGELOG.md).
2. Note what you changed in `config.lua`.
3. Replace the folder and make those changes again. `settings.cfg` stays as it is.
4. Restart the server.

## Remove

Remove the `ensure` line and the folder. Scripts that add targets need another way to open their menus then.
