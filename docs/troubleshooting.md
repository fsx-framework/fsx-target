# Troubleshooting

Look at the F8 console first. Lines of the package start with `[fsx_target]`.

- [The eye](#the-eye)
- [Options](#options)
- [Scripts](#scripts)
- [Settings](#settings)
- [Find out what the eye sees](#find-out-what-the-eye-sees)

## The eye

| Problem | What to do |
|---|---|
| The key does nothing | The game keeps the key a player had first. Change it in the settings of the game under Key Bindings, FiveM. The eye stays shut while the player is dead or cuffed, during a progress bar, and while another menu is open. See [Not usable while](configuration.md#not-usable-while) |
| It never opens, for nobody | A script turned it off with `disableTargeting(true)`, or an export in `block.checks` always returns `true` |
| It closes by itself | The game lost the key. Try "Press once" in `/eye` |
| It is not where the player looks | `eye.x` and `eye.y` move only the picture. The game looks at the middle of the screen |
| Another key action happens too | Two scripts use the same key. Change one of them in the settings of the game |

## Options

| Problem | What to do |
|---|---|
| An option does not show | The player is farther away than `distance`, or 2 metres without it. Then check `groups`, `items` and `canInteract` |
| Options with `groups` never show, or options with `items` show to everyone | The core does not send these fields. See [Groups and items](installation.md#groups-and-items) |
| Options of a vehicle part do not show | The vehicle has no such bone, or the player looks too far from it. Raise `aim.bone` |
| Small things are hard to hit | Set `aim.assist` to `0.2` |
| A vehicle has no door options | It is locked, the door is broken, or the player sits in it |
| The wrong icon | Use a name from [Icons](scripting.md#icons), or a picture |

## Scripts

| Problem | What to do |
|---|---|
| "refused: option 1: …" | The text says which field is wrong, and which script added it |
| `No such export` | `ensure fsx_target` must come before your script in `server.cfg` |
| Options are gone after a restart of `fsx_target` | Restart your script too, or add its targets again when `onClientResourceStart` names `fsx_target` |
| "canInteract of … failed" | Your function has an error. The option stays hidden |
| A script for another target script finds nothing | See [Migrating](migrating.md#without-changing-a-script) |

## Settings

| Problem | What to do |
|---|---|
| A setting does not change | Run `exec settings.cfg` in the server console. The line needs `setr`, and no `#` in front |
| One player sees another eye | They chose it themselves. [Lock the settings](configuration.md#one-eye-for-everyone) to use yours for everyone |
| `/eye` says that the server has set the eye | `locked` is `"*"` in your `settings.cfg` |
| Your own picture does not show | Check the [address](configuration.md#your-own-picture), and that the file is under `files` in the `fxmanifest.lua` of its resource |

## Find out what the eye sees

```cfg
setr fsx:fsx_target:debug.enabled "true"
```

This outlines every zone nearby and shows, while the eye is open, the model, the network ID, the coordinates and the zones of what you look at. It counts for every player, so turn it off again.

`debug = true` in a [zone](scripting.md#zones) outlines only this one.

Still stuck? Ask on the [Discord](https://discord.gg/6qzN7UUNaG).
