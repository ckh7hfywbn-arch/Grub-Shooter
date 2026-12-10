# Grub Shooter: Art Direction and Design System

The look: a Slugterra-style underground adventure with Borderlands-style illustrated
presentation. Modern stylized 3D, chunky clean characters, and a bright neon
cavern. The tech is futuristic wasteland gear, the spaces are comfortable but
adventurous. Bright by default; never dark, never oversaturated, and no glowing
outlines on everything.

**Where it lives in code**
- UI tokens and drawing kit: `scripts/ui/ui_kit.gd` (`const K := preload(...)` everywhere)
- Lighting grades and practical light colors: `scripts/art/moods.gd`
- Cel shading and ink outlines: `scripts/art/toon.gd`, `scripts/art/char_mat.gd`, `scripts/art/look.gd`

New UI should draw from the kit's tokens. Don't use raw `Color(...)` literals in UI code.

## 1. Palettes

| Tier | Token | Use |
|---|---|---|
| Primary | `MIDNIGHT`, `MIDNIGHT_HI`, `PURPLE_DEEP` | every surface: panels, plates, scrims |
| Primary | `VIOLET`, `VIOLET_HOT` | Grub energy, identity, titles |
| Primary | `ELECTRIC`, `ELECTRIC_HI` | tech, terminals, data, info |
| Primary | `TEAL`, `CYAN` | go / good / ready |
| Secondary | `AMBER`, `AMBER_HI` | warm light, rewards, live prompts |
| Secondary | `STEEL`, `STEEL_HI`, `GUNMETAL`, `BRASS` | industrial hardware, secondary controls |
| Semantic | `DANGER` | hostile, destructive |
| Ink | `INK` | every outline (comic ink) |

**Text on dark surfaces.** These four stay at a contrast of 4.5:1 or better:
- `TEXT_HI` for titles and values
- `TEXT` for body copy
- `TEXT_DIM` for secondary copy
- `TEXT_LABEL` for field labels (warm brass)

`TEXT_OFF` is only for locked or disabled items.

**Roles.** Buttons take a role, never a raw color. Call `K.role(name)` with one of:

| Role | Color | Use |
|---|---|---|
| `primary` | teal | the one forward action |
| `accent` | violet | Grub / identity actions |
| `secondary` | steel | Settings, Back, Close |
| `reward` | amber | missions, loot |
| `warning` | amber | needs a second press |
| `info` | electric blue | tech / data |
| `danger` | red | destructive or hostile |

## 2. Typography

Two faces:
- **Display:** Bangers, for anything shouted (titles, buttons, values).
- **Body:** Chakra Petch Bold, for anything read (copy, labels).

Every string is drawn with an ink outline and a drop shadow (`K.text`).

| Token | px | Use |
|---|---|---|
| `FS_HERO` | 64 | KO stamp, title cards |
| `FS_H1` | 40 | screen titles (tab on the panel) |
| `FS_H2` | 30 | primary buttons, section heads |
| `FS_H3` | 22 | card titles, values, objective |
| `FS_BODY` | 18 | body copy |
| `FS_SMALL` | 15 | labels, hints |
| `FS_CAPTION` | 13 | tags, button sub-lines |
| `FS_MICRO` | 12 | HUD micro tags only; nothing smaller |

## 3. Panels

The shape language is one riveted plate with cut corners (`K.plate`), drawn as:
1. an ink outline
2. a metal rim
3. a gradient body
4. a bevel line

`K.panel(ci, shape, kind)` picks the surface:
- `menu`: deep purple with a brass rim. Used for menus and dialogue (the identity surface).
- `terminal`: blue-black glass with an electric rim. Used for Ryder-Net, data and the inventory.
- `card`: raised purple. Used for cards inside a panel.
- `alert`: ember red with an amber rim. Used for hostile states and warnings.
- `reward`: deep teal. Used for results and success.

Text that floats over the 3D scene, such as subtitles, sits on `K.scrim`. That's a soft fade-edged band, not a box.

