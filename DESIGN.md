---
name: Wobble
description: Boards of pastel lists whose cards move like jello, and one page for what is due today.
colors:
  accent: "#007948"
  accent-soft: "#d5eedd"
  accent-ink: "#fbfffc"
  rose: "oklch(80% 0.105 22)"
  orange: "oklch(84% 0.11 64)"
  yellow: "oklch(90% 0.12 98)"
  green: "oklch(83% 0.125 160)"
  teal: "oklch(83% 0.085 210)"
  blue: "oklch(78% 0.095 270)"
  violet: "oklch(78% 0.11 322)"
  on-tint: "#0c1c16"
  late: "#a01717"
  late-soft: "#fcdcd6"
  soon: "#6d4300"
  soon-soft: "#fbe3ab"
  finished: "#00603a"
  finished-soft: "#cdeed9"
  error: "#be2323"
  night: "oklch(31% 0.075 272)"
  paper: "#faf7ef"
  surface: "#fffdf9"
  sunken: "#f1f3ea"
  ink: "#0c1c16"
  muted: "#52655c"
  rule: "#d3dacb"
typography:
  display:
    fontFamily: "Schibsted Grotesk, ui-sans-serif, sans-serif"
    fontSize: "clamp(2.75rem, min(8.4vw, 15vh), 7.5rem)"
    fontWeight: 900
    lineHeight: 0.94
    letterSpacing: "-0.035em"
  headline-landing:
    fontFamily: "Schibsted Grotesk, ui-sans-serif, sans-serif"
    fontSize: "clamp(2.25rem, 5vw, 4.25rem)"
    fontWeight: 900
    lineHeight: 0.94
    letterSpacing: "-0.035em"
  headline:
    fontFamily: "Schibsted Grotesk, ui-sans-serif, sans-serif"
    fontSize: "1.875rem"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "-0.02em"
  title:
    fontFamily: "Schibsted Grotesk, ui-sans-serif, sans-serif"
    fontSize: "1.125rem"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "-0.02em"
  body:
    fontFamily: "Instrument Sans, ui-sans-serif, sans-serif"
    fontSize: "1rem"
    fontWeight: 400
    lineHeight: 1.5
  body-landing:
    fontFamily: "Instrument Sans, ui-sans-serif, sans-serif"
    fontSize: "1.25rem"
    fontWeight: 400
    lineHeight: 1.45
  label:
    fontFamily: "Instrument Sans, ui-sans-serif, sans-serif"
    fontSize: "0.8125rem"
    fontWeight: 500
    lineHeight: 1.5
rounded:
  chip: "6px"
  small: "8px"
  control: "10px"
  panel: "14px"
  landing-list: "20px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "24px"
  group: "32px"
components:
  button:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.control}"
    padding: "0 16px"
    height: "40px"
  button-hover:
    backgroundColor: "{colors.sunken}"
  button-primary:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.accent-ink}"
    rounded: "{rounded.control}"
    padding: "0 16px"
    height: "40px"
  button-danger:
    backgroundColor: "{colors.error}"
    textColor: "{colors.paper}"
    rounded: "{rounded.control}"
    padding: "0 16px"
    height: "40px"
  button-landing:
    backgroundColor: "{colors.on-tint}"
    textColor: "{colors.surface}"
    rounded: "{rounded.panel}"
    padding: "0 28px"
    height: "54px"
  input:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.control}"
    padding: "8px 12px"
    height: "40px"
  label-pill:
    backgroundColor: "{colors.rose}"
    textColor: "{colors.on-tint}"
    typography: "{typography.label}"
    rounded: "{rounded.chip}"
    padding: "1px 8px"
  due-late:
    backgroundColor: "{colors.late-soft}"
    textColor: "{colors.late}"
    rounded: "{rounded.chip}"
    padding: "1px 8px"
  due-soon:
    backgroundColor: "{colors.soon-soft}"
    textColor: "{colors.soon}"
    rounded: "{rounded.chip}"
    padding: "1px 8px"
  due-finished:
    backgroundColor: "{colors.finished-soft}"
    textColor: "{colors.finished}"
    rounded: "{rounded.chip}"
    padding: "1px 8px"
  card:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.control}"
    padding: "10px 12px"
  nav-link-current:
    backgroundColor: "{colors.accent-soft}"
    textColor: "{colors.ink}"
    rounded: "{rounded.control}"
    padding: "8px 12px"
---

# Design System: Wobble

"Wobble" is a stand-in name. It is set in ApplicationController.

## Overview

