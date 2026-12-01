# MiaoServerChat

Roleplay proximity chat for **Project Zomboid Build 42** (single-player and multiplayer).

A modified fork of [MongooseChat](https://github.com/MongooseChat/MongooseChat) by Kialae / Team Mongoose, released under the MIT License.

> **Unofficial fork.** Not affiliated with or endorsed by the MongooseChat team.

---

## Features

- **Private channels** — `/w` (2 tiles) and `/pm` (any distance): only the speaker and the target ever receive the line, no speech bubble.
- **Addressed channels** — `/t`, `/lowto`, `/meto` target one person by **full name** (forename + surname); everyone in range still hears or sees it.
- **`/melow`** — a quiet action at low-voice range.
- **Dedicated IC chat tab** — shows every in-character channel and hides OOC and `/pm`. Toggle: sandbox `MongooseChat → Features → IC tab`.
- **Caret colour codes** — `^1` white, `^2` emote colour, `^3` red, `^4` green, `^5` blue, `^6` violet. `^^` prints a literal caret.
- **Copy name** — right-click a player → copy their full character name to the clipboard.
- **Fix** — `/do` now uses say range (15 tiles), matching the documentation.

Everything else (proximity speech, speech bubbles, nameplates, anonymity, languages, ASL, radio, lore notes, accessibility) is inherited from MongooseChat.

---

## Install

### Single player

1. Copy the `MiaoServerChat` folder into `%USERPROFILE%\Zomboid\mods\`
2. Enable it in the in-game **Mods** menu before loading a save

### Server

```ini
# servertest.ini
Mods=MiaoServerChat
WorkshopItems=<workshop id>
DisplayUserName=false
```

`DisplayUserName=false` is required — it disables vanilla nameplates so MiaoServerChat's own nameplates do not overlap them.

---

## Commands

| Command | Range | Who sees it |
|---|---|---|
| `/s` `/say` | 15 | everyone in range |
| `/l` `/low` | 6 | everyone in range |
| `/y` `/yell` | 60 | everyone in range |
| `/me` | 15 | everyone in range |
| `/melow` | 6 | everyone in range |
| `/do` | 15 | everyone in range |
| `/t <name> <msg>` | 15 | everyone in range, prefixed |
| `/lowto <name> <msg>` | 6 | everyone in range, prefixed |
| `/meto <name> <action>` | 15 | everyone in range, prefixed |
| `/w <name> <msg>` | 2 | **only the two of you** |
| `/pm <name> <msg>` | unlimited | **only the two of you** |

Names must be written in full: `/w Beth Linton hello`. Typing only the forename returns a hint.

---

## For mod authors

`MC_API` is byte-identical to the original upstream (API v1). See
[`docs/API.md`](https://github.com/MongooseChat/MongooseChat/blob/master/docs/API.md) upstream.

**One thing breaks:** the mod id changed.

```ini
# in your mod.info
require=MiaoServerChat    # was: require=MongooseChat
```

New channel names now appear on `MCOutboundMessage.channel`:
`whisper`, `pm`, `lowto`, `meto`, `melow`.

---

## Credits

- Original project: **MongooseChat** — https://github.com/MongooseChat/MongooseChat
- Copyright (c) 2025 Kialae (Mongoose Server), MIT License
- Third-party theme credits (Puddle, Kialae) as documented upstream
- Chinese localisation and the changes listed above: this fork

## License

MIT — see [LICENSE](LICENSE). The original copyright notice is preserved.