**Hardware details** (Dec 2026 UI pass). Every machined surface also gets these, so screens read as pieces of
Ryder's underground tech:
- `K.grain`: brushed-metal streaks.
- `K.brackets`: corner brackets around the frame. Brass on menus, electric on terminals.
- `K.lamp`: a status bulb that breathes.
- `K.header`: an engraved title over a notched rule (`K.rule`), with an optional caption.
- `K.stencil`: tiny serial labels such as "RYDER-NET // FIELD BOOT".

**One language, a different job per screen:**

| Screen | Surface | Its own idea |
|---|---|---|
| Title and pause main | `rail` page style | Numbered rows hang off a lit rail. A carriage follows the focused row. A side card shows real data: the SAVE FILE on the title, FIELD STATUS on pause. |
| Settings, controls, credits | `panel` page style | Machined plate, engraved header, tabs (Q / E). A help strip explains the focused row. |
| Pack and lab terminal | `terminal` | Same frame, grain and electric brackets. The lab keeps its brass wall housing and scan lines. |
| Loading | boot console | A terminal plate that logs build steps, plus a FIELD NOTE tip card. |
| Dialogue | comm channel | A portrait bay (Guppy drawn, people get their initial on their color), the name along a rule, and signal bars while typing. |

## 4. Buttons

All buttons are a `PlateButton`: a skewed plate with an accent tab on the left.
- **Hover or focus:** the plate fills with the role color, slides 10 px, and a light sweep and chevron appear.
- **Press:** the plate squashes about 6%.
- **Compact buttons:** used for segments and tabs. `selected` shows the pick.
- **Sub-line:** `FS_CAPTION` in `TEXT_DIM`, tinted toward the role color on hover.
- **Destructive actions** take two presses. The first press relabels the button and turns it `danger`.

## 5. Icon language

Icons are drawn in code from `K.icon(name, ...)`, never from bitmaps. Every icon follows the same rules:
- a chunky silhouette with a 2–3 px ink outline
- one accent color
- brass on anything mechanical
- at most one white glint

Current icons:
- HUD: health, blaster, power, enemy, ammo, interact, objective, jump
- Characters: guppy
- Items: scrap, shard, lock, chest

**Keys and buttons** are always shown with `K.keycap`:
- amber for a live prompt in the world
- steel on reference pages (the controls page)

Phones never see keyboard keys (`story._ctl`).

## 6. Inventory items

Every item is shown with `K.item_tile`:
- a card panel with a rim in the rarity color
- a rarity band across the top
- the icon on a soft radial glow in the rarity color
- a count badge when there's more than one
- the name in `FS_H3`
- the rarity name plus 5 pips

Items you haven't found yet show as a dim "?" card.

**Ryder's pack** (`scripts/ui/inventory_screen.gd`, opened with I, the touch pack button, the stash chest or the upgrade bench) is the one inventory screen. It uses the terminal panel with four tabs: ITEMS, EQUIPMENT, GRUBS and CRAFTING.
- Cards share one look: rarity rim and band, a glow behind the icon, a count badge, and a tag (EQUIPPED / QUICK USE / NEW / BRING HOME).
- Important items get a slow sheen and a gem in the corner.
- Selecting a card lights its rim white and fills the detail panel.
- Arrivals pop. Cards fade in, staggered, when a page opens.
- Hovering a card for a moment shows a tooltip.
- Nothing on the pack screen is smaller than `FS_CAPTION`.

## 7. Rarity

There are five tiers on a fixed cool-to-hot ladder:

| Tier | Name | Color |
|---|---|---|
| 0 | Common | steel |
| 1 | Uncommon | green-teal |
| 2 | Rare | electric blue |
| 3 | Epic | violet |
| 4 | Legendary | amber-gold |

Rarity always shows in the color and in a shape (gem plus pips), so it reads without color vision.

Current assignments:
- Loot: Scrap Bundle is common, Cage Lock is uncommon, Glow Shard is rare.
- Guppy's color variants are tiered by the bond they need: Nightglass is tier 0 and Gilded is tier 4.

## 8. Materials and shading

