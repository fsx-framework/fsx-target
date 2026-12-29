# Configuration

- [Change a setting](#change-a-setting)
- [What players can change](#what-players-can-change): [one eye for everyone](#one-eye-for-everyone)
- [Settings](#settings): [key](#key), [eye](#eye), [list](#list), [choosing](#choosing), [looking](#looking), [not usable while](#not-usable-while), [highlight](#highlight), [marks](#marks), [vehicle doors](#vehicle-doors), [sound](#sound), [screen](#screen), [other scripts](#other-scripts), [developers](#developers)
- [Shapes](#shapes)
- [Your own picture](#your-own-picture)
- [Layouts](#layouts)
- [Other scripts that say no](#other-scripts-that-say-no)
- [Targets without a script](#targets-without-a-script)
- [Texts and languages](#texts-and-languages)

## Change a setting

Copy the line you want from [`settings.example.cfg`](../fsx_target/settings.example.cfg) into your `settings.cfg` and change the value:

```cfg
setr fsx:fsx_target:eye.style "cat"
setr fsx:fsx_target:list.side "left"
```

Then run `exec settings.cfg` in the server console. It counts at once. Only `key.eye`, `settings.command` and `names.also` need a restart of the package.

A wrong value is ignored: the default stays, and the server console names the setting.

## What players can change

Players change the settings marked "yes" below with `/eye`: the shape, colours, size and position of the eye, the list, how to choose, marks and sounds. Everything else is yours alone.

| | |
|---|---|
| Your value | What every player starts with |
| A player's value | Counts over yours, for that player. Kept on their computer |
| A locked setting | Your value for everyone. Players no longer see it |

### One eye for everyone

Nothing is locked by default. This line keeps players from changing anything:

```cfg
setr fsx:fsx_target:locked "*"
```

Every player then has your eye, also those who changed theirs before, and `/eye` only says that the server has set it. Set it to `""` and run `exec settings.cfg` again, and players have their own choices back.

To lock only some settings, name them:

```cfg
setr fsx:fsx_target:locked "eye.style, eye.colour, eye.size"
```

The key itself is a setting of the game. Players can always change it there.

## Settings

### Key

| Setting | Default | Values | Players | Meaning |
|---|---|---|---|---|
| `key.eye` | `LCONTROL` | a key |  | The key for new players. Everyone can change it in the settings of the game |
| `key.mode` | `hold` | `hold`, `toggle` | yes | `hold`: open while the key is down. `toggle`: one press opens, the next closes |
| `settings.command` | `eye` | a word |  | The command that opens the own settings of a player. Empty for none |

### Eye

| Setting | Default | Values | Players | Meaning |
|---|---|---|---|---|
| `eye.style` | `brackets` | `eye`, `almond`, `iris`, `cat`, `lashes`, `robot`, `scan`, `dot`, `ring`, `target`, `crosshair`, `plus`, `brackets`, `hexagon`, `diamond`, `triangle`, `hand`, `none` | yes | The [shape](#shapes) |
| `eye.found` | `same` | `same`, `eye`, `almond`, `iris`, `cat`, `lashes`, `robot`, `scan`, `dot`, `ring`, `target`, `crosshair`, `plus`, `brackets`, `hexagon`, `diamond`, `triangle`, `hand`, `none` | yes | The shape over a target. `same` keeps `eye.style` |
| `eye.image` | empty | an address |  | [Your own picture](#your-own-picture) instead of the shape |
| `eye.imageFound` | empty | an address |  | Another picture over a target. Empty keeps `eye.image` |
| `eye.size` | `22` | 12–120 px | yes | Size on a 1080p screen, in pixels |
| `eye.thickness` | `1.2` | 0.5–4 | yes | How thick the lines are |
| `eye.filled` | `false` | `true`, `false` | yes | Fill the closed shapes |
| `eye.colour` | `#f5f5f6` | `#rrggbb` | yes | Colour while there is nothing to choose |
| `eye.colourFound` | `#f5f5f6` | `#rrggbb` or empty | yes | Colour over something with options. Empty uses the colour of the server |
| `eye.opacity` | `80` | 10–100 % | yes | Opacity while there is nothing to choose. Over a target it is always 100 |
| `eye.grow` | `104` | 100–200 % | yes | How large the eye is over a target |
| `eye.animation` | `spin` | `none`, `pulse`, `blink`, `spin`, `bounce` | yes | What the eye does over a target |
| `eye.shadow` | `true` | `true`, `false` | yes | A soft shadow, for bright places |
| `eye.x` | `50` | 5–95 % | yes | Position from the left of the screen. The game always looks at the middle |
| `eye.y` | `50` | 5–95 % | yes | Position from the top of the screen |

### List

| Setting | Default | Values | Players | Meaning |
|---|---|---|---|---|
| `list.layout` | `list` | `list`, `compact`, `icons`, `wheel` | yes | [How the options show](#layouts) |
| `list.side` | `right` | `right`, `left`, `above`, `below` | yes | Where the list is, seen from the eye. `wheel` is always around it |
| `list.gap` | `28` | 8–200 px | yes | Space between the eye and the list |
| `list.size` | `100` | 70–150 % | yes | Size of the list |
| `list.opacity` | `90` | 30–100 % | yes | How dark the rows are |
| `list.rows` | `8` | 3–20 | yes | How many rows show before the list scrolls |
| `list.icons` | `true` | `true`, `false` | yes | Icons in the list |
| `list.numbers` | `true` | `true`, `false` | yes | The number key of each row |
| `list.unavailable` | `false` | `true`, `false` |  | Also show options the player lacks a group or an item for, [with the reason](scripting.md#who-may-use-it) |

### Choosing

| Setting | Default | Values | Players | Meaning |
|---|---|---|---|---|
| `choose.mode` | `cursor` | `cursor`, `direct` | yes | `cursor`: a click puts the cursor in the list. `direct`: the mouse wheel marks a row, a click picks it |
| `choose.button` | `left` | `left`, `right` | yes | The mouse button for it. The other one goes back a menu |
| `choose.single` | `false` | `true`, `false` | yes | A click picks the option when there is only one |
| `choose.quick` | `false` | `true`, `false` | yes | The keys 1 to 9 pick a row at once. Other scripts still hear them |
| `choose.stay` | `false` | `true`, `false` | yes | Keep the eye open after a choice |

### Looking

| Setting | Default | Values | Players | Meaning |
|---|---|---|---|---|
| `aim.distance` | `7` | 1–30 m |  | How far from the player a target can be. No option reaches farther |
| `aim.reach` | `2` | 0.5–30 m |  | The reach of an option without a distance of its own |
| `aim.interval` | `100` | 30–500 ms |  | How often the open eye looks |
| `aim.assist` | `0` | 0–1 m |  | Also find things this far beside the point looked at. 0 for exact aiming |
| `aim.bone` | `1.25` | 0.2–3 m |  | How far from a bone its options show |

### Not usable while

| Setting | Default | Values | Players | Meaning |
|---|---|---|---|---|
| `block.dead` | `true` | `true`, `false` |  | No eye while the player is dead |
| `block.cuffed` | `true` | `true`, `false` |  | No eye while the player is cuffed |
| `block.vehicle` | `false` | `true`, `false` |  | No eye in a vehicle |
| `block.swimming` | `false` | `true`, `false` |  | No eye while swimming |
| `block.busy` | `true` | `true`, `false` |  | No eye during a progress bar or a skill check |
| `block.checks` | empty | exports |  | [Other scripts](#other-scripts-that-say-no) that can keep the eye shut |

### Highlight

| Setting | Default | Values | Players | Meaning |
|---|---|---|---|---|
| `highlight.enabled` | `false` | `true`, `false` | yes | Outline the vehicle or object with options, and mark the person |
| `highlight.colour` | empty | `#rrggbb` or empty | yes | Its colour. Empty uses the colour of the server |

### Marks

| Setting | Default | Values | Players | Meaning |
|---|---|---|---|---|
| `markers.style` | `dot` | `dot`, `ring`, `diamond`, `square`, `none` | yes | Marks on the places nearby that have options |
| `markers.when` | `open` | `open`, `always` |  | `always` also shows them while the eye is closed |
| `markers.range` | `10` | 2–50 m |  | How close a place has to be |
| `markers.max` | `24` | 1–64 |  | How many at the same time |
| `markers.size` | `14` | 6–60 px | yes | Size on a 1080p screen, in pixels |
| `markers.colour` | `#f5f5f6` | `#rrggbb` | yes | Colour of the marks |
| `markers.colourFound` | empty | `#rrggbb` or empty | yes | Colour of the mark on the place you look at. Empty uses the colour of the server |

### Vehicle doors

| Setting | Default | Values | Players | Meaning |
|---|---|---|---|---|
| `doors.enabled` | `true` | `true`, `false` |  | Options to open and close the doors, the hood and the trunk of any vehicle that is not locked |
| `doors.distance` | `2` | 1–5 m |  | How close the player has to be |

### Sound

| Setting | Default | Values | Players | Meaning |
|---|---|---|---|---|
| `sound.enabled` | `true` | `true`, `false` | yes | Sounds of the eye |
| `sound.volume` | `20` | 0–100 % | yes | Their volume |

### Screen

| Setting | Default | Values | Players | Meaning |
|---|---|---|---|---|
| `screen.accent` | empty | `#rrggbb` or empty | yes | Colour of this screen. Empty uses the colour of the server |
| `screen.motion` | `true` | `true`, `false` | yes | Movement on the screen |

### Other scripts

| Setting | Default | Values | Players | Meaning |
|---|---|---|---|---|
| `names.also` | empty | names |  | [Other target scripts](migrating.md) this one stands in for |

### Developers

| Setting | Default | Values | Players | Meaning |
|---|---|---|---|---|
| `debug.enabled` | `false` | `true`, `false` |  | [Outline every zone](troubleshooting.md#find-out-what-the-eye-sees) and show what the eye finds |
| `debug.range` | `60` | 10–300 m |  | How far the outlines of zones show |

## Shapes

![The shapes](images/eyes.jpg)

In this order: `eye`, `almond`, `iris`, `cat`, `lashes`, `robot`, `scan`, `dot`, `ring`, then `target`, `crosshair`, `plus`, `brackets`, `hexagon`, `diamond`, `triangle`, `hand`. `none` draws no shape, for example with a shape for `eye.found` only.

`eye.filled` fills `ring`, `hexagon`, `diamond` and `triangle`.

## Your own picture

```cfg
setr fsx:fsx_target:eye.image "nui://my_pictures/eye.png"
setr fsx:fsx_target:eye.imageFound "nui://my_pictures/eye_red.png"
```

- `nui://<resource>/<file>` is a file of one of your resources. It must be under `files` in the `fxmanifest.lua` of that resource. `https://` addresses work too.
- PNG, WebP, GIF and SVG work. Size, opacity and animation count for pictures, colours do not.
- If the picture does not load, the shape shows.

## Layouts

![Four layouts](images/layouts.jpg)

| `list.layout` | |
|---|---|
| `list` | Rows with icon, name and description |
| `compact` | The same, smaller |
| `icons` | Icons only, with the name of the marked one below |
| `wheel` | Icons in a circle around the eye, up to 10. With more options, a list shows |

## Other scripts that say no

`block.checks` names exports of other client scripts. The eye stays shut while one of them returns `true`:

```cfg
setr fsx:fsx_target:block.checks "my_police.isCuffed, my_hospital.isDown"
```

## Targets without a script

`targets` in `config.lua` adds options without a script of your own:

```lua
Config = {
    targets = {
        {
            models = { 'prop_atm_01', 'prop_atm_02' },
            options = { { label = 'Use the ATM', icon = 'card', command = 'atm' } },
        },
        {
            box = { name = 'desk', coords = vector3(441.1, -981.9, 30.7), size = vector3(1.0, 2.0, 1.0), rotation = 0 },
            options = { { label = 'Ask for help', icon = 'bell', serverEvent = 'police:help', cooldown = 60000 } },
        },
    },
}
```

| Key | Where the options show |
|---|---|
| `model`, `models` | On objects, vehicles or people with this model |
| `sphere`, `box`, `poly` | In a [zone](scripting.md#zones) |
| `global` | On all `peds`, `players`, `vehicles`, `objects`, or `everywhere` |

[Scripting](scripting.md#options) lists what an option can have. An update replaces `config.lua`, so note your changes. Restart the package after a change.

## Texts and languages

The texts are in `locales/`: English, German, Spanish and French. The server's language counts:

```cfg
setr fsx_locale "de"
```

For another language, copy `locales/en.json` to `locales/<language>.json` and translate it. A text that is missing shows in English. The names of options come from the scripts that add them.