**Creative North Star: "Jello on Paper"**

Warm paper, near-black green ink and seven pastels. Each board, list and label takes one pastel, and that colour follows it everywhere: tile, top bar, list head, calendar entry, pill. Things that move behave like a soft body: they lean, stretch and settle.

One world has two volumes. The signed-in app is calm: neutral pages, colour for finding your way and for due dates, light and dark themes. The public landing page, a plain file built from `site/`, is loud and light only: whole regions flood with the same board colours, headlines go to weight 900, and a see-through 3D jello card bends the headline behind it.

**Key Characteristics:**
- Seven pastels, always with the same dark ink on top
- One accent for actions and focus in the app: green, unless the reader picks another jello flavour
- Heavy grotesque headings over a plain, readable sans
- Flat at rest; shadow means held or floating
- Soft-body movement that stays still under reduced motion

## Colors

Warm neutrals and one deep green carry the app; seven pastels of similar lightness carry identity.

### Primary
- **Leaf Green** (accent): primary buttons, checkboxes, focus rings and today's date in the calendar. Its soft form marks the current place in the top bar and backs notices.

### Secondary
- **The seven board colours** (rose, orange, yellow, green, teal, blue, violet): chosen by the user for a board, list or label, and applied through a `tint-<name>` class that sets `--tint`. The landing page uses them as full-width regions.
- **On-tint ink** (on-tint): the only text colour on a pastel, in both themes. It measures at least 8.4:1 on all seven.

### Tertiary
- **Due colours** (late, soon, finished, each with a soft ground): overdue; today or tomorrow; done. Later dates have no colour. The chip's words say the same thing: "2 days late", "Tomorrow", "Dec 18".
- **Error red** (error): destructive buttons and alerts.
- **Night** (night): the landing page's playable-board region only, so the pastel lists glow against it.
- **Jello flavours**: saturated colours for the jello card and its swatches only, each paired with a field close to a board colour.

| Flavour | Jello | Field | Print |
|---|---|---|---|
| Lime (default) | `#86f02a` | `#f3b3ea` | on-tint |
| Orange | `#ff7a0a` | `#a5b7fb` | on-tint |
| Strawberry | `#ff2f4f` | `#f3dd72` | on-tint |
| Grape | `#c965ff` | `#ffbd78` | on-tint |
| Blueberry | `#5b97ff` | `#ffa59e` | on-tint |

### Neutral
- **Paper, Surface, Sunken**: page; panels, cards and fields; recessed areas and hover.
- **Ink, Muted, Rule**: text; secondary text, placeholders and field borders; hairlines and panel borders.

### Dark theme
`html[data-theme="dark"]` changes the values below. The pastels and on-tint keep theirs. It follows the system until the Theme menu stores Light or Dark.

### Flavours

The Theme menu offers the landing page's five jellies, Lime, Orange, Berry, Grape and Blue, after Plain (the values in this file), which is where everyone starts. A flavour colours the top bar and the ground on every page, boards included, tints the panels, and changes the accent set, in light and dark. Lists and cards keep their own colours. With Plain a board's own colour is its bar and ground. Pastels, due dates and errors keep theirs. The bright jelly colour is only for swatches: it can't carry text. An accent must reach 4.5:1 with accent-ink and stay clearly apart from error.

| Token | Dark | Token | Dark |
|---|---|---|---|
| paper | `#121816` | late | `#ffc4bb` |
| surface | `#222b28` | late-soft | `#6b2a25` |
| sunken | `#1a211f` | soon | `#ffdc93` |
| ink | `#e5ede9` | soon-soft | `#574113` |
| muted | `#a9bab2` | finished | `#a5ecc6` |
| rule | `#3a4742` | finished-soft | `#1d4d35` |
| accent | `#64c897` | error | `#f2897e` |
| accent-soft | `#1c3d2d` | accent-ink | `#05160d` |

Large tinted areas are remixed, not reused. In light they mix toward the neutrals in oklab: top bar 75%, board page 45%, list body 16%. In dark they keep the hue at low lightness and chroma: top bar 27%, page 34%, card 31%, list body 21%. List heads and tiles keep the full pastel in both themes.

