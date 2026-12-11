![Novoline](media/banner.png)

# Novoline

A free, source-available Roblox script hub.

Novoline is a sidebar hub with a command bar, a music player, a Dynamic Island, floating tool panels and home screen widgets. Everything is themeable, and your settings, binds and layouts are saved between sessions.

## Quick start

Run this in your executor:

```lua
loadstring(game:HttpGet("https://gitlab.com/PrismSoftworks/novoline/-/raw/main/public/novoline.lua"))()
```

This loads `public/novoline.lua`, the bundled build of everything in `src/`.

| Key | Action |
| --- | --- |
| `K` | Open or close the sidebar |
| `;` | Open the command bar |

Both keys can be changed in Settings. Commands use the `;` prefix by default, for example `;fly`.

## What's inside

- **Home**: profile, server info, quick actions and your widgets.
- **Commands**: the full command list with search, pins, binds and autoexec.
- **Players**: everyone in the server, with goto, spectate, ESP and more.
- **Music**: search and play songs, with cover art that tints the interface.
- **Scripts**: search community scripts and run them.
- **Settings**: themes, wallpapers, keybinds, layouts, profiles and the experimental custom player list and hotbar.
- **Plus**: commands that work on other Novoline users.
- **Panels**: fly, reanimation, aimbot, serverhop, friends, UGC, gamepass, automate, animation bundles and more.

## Plugins

