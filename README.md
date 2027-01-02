# Atlas-CFM for WoW Forever

Maps, loot tables and quests for dungeons and raids. For the WoW Forever client (Interface 16001). Not tested on Blizzard's servers.

The maps and loot include custom dungeons, raids and items.

## Where it comes from

| | |
|---|---|
| Based on | https://octowow.st/git/praxis/Atlas-CFM |
| Started from | commit [`152e8e9f9f`](https://octowow.st/git/praxis/Atlas-CFM/commit/152e8e9f9fa78835eeb373c7237f026f618ff81f), version 1.60 |
| Authors | CFM and others, Forever version published by praxis. The original is https://github.com/byCFM2/Atlas-CFM |
| Licence | GPL-2.0 or later, see `LICENSE` |

This isn't the authors' version but, at least for now, a quick fix of it. The authors aren't responsible for our
changes. To contribute, please go to the original: see [CONTRIBUTING.md](CONTRIBUTING.md).

## What we changed

- The search index is built a little at a time in the background, so the game no longer freezes after login.
- The item ID line in tooltips is muted.
- With the Server option on "Auto", the custom dungeons, raids, world bosses and items show on the Forever client. They were hidden. If your server has none of them, set it to "Classic".

More in [CHANGELOG.md](CHANGELOG.md). [Every changed line](https://github.com/daev-code/Atlas-CFM/compare/60d5426f33...main).

## Install

`git clone https://github.com/daev-code/Atlas-CFM.git` in `Interface\AddOns`, or give that link to a tool that installs addons
from git. If you download the zip instead, rename the folder in it to `Atlas-CFM`: the game needs that exact name.

It replaces the original version: both use the same folder and settings.

## Tests

Offline, against a simulated game. They need Python with `lupa` and nothing else.

    python -I tests/all.py

---

The original readme:

# Atlas-CFM for OctoWoW (modern client port)

This is a port of **Atlas-CFM 1.60** by CFM (https://github.com/byCFM2/Atlas-CFM, GPL-2.0-or-later) to the OctoWoW
game client, which uses the modern WoW interface API instead of the 1.12 one. All maps, loot tables, quests and
translations are the original add-on's; only the code was adapted:

- 1.12 implicit `this` / `arg1` / `event` handler globals became explicit handler parameters.
- 1.12 functions that the modern client renamed (item info, bags, quest log, add-on info, spellbook, skills) are
  served by `Compat.lua` as file-local names; the add-on never overwrites a Blizzard global or method.
- Item tooltips ("drops from ...") use one modern tooltip post-hook instead of replacing GameTooltip methods.
- World map markers sit on the modern world map canvas.
- The version check over the "LFT" world channel is switched off.
- "Check Completed Quests" registers the server's `TWQUEST` add-on message prefix (the modern client drops
  add-on messages with unregistered prefixes).
- The first-run welcome is Atlas's own small window; showing Blizzard's shared StaticPopup from an add-on tainted
  the guild window at login ("blocked from an action only available to the Blizzard UI").
- Scroll lists use the modern `FauxScrollFrame_OnVerticalScroll` arguments; the 1.12 `OptionsButtonTemplate` and
  checkbox sizes are recreated (`Templates.xml`) so the buttons line up as on 1.12.
- Solid panel backgrounds use `SetColorTexture`; the dropdown library gets the 1.12 vararg `arg` table.
- Not yet ported: the buttons and reagent info on the 1.12 trade skill / craft windows (the modern client has a
  different profession window).

Install: copy the `Atlas-CFM` folder into `Interface\AddOns`. Open with `/atlas`.

---

# Atlas‑CFM — Documentation (WoW 1.12)

Overview: Atlas‑CFM is a dungeon map browser with an integrated loot panel and quests module. It is compatible with World of Warcraft 1.12 and includes localization support.

![main](https://github.com/user-attachments/assets/fb4b69fc-158c-4f55-a0dd-bfd0a7967170)


1) Compatibility and Requirements
- Client: WoW 1.12 (Interface: 11200)
- Addon folder: Interface\AddOns\Atlas-CFM
- Saved variables:
  - Account-wide: AtlasCFMOptions
  - Per-character: AtlasCFMCharDB
- Optional dependencies (detected if installed): EquipCompare, EQCompare, pfQuest, pfUI

2) Installation
- Copy the Atlas‑CFM folder to Interface\AddOns
- Enable the addon on the character selection screen

3) Quick Start and Controls
- Open/Close Atlas‑CFM: /atlas
- Open options: /atlas options (or /atlas opt)
- Minimap button (if enabled):
  - Left-click — open Atlas‑CFM
  - Middle-click — open Atlas‑CFM options
  - Right-click + drag — move the button