### Named Rules
**The Same Ink Rule.** Text on a full-strength pastel is always on-tint (#0c1c16), in light and dark.

**The Colour Has a Job Rule.** In the app, a pastel names a board, list, label or person, and a due colour states a date. Neither is decoration.

**The Said Twice Rule.** Colour is never the only cue: due chips carry words, labels carry names, a chosen swatch carries a tick or its name, a person carries initials.

## Typography

**Display Font:** Schibsted Grotesk (with ui-sans-serif, sans-serif)
**Body Font:** Instrument Sans (with ui-sans-serif, sans-serif)

A sturdy, tightly set grotesque for headings and names; a clear sans for everything else. The app loads Schibsted Grotesk at 700 only; the landing page adds 900.

### Hierarchy
- **Display** (900, `clamp(2.75rem, min(8.4vw, 15vh), 7.5rem)`, 0.94): the landing headline only. At 860px and below it is `clamp(2.5rem, 12.6vw, 6rem)`.
- **Headline, landing** (900, `clamp(2.25rem, 5vw, 4.25rem)`, 0.94): one per region.
- **Headline, app** (700, 1.875rem, 1.2): page titles. A board's name is 1.5rem and a card's title in its dialog is 1.375rem.
- **Title** (700, 1.125rem, 1.2): groups and dialogs. List names and third-level headings are 1rem.
- **Body** (400, 1rem, 1.5): the app. Landing text starts at 1.125rem, and region intros are 1.25rem, held to 44ch.
- **Label** (500, 0.8125rem): pills. Card facts and calendar entries are 0.875rem. Weight 500 also marks card titles, buttons and field labels.

Headings balance their lines. Everything is sentence case.

## Layout

**App.** Pages sit in a centred 1200px column with 32px 24px 96px padding (24px 16px 72px on phones). The top bar is at least 60px tall. Today is a list plus a 240px board column, 48px apart. Boards are a grid of tiles at least 280px wide. A board opts out of the column and fills the window: 288px lists, 12px apart, scrolling sideways, each scrolling its own cards. A folded list is 48px wide with its name turned upright. Spacing mostly steps through 4, 8, 12, 16, 24 and 32px.

**Landing.** Full-width regions with content held to 1360px, side padding of `clamp(20px, 4.5vw, 72px)` and `clamp(72px, 10vw, 144px)` above and below. The first screen fills the window (620px minimum, 1100px maximum on wide screens). Two-column regions use uneven shares, and the Today screenshot runs off the right edge.

**Breakpoints.** App: 640px (bar wraps, lists snap at up to 84vw), 760px (the calendar becomes a day list), 860px (Today becomes one column). Landing: 860px (one column; the playable board scrolls sideways) and 520px (only the chosen flavour shows its name).

## Elevation & Depth

Flat at rest. Panels and cards are separated by tone and a 1px rule. In dark, higher surfaces are lighter.

### Shadow Vocabulary
- **Floating** (`0 1px 2px rgb(12 28 22 / 0.08), 0 16px 40px -16px rgb(12 28 22 / 0.35)`): dialogs, menus and toasts.
- **Held** (`0 2px 4px rgb(12 28 22 / 0.1), 0 28px 48px -12px rgb(12 28 22 / 0.4)`): a card or list being carried. It fades as the item lands.
- **Screenshot** (`0 40px 70px -30px`, ink mixed 45% into orange): the landing page's Today picture.

Dark uses the same shapes in stronger black. The jello card's depth is rendered: a clear physical material, soft studio reflections, and coloured light on the field behind.

### Named Rules
**The Picked Up Rule.** A shadow means something is held or floating. Cards at rest have none.

### Motion
Movement is part of the material.
- **Settle** (450ms, a spring curve with about 1% overshoot): slides, arrivals, dialogs, and morphs between a tile and its board or a card and its dialog.
- **Carry**: the item tracks the pointer exactly at 1.04 scale while its shape lags: up to 14° of lean and 12% of stretch. Tall items are firmer.
- **Landing**: the item keeps its momentum, squashes and jiggles. Up to three neighbours each side jiggle too, 45ms apart, each at 55% of the last.
- **Leaving**: a finished Today card comes loose at one corner and falls (780ms). An archived card drops off the page (520ms).
- **Reduced motion**: no wobble, slides, falls or morphs. A dragged item simply follows the pointer. The 3D card is drawn still and cannot be grabbed.

## Shapes

Rounded and soft, scaled by size: 6px for pills and calendar entries, 8px for swatches and thumbnails, 10px for controls and cards, 14px for panels, lists, tiles and dialogs. Landing pieces are larger and rounder: 14px buttons and cards, 18px word pills, 20px lists and screenshot, 40px for the flat stand-in card.

App borders are 1px. A dashed outline marks the gap a dragged card leaves. The landing page uses 2px ink lines between import items. Icons are 1.6px round-capped strokes on a 20px grid, drawn at 18px in the text colour.

## Components

### Buttons
Plain and compact in the app, chunky on the landing page.
- **Default:** surface with a rule border, 40px tall. Hover is sunken; pressed is rule.
- **Primary:** accent with accent-ink. Hover mixes in 12% ink.
- **Danger:** error with paper text and the same hover mix.
- **Quiet:** no ground or border. Hover is 8% ink.
- **Icon:** 36px square, muted, turning ink on hover.
- **Disabled:** rule ground, muted text.
- **Landing:** on-tint ground, surface text, 54px tall. Pressed scales to 0.97.
- **Focus:** a 2px accent outline, offset 2px. On pastels it is on-tint. On the landing page it is 3px on-tint, or light on dark regions.

### Chips
Small solid pills, never outlined.
- **Label and board pills:** full pastel, on-tint text, 6px corners. In the card dialog an unchosen label is a 35% tint and a chosen one is solid.
- **Due chips:** soft ground with matching dark text. A later date is plain muted text.
- **People:** 26px round pastels with bold 0.75rem initials. The colour is fixed per person. Extra people become a sunken "+2".
- **Word pills:** the landing page's feature names at up to 3.25rem, weight 900, on a pastel. They jiggle when touched.

### Cards / Containers
Quiet sheets on a coloured tray.
- **Card:** surface, 1px rule border, 10px corners. Labels, then title, then facts. Hover turns the border to the list's colour. The whole card is the link.
- **List:** a full-pastel head over a pale tinted body, 14px corners. The head is the drag handle.
- **Board tile:** solid pastel, at least 132px tall. Hover rises 3px and underlines the name.
- **Panel:** surface, rule border, 14px corners. Rows are split by hairlines.
- **Dialog:** up to 560px wide with 24px padding over a dimmed page. A card's dialog opens with a full-width pastel head.
- **Toast:** ink ground, paper text, at the bottom, with Undo or Dismiss.

### Inputs / Fields
- **App:** surface, 1px muted border, 10px corners, 40px tall. Sign-in fields are 44px. Labels sit above at weight 500.
- **Colour picker:** 32px pastel squares with a tick on the chosen one.

### Navigation
The top bar holds the name, places, search, theme, Account and Settings (only for whoever runs the server). Sign out is in Account. The current place has an accent-soft ground. On a board the whole bar takes that board's colour. Phones hide the name and wrap onto two rows. The landing bar is only the name.

### Calendar
Seven columns divided by hairlines. Each entry is a solid pill in its board's colour, clipped to three lines. Finished entries fade to a 24% tint and are struck through. Today's number sits on accent.

### Jello Card (signature)
A glossy, see-through 3D slab with a card printed inside. Drag it and it bends, swings and springs back. It is drawn over the end of the headline, so the letters refract through it. Changing flavour repours the jello and the field together. It loads after the page. Without WebGL 2, or if graphics fail, the real headline and a flat tilted card stand in. It runs only while moving and on screen.

### Playable Board (signature)
Three landing-page lists driven by the app's own drag code, with nothing saved.

### Import Drop (signature)
On the landing page, a Trello export file falls, squashes flat and bursts into a finished board. Each promise beside it lights up as its part lands. It plays once when well on screen; a button replays it. Without script or with reduced motion the finished board is simply there.

### Welcome Board (signature)
The first page of a new install drops in a small three-list board, piece by piece. Every piece wobbles when touched.

### Settings
One 560px column of panels, 20px apart, each with 24px padding. Help sits under its field in muted 0.9375rem text.

## Do's and Don'ts

### Do:
- **Do** put on-tint (#0c1c16) on every full-strength pastel, in both themes.
- **Do** set colour through a `tint-<name>` class and derive paler or darker areas from `--tint`.
- **Do** pair every colour cue with words or a mark.
- **Do** use `--spring` and `--spring-time` for interface movement, and the shared code in `motion.js` for anything carried.
- **Do** give every movement a still version for reduced motion.
- **Do** keep text contrast at 4.5:1 or better.
- **Do** define both light and dark values for a new app colour.

### Don't:
- **Don't** flood neutral app pages with pastel. Whole-region colour belongs to a board's own page and the landing page.
- **Don't** use the jello flavours outside the jello card and its swatches.
- **Don't** put weight 900 in the signed-in app; it loads 700 only.
- **Don't** put a shadow on a card at rest.
- **Don't** let a wobble delay the pointer. Position tracks exactly; only shape lags.
- **Don't** make the landing page depend on 3D. The headline and Get the code button are real page content.
