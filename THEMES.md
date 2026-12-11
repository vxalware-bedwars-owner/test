# Themes

A theme changes Novoline's colours and can add a backdrop, palm fronds and your own pictures inside the panels. Themes are files on your machine. Nothing is downloaded.

## Install a theme

1. Open your executor's `workspace` folder and go to `Novoline/themes`. Novoline creates the folder on first run.
2. Put the `.nvtheme` file in it. One folder deep also works, so an unzipped folder can go in as it is.
3. Run `themereload`, or restart Novoline.
4. Pick the theme in Settings, Appearance.

`themes/Sunset Strip.nvtheme` in this repo is a small example you can try.

## Make a theme

Create a folder in `Novoline/themes`. The folder name is the theme name.

```
Novoline/themes/My Theme/
  theme.json
  mascot.png
  sticker.png
```

Pictures must be PNG, 1024 pixels or smaller on each side. Roblox cannot show SVG, so export SVG art to PNG first. File names may use letters, numbers, spaces, `-` and `_`.

Run `themereload` after every edit to see the change.

### theme.json

```json
{
  "name": "My Theme",
  "color": "#D63EBA",
  "look": {
    "top": "#3A3FE0",
    "sat": 0.74,
    "lift": 0.1,
    "glow": 1,
    "edge": 3,
    "sweep": ["#3A3FE0", "#FF3A86"],
    "rim": ["#7A8CFF", "#FF60BE"],
    "ink": ["#FFD880", "#FF5CAA"]
  },
  "scene": {
    "sky": ["#3A3FE0", "#A43FD6", "#FF3A86"],
    "glow": ["#FF7AD0", "#FF3A86"],
    "island": ["#0D0D2C", "#381032"],
    "fronds": {"leaf": "#1C1270", "shade": "#561272", "rim": "#FF7AD0"},
    "stars": true,
    "flyby": {"image": "sticker", "height": 0.1, "ratio": 2, "seconds": 46},
    "toast": {"image": "mascot", "every": 4},
    "art": [
      {"image": "mascot", "tab": "home", "card": "Friends", "anchor": [1, 1], "offset": [18, 22], "size": [166, 132], "move": "peek"}
    ]
  }
}
```

Only `name` is required. Leave out anything you do not want.

| Key | What it does |
| --- | --- |
| `color` | Accent colour for switches, buttons and glows. |
| `look.top` | Colour at the top of every card. Cards fade from this to `color`. |
| `look.sat`, `look.lift` | How strong (0 to 1) and how bright (0 to 0.3) the card colour is. |
| `look.glow` | Strength of the halo around cards, 0 to 1. |
| `look.edge` | Brightness of the card outline, 1 to 5. |
| `look.rim` | Outline colours, top to bottom. |
| `look.ink` | Title colours, top to bottom. |
| `look.sweep` | The two colours on the theme's chip in Settings. |
| `scene.sky` | Backdrop colours behind the menu, top to bottom. 2 to 12 colours. |
| `scene.glow` | Pulsing glow at the bottom of the screen. |
| `scene.island` | Colours of the island at the top of the screen. |
| `scene.fronds` | Shows the swaying palm fronds in these colours. |
| `scene.stars` | Twinkling stars in the sky. |
| `scene.flyby` | A picture that flies across the sky. `height` is a share of the screen height, `ratio` is width divided by height, `seconds` is one crossing. |
| `scene.toast` | A picture that peeks out of every Nth notification. |
| `scene.art` | Pictures inside panels. Up to 24. |

### Panel pictures

Each entry in `scene.art` needs `image`, `tab`, `card` and `size`.

| Key | Meaning |
| --- | --- |
| `image` | File name without `.png`. |
| `tab` | `home`, `commands`, `players`, `music`, `scripts`, `settings` or `plus`. |
| `card` | The panel on that tab. See the list below. |
| `size` | Width and height in pixels. The picture is fitted inside. |
| `anchor` | Corner to stick to. `[0, 0]` is top left, `[1, 1]` is bottom right. |
| `offset` | Pixels to nudge from that corner. |
| `move` | `bob`, `peek`, `bounce`, `spin` or `pulse`. Leave out for a still picture. |
| `fade` | 0 is solid, 0.95 is almost invisible. |

Panels by tab:

| Tab | Cards |
| --- | --- |
| home | `Profile`, `Friends`, `Server`, `Game`, `NowPlaying`, `Quick`, `QuickCommands` |
| commands | `Toggles`, `Recent`, `Library`, `RunBar` |
| players | `Selected`, `PlayerList` |
| music | `NowPlaying`, `Queue` |
| scripts | `ScriptShelf`, `ScriptDetail` |
| settings | `Categories`, `Options`, `QuickSettings`, `Shortcuts` |
| plus | `PlusActions`, `PlusUsers` |

Pictures sit behind the text of a panel, so put them where the panel is empty.

## Share a theme

Run `themepack My Theme`. Novoline writes `My Theme.nvtheme` next to the folder. That one file holds `theme.json` and every PNG, and it is what you send to other people.

Only share pictures you made or have permission to use. Whoever shares a theme is responsible for what is in it.

## Change a built-in theme

A theme folder with the same name as a built-in theme adds to it. A folder called `Vice City` with only a `scene.art` list keeps the Vice City colours and adds your pictures.