- The AtlasCFM window can be dragged when unlocked (lock button on the frame)
- Right-click on the AtlasCFM window (if enabled) — close AtlasCFM and open the World Map

- **World Map Markers**:
  - Icons for Dungeons, Raids, World Bosses, and Transport routes (Zeppelins, Boats, Tram) directly on the World Map.
  - Interactive tooltips showing level ranges and destinations.
  - Clicking a marker automatically opens the corresponding map in Atlas‑CFM.
- **Profession & Crafting Integration**:
  - Comprehensive catalogs for all professions and world events.
  - Automatic detection of player professions and recipe knowledge (Known/Unknown).
  - Filtering of loot and recipes based on your character's professions.
  - Reagent requirements and crafting information displayed in item tooltips.
- **Enhanced Item Tooltips**:
  - Displays loot sources, drop rates, and boss names.
  - Integrated recipe information (reagents, skill required).
  - Support for comparison addons (EquipCompare, EQCompare).
- **Server Specialization**: Switch the target server (e.g., TurtleWoW, Vanilla+) to adapt loot tables, quest data, and display server-specific markers.
- **Wishlist System**: Save desired items to a personal wishlist for quick tracking.
- **pfQuest Integration**:
  - Right-click on an item to search for it in the pfQuest database.
  - Search quest starters and rewards directly from the Atlas interface.
- Optional: cursor coordinates overlay on the default World Map.

5) Window and UI Elements
- Main frame: AtlasCFMFrame
- Drop-downs:
  - Map Type (category)
  - Instance selection
- Top buttons:
  - Lock/Unlock — toggle window movement
  - Options — open Atlas‑TW options
  - Quests — show/hide quests panel
  - Loot Panel — show/hide bottom loot panel
- Loot panel: section buttons and items area with scrolling
- Quests panel: quest counter, quest entries, faction buttons, "Story" button

6) Options (highlights)
- Show Button on Minimap — show the minimap button
- Auto‑Select Instance Map — auto-select instance map by current zone
- Right‑Click for World Map — right-click closes Atlas and opens the World Map
- Show Acronyms — show instance acronyms
- Clamp window to screen — keep the window within the screen
- **Server Selection** — Change the target server specialization for data and markers.
- **Show Map Markers** — Toggle icons for dungeons and transport on the World Map.
- **Profession Filters** — Filter tooltip info based on chosen professions.
- Show cursor coordinates on World Map — toggle AtlasCFMOptions.AtlasCursorCoords

7) Commands
- /atlascfm — toggle Atlas‑CFM window
- /atlascfm options (or /atlascfm opt) — open options
- /atlascfm ver — print your local Atlas‑CFM version to chat
- /atlascfm ver check — immediately publish your version to LFT and print confirmation

8) First Run
- On the first run, a setup prompt may be shown once
- AtlasCFMCharDB.FirstTime controls the one‑time greeting behavior

9) FAQ
- The window is invisible
  - Check Scale/Transparency in options
  - Type /atlascfm
- Minimap button is missing
  - Enable "Show Button on Minimap" in options
- Right‑click opens the World Map
  - Disable "Right‑Click for World Map"
- No quests for the instance
  - Check your faction (Alliance/Horde)
  - Some instances may have no quests

10) Tips
- Auto‑select is handy when farming: the correct map opens automatically when you enter an instance
- For item comparison, enable the appropriate tooltip integration (EquipCompare)
- Hide the loot panel temporarily to save space inside the Atlas window

11) Localization
- Atlas-CFM uses a modular localization system based on namespaces
- Structure:
  - `Locales/LocalizationFramework.lua` — Core localization system
  - `Locales/[locale]/` — Language-specific files (enUS, deDE, esES, ptBR, zhCN)
  - Each locale has 9 modules: Core, Zones, Bosses, Classes, Factions, Spells, ItemSets, MapData, QuestData
- Automatic fallback to English for missing translations
- To add/update translations: edit the corresponding file in `Locales/[locale]/`

12) Technical Details
- No external Babble libraries required (replaced by modular system)
- All localization data is loaded via `Locales/locales.xml`

Feedback
- Report bugs and requests: which maps/quests/rewards are incorrect, your client language, and client version