- **Characters:** `Toon` cel shading. Two shade steps, a tinted shadow (never grey or black), a sharp gloss, and a soft cool rim.
- **Outlines:** the ink outline is a post pass (`Look.add_outline`), so the world and characters share one line weight.
- **Surfaces** stay matte (roughness 0.8–0.9). Metal is reserved for gear: brass trim, gunmetal frames, steel pipes.
- **Emission** is only for things that are lights: crystals, screens, bulbs, Grub glow. Energy is 1–3 for accents. Large surfaces are never emissive.
- **Palette:** wood is warm brown, stone is blue-indigo, foliage is mint, violet and pink. Accents come from the UI palette so the world and the UI match.

## 9. Lighting

Every place uses one grade from `Moods`:
- **ADVENTURE (the woods by day):** a bright crystal-lit cavern with cool blue-violet depth haze and a warm amber key.
- **MYSTERY (night, the intro):** deep blue with a moonlight key and a warm lantern fill.
- **COZY (the cabin):** warm amber ambient with lamp pools.
- **TECH (the lab):** a lower, cool steel-blue ambient so the teal screens, violet crystals and amber work lights shape the room.
- **DANGER:** carried by the UI (alert panels, red HUD) and red-amber practical lights. There's no global grade, so fights stay readable.

Rules for every grade:
- Shadows are tinted, never black.
- Glow only appears on things that emit (HDR threshold about 1).
- Saturation is 1.2 or less. Contrast is 1.05–1.15.
- Every shot has one warm and one cool light.

Practical light colors are tokens in `Moods`: `LAMP_WARM`, `LAMP_CANDLE`, `TECH_TEAL`, `TECH_BLUE`, `CRYSTAL_VIOLET`, `DANGER_RED`, `MOON`.

## 10. Animation and transitions

| Token | Seconds | Use |
|---|---|---|
| `T_FAST` | 0.12 | hover and press feedback |
| `T_BASE` | 0.22 | panels in and out, tab switches |
| `T_SLOW` | 0.45 | banners, reveals |
| `T_SCENE` | 0.8 | fades between places |

Curves:
- `K.ease_out` (cubic) for arrivals.
- `K.ease_back` (a small overshoot) for things that land, such as stamps and rewards.

Panels rise 30 px as they fade in. Nothing pops in on a single frame.

Menu pages slide in the direction you travel: deeper pages come from the right, Back returns from the left. Side
cards arrive a beat after their panel.

**Interface sounds** (`MenuScreen.ui(name)`, files `sfx/ui_*.wav` from `tools/sfxgen/make_sfx_ui.py`):

| Sound | When |
|---|---|
| hover | focus moves (rate-limited) |
| confirm | press |
| back | Back, Esc, Quit |
| open / close | a menu, the pack or the terminal opens or closes |
| tab | tabs, segments, a new objective |
| error | refusals and two-press warnings |
| reward | an item acquired, crafted, or a results screen |

## 11. HUD

The HUD shows only what you act on. It reads in a fixed order:
- **Top-left:** vitals, and the quick-use chip under them.
- **Top-center:** the Raider plate, only in a fight.
- **Top-right:** the objective. It is a scrim, not a box. A new goal flashes and sweeps, then steps back to 60% after 6 s.
- **Bottom-center:** one rig, read left to right:
  - the weapon module: blaster name or HOLSTERED, three mod sockets (lit in the mod's rarity color when fitted), and capsules
  - Guppy's chamber: the shot itself
  - the Obsidian reactor: the power move. When it's ready the callout shows the key on PC.

Use prompts are tied to the world. `ui.show_prompt(label, world_pos)` puts a marker on the object and hangs the chip
beside it on a leader line, never over the crosshair. Anything off screen falls back to the center chip, and touch
still taps the chip.

## 12. Settings that change the look

The accessibility settings feed the drawing code, so new UI must use them too:
- `GameSettings.text_px(base)` for dialogue and subtitle sizes.
- `text_bg` for their backing.
- `shake_mult()` for any shake (camera or HUD).
- `flash_mult()` for full-screen flashes. Partial `ui.white()` flashes scale with it; a full white scene cover doesn't.
- `crosshair_scale()` for the reticle.

Character movement uses the shared gait (`kit.gait`). Clips play at measured ground speed, so feet never skate (see CLAUDE.md).
