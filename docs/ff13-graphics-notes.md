# How Final Fantasy XIII gets its look, and what we take from it

Researched 26 December 2026 from public sources only. The game's own files were not opened, and nothing of theirs (code, shaders, textures) is used here.

**How solid is this?** Square Enix has published little about the in-game renderer. Most detail comes from one graphics programmer's frame capture of the PC version (one area, one person's reading). PC Gamer's analysis confirms the single-pass renderer and the reliance on edge smoothing for hair. No official figures were found for triangle budgets, level of detail or streaming.

| What they do | Source | What it means for us |
|---|---|---|
| Scenery sunlight is stored ahead as **one light/dark value**, not worked out live | Frame capture | **Done.** `sunmap.gd`: shade height per spot, rebuilt at once when the sun or city changes. No bake |
| Live shadows only for characters, plus a few simple stand-in shapes so characters darken in stored shade. Two maps, no layers | Frame capture | **Done from afar.** The four live layers rest beyond about 420 m; close up they still run |
| Everything drawn in **one pass**, most of it solid | Frame capture, PC Gamer | We already do this |
| **No bump detail on scenery**; shading is painted into the textures | Frame capture | Open: our stone surface is now the largest single cost |
| Repeated objects sent in very large groups (about 8,500 cards at once) | Frame capture | Partly: 317 groups in the main view, theirs 354 with 200 of those a likely mistake |
| Small screen effects: bloom, faint light shafts at 320 x 180, a light tint at the end | Frame capture | Ours are already cheap |
| Brightness tightly controlled, so the grade has little to do | Frame capture | An art lesson for later |
| Cutscene light tuned by hand for every shot and character | Square Enix, via Autodesk | Useful when we make cinematic moments |
| Original ran at 576p on Xbox 360, and 720p on PC at launch | Digital Foundry (quoted), PC Gamer | On a modern Mac that leaves a lot of spare power |

Sources: [frame capture thread, archived](https://web.archive.org/web/2024/https://twarchive.thew.nu/threads/Final-Fantasy-XIII.html) · [PC Gamer port analysis](https://www.pcgamer.com/final-fantasy-xiii-and-xiii-2-port-analysis-durantes-verdict/) · [Autodesk Japan interviews](https://area.autodesk.jp/case/game/ff13/index-5.html) · [Digital Foundry, quoted on ResetEra](https://www.resetera.com/threads/digital-foundry-final-fantasy-13-on-xbox-one-x-is-a-back-compat-masterpiece.81761/) · [GDC 2008 engine talk, GameAnim](https://www.gameanim.com/2008/07/14/final-fantasy-face-driven-technology/) · [RPGFan on Crystal Tools](https://www.rpgfan.com/feature/crystal-tools-without-a-craftsman-examining-the-development-of-final-fantasy-xiii/)
