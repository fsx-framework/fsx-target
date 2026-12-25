# fsx_target

<p>
  <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/Version-0.1.0-CB0219?style=flat-square&labelColor=000000" alt="Version: 0.1.0"></a>
  <a href="https://github.com/fsx-framework/fsx-core"><img src="https://img.shields.io/badge/FSX_Core-1.0+-CB0219?style=flat-square&labelColor=000000" alt="FSX Core: 1.0+"></a>
  <a href="https://github.com/fsx-framework/fsx-lib"><img src="https://img.shields.io/badge/fsx__lib-0.1+-CB0219?style=flat-square&labelColor=000000" alt="fsx_lib: 0.1+"></a>
  <a href="https://docs.fivem.net/docs/"><img src="https://img.shields.io/badge/FiveM-cerulean-F40552?style=flat-square&labelColor=000000&logo=fivem&logoColor=white" alt="FiveM: cerulean"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-Apache_2.0-555555?style=flat-square&labelColor=000000" alt="License: Apache 2.0"></a>
  <a href="https://discord.gg/6qzN7UUNaG"><img src="https://img.shields.io/badge/Discord-join-5865F2?style=flat-square&labelColor=000000&logo=discord&logoColor=white" alt="Discord: join"></a>
</p>

The third eye of FSX. Hold a key, look at a person, a vehicle, an object or a place, and choose what to do.

| ![A shopkeeper with rows of options](docs/images/person.jpg) | ![A car with a wheel of options](docs/images/vehicle.jpg) |
|---|---|
| A person, with the options as rows | A vehicle, with a wheel |
| ![A cash machine with compact rows](docs/images/object.jpg) | ![A cuffed person with a row of icons](docs/images/police.jpg) |
| An object, with compact rows | Icons below the eye, in your own colours |

## Features

| | |
|---|---|
| **Targets** | People, players, vehicles, objects, single models, single entities, parts of a vehicle, and places as spheres, boxes and polygons |
| **Options** | Icon, colour, description, reach, order, menus with a way back, hold to confirm, cooldown, progress bar |
| **Who may** | Groups and grades, duty, items, or a check of your script. Hide an option, or show it with the reason |
| **The eye** | 17 shapes or your own picture. Size, colours, position, opacity, animation |
| **The list** | Rows, compact rows, icons or a wheel, on any side of the eye |
| **Choosing** | Mouse, mouse wheel, arrow keys or number keys. Hold the key or press it once |
| **Marks** | Marks on places nearby, an outline around the target |
| **Vehicle doors** | Open and close doors, hood and trunk of unlocked vehicles |
| **Players** | Everyone can make the eye their own with `/eye`. One setting turns that off |
| **Languages** | English, German, Spanish, French, and any you add |
| **Scripts** | Exports to add and remove targets, checks for the server, and the exports older scripts use |

## Requirements

| | |
|---|---|
| [FSX Core](https://github.com/fsx-framework/fsx-core) | 1.0 or newer |
| [fsx_lib](https://github.com/fsx-framework/fsx-lib) | 0.1.0 or newer |
| FXServer | The build FSX Core needs, with OneSync enabled |

## Quick start

1. Copy the `fsx_target` folder into `resources`. Keep its name.
2. Add it to `server.cfg`, after the core and the library and before the scripts that use it:

   ```cfg
   ensure fsx_core
   ensure fsx_lib
   ensure fsx_target
   ```

3. Join, hold Left Ctrl and look at the door of a vehicle.

[Installation](docs/installation.md) has every step.

## Documentation

| Guide | What is in it |
|---|---|
| [Installation](docs/installation.md) | Install, groups and items, update, remove |
| [Controls](docs/controls.md) | Everything a player can do |
| [Configuration](docs/configuration.md) | Every setting, shapes, pictures, layouts, languages |
| [Scripting](docs/scripting.md) | Add targets, every field of an option, checks on the server |
| [Migrating](docs/migrating.md) | Use scripts that were written for another target script |
| [Troubleshooting](docs/troubleshooting.md) | Problems and what to do |

## Repository layout

| Path | Contents |
|---|---|
| `fsx_target/` | The resource to install |
| `fsx_target/settings.example.cfg` | Every setting, ready to copy |
| `docs/` | The guides |

## Contributing and security

See [CONTRIBUTING.md](CONTRIBUTING.md). Report vulnerabilities privately, as described in [SECURITY.md](SECURITY.md). For questions, join the [Discord](https://discord.gg/6qzN7UUNaG).

## License

[Apache License 2.0](LICENSE).

FSX is an independent project. It is not affiliated with Rockstar Games, Take-Two Interactive or Cfx.re.