Novoline loads [Infinite Yield plugins](https://iyplugins.pages.dev/), so most `.iy` files work without changes.

1. Put the `.iy` or `.lua` file in `workspace/Novoline/plugins`, or put it in `workspace` and run `;addplugin name`.
2. Run `;reloadplugins`. The commands show up under Plugins in the command list.
3. Run `;plugins` to see, reload, add or remove plugins.

The IY helpers are there: `notify`, `getPlayer`, `getRoot`, `getstring`, `splitString`, `isNumber`, `execCmd`, `addcmd`, and services by name (`Players`, `UserInputService` and the rest).

Plugins can also make their own panel:

```lua
local ui = Novoline.Panel("My Plugin", 300)
ui:Label("Hello")
ui:Toggle("Enabled", false, function(on) end, "Optional subtitle", "flash")
ui:Slider("Speed", 16, 120, 16, function(value) end)
ui:Input("Type and press enter", function(text) end)
ui:Button("Do it", function() end, "play")
ui:Toggled()
```

For an on-screen HUD, `Novoline.Overlay(width, height, onMoved)` gives a Novoline-styled frame that drags and stays on screen.

See `plugins/` for examples, including a keystrokes overlay.

## Building from source

The source lives in `src/` as Luau modules. [darklua](https://github.com/seaofvoices/darklua) bundles them into one file.

1. Install [Rokit](https://github.com/rojo-rbx/rokit), then run `rokit install` in this folder to get darklua.
2. Run `./build.sh`.
3. The bundle is written to `public/novoline.lua`. Load it with `loadstring(readfile("novoline.lua"))()` after copying it into your executor's workspace.

## Project layout

```
src/
  init.luau      startup: services, settings and the load order for everything below
  core/          loader, boot sequence, http, account, FPS cap, hidden UI container
  commands/      every chat command, split by category (movement, character, troll,
                 exploit, targets, misc), the command runner and the plugin system
  tabs/          the sidebar tabs (home, commands, playerlist, music, scripts, settings, plus)
  decks/         the full-screen deck version of each tab
  panels/        floating tool panels (fly, aimbot, reanimation and the rest)
  ui/            shared interface pieces: menu, notifications, icons, themes, dropdowns, sliders
  features/      features with no tab of their own: reanimation, avatar, fly, freecam, cover colors
media/           the banner and coin icons on this page
themes/          an example theme, see THEMES.md
plugins/         example plugins
.darklua.json    bundler config
public/          novoline.lua, the bundle the loader runs
build.sh         builds public/novoline.lua
```

Every module returns a function. `init.luau` calls it with an `env` table that holds the shared values the module needs, for example:

```lua
return require("./panels/fly")({
	createInstance = createInstance,
	runService = runService,
})
```

State that changes after startup, such as the current theme or keybinds, lives on the shared `_nvL` table so every module sees the latest value.

## Network and data

Novoline talks to these services:

- Roblox web APIs for thumbnails, friends, presence and games.
- SoundCloud for music search.
- Roblox's audio library for the startup, click and notification sounds.
- Molto (molto.pages.dev) for every icon.
- ScriptBlox and RoScripts for the Scripts tab.
- `rawth.net` for nametags, Plus and reanimation animations.
- Discord's local RPC on `127.0.0.1` for the invite button.
- The AI provider you pick (OpenRouter, OpenAI, Anthropic or your own address), only if you turn on a provider for the assistant. Your request text, the conversation so far, the command list, the names of your plugin, theme and AI files, the song title and the player names in your server go to that provider with your own key. When the assistant looks something up, the Novoline source it reads and the game's instance names, script source and remote calls it inspects go there too. Your conversations are saved on your own machine in `Novoline/assistant_chats.json`, and the clock button in the assistant panel opens earlier ones. Scripts it writes are saved in `Novoline/AI`, and a script or plugin only runs after you tap it. Its remote spy is [Cobalt](https://gitlab.com/upio/cobalt), downloaded when first used. When your executor's own decompiler does not work, game script bytecode is sent to the Composite decompiler at `composite.mspaint.cc` to be read. Code it runs to inspect the game, clicks, typing and loading Cobalt each ask for a tap unless you turn on "Run code without asking" in Settings, AI Agent. With no provider set, nothing is sent.

Settings, binds, songs and caches are saved in the `Novoline/` folder of your executor's workspace.

## Support Novoline

Novoline is free. If you enjoy it, you can support development with a donation:

| | Coin | Address |
| --- | --- | --- |
| <img src="media/crypto/ltc.svg" width="20" alt="Litecoin"> | **Litecoin** (LTC) | `LPhQUoQuJwzQGco3dX5CusAXs2ufwq3fo9` |
| <img src="media/crypto/btc.svg" width="20" alt="Bitcoin"> | **Bitcoin** (BTC) | `bc1qjatcz859qcc9us705ntjwx3amqxu2324dr0ec2` |
| <img src="media/crypto/eth.svg" width="20" alt="Ethereum"> | **Ethereum** (ETH) | `0x4a71ddD49F7afe3177791Ce1b9C0dDd28e482346` |
| <img src="media/crypto/sol.svg" width="20" alt="Solana"> | **Solana** (SOL) | `BA2FhoyebKbhr39wP1gZdcaV9i6H6b2URtTZti3iM4Zo` |

Send each coin on its own network only. Coins sent on the wrong network can't be recovered.

## Credits

- The startup sound, the tab click and the boot zoom come from [Domain](https://github.com/jensonhirst/Domain) by Shlex.
- Sounds are played by ID from Roblox's audio library: the Windows 11 startup sound (`6958727243`, uploaded by shlexr), the click (`1180994874`) and the notification and menu open/close sound (`255881176`, pitched down for open and close, an idea from Domain).
- Icons come from [Molto](https://molto.pages.dev/).

## Disclaimer

Novoline is not affiliated with, endorsed by, or sponsored by Roblox Corporation. Roblox is a trademark of Roblox Corporation. Running third-party scripts can break Roblox's Terms of Use and can get your account banned. Use it at your own risk.

## License

Copyright (c) 2026 Prism Softworks. Novoline is source-available, not open source. The code is public so you can see what you run, but it is not free to take. It is licensed under the [PolyForm Strict License 1.0.0](LICENSE).

You can:

- Read the code.
- Run Novoline for yourself, unchanged, from the official loadstring or your own build of this repo.

You can't:

- Reupload or mirror the script or the source anywhere, including other repos, paste sites, script sites and Discord servers.
- Change it and share your version, or copy any part of it into your own scripts or hubs.
- Sell it, resell Plus or the Nametag, or use it for anything commercial.
- Remove or hide who made it.

Reuploads and copies get a copyright (DMCA) takedown on whatever site hosts them. If you get a notice, the license gives you 32 days to take your copy down. After that your right to use Novoline ends.

Some code is adapted from other projects under their own licenses. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
