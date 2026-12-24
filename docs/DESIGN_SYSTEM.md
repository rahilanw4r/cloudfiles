# CloudFiles Design System

Minimal, calm, content-first Material 3 design system tailored for a privacy-focused Android file vault.

## Principles

- **Content first:** Files, folders, and thumbnails lead the screen; chrome recedes.
- **Restraint:** Prefer neutral surfaces, subtle hairline dividers, clear spacing, and strong typography over nested cards, heavy blurs, or decorative gradients.
- **Honest privacy:** Security states reflect verified runtime facts—never marketing badges or exaggerated claims.
- **Accessibility:** WCAG AA contrast (`>= 4.5:1`) in light and dark themes, tabular figures for sizes/progress/counts, dynamic font scaling up to 200%, and `MediaQuery.disableAnimations` support.

## Color System (`app/lib/ui/tokens.dart`)

### Light
- Canvas (`background`): `#F6F7F8`
- Inset (`surface`): `#ECEFF2`
- Raised (`surfaceRaised`): `#FFFFFF`
- Border (`hairline`): `#DEE3E8`
- Primary text: `#14181D`, Secondary text: `#4B5560`
- Accent (calm teal): `#0B6B7A`, Soft: `#D8EDF0`, On-accent: `#FFFFFF`
- Semantic: Success `#0E6A49`, Warning `#8F4700`, Danger `#B3261E`

### Dark
- Canvas (`background`): `#0D0F12` (deep charcoal, deliberately tuned for readability)
- Inset (`surface`): `#14171B`
- Raised (`surfaceRaised`): `#1B1F24`
- Border (`hairline`): `#282E36`
- Primary text: `#F1F4F7`, Secondary text: `#9EAAB6`
- Accent (restrained cyan-teal): `#64CDDC`, Soft: `#152E34`, On-accent: `#05272E`
- Semantic: Success `#56D196`, Warning `#F2B84B`, Danger `#FF7B76`

### Dynamic Color
Android 12+ wallpaper seed colors remain supported and toggleable in Settings > Appearance, with deterministic HSL contrast clamping so every text/surface pair stays WCAG AA compliant.

## Typography (`CloudFilesSans`)

Bundled static **Plus Jakarta Sans** (`400`, `500`, `600`, `700`) with `Noto Sans Devanagari` fallback. Sizes, byte counts, percentages, and transfer progress use `cloudfilesTabularStyle` (`FontFeature.tabularFigures()`).

## Spacing & Radii

4-point spacing grid: `4, 8, 12, 16, 20, 24, 32, 48`. Radii: `small=12`, `tile=12`, `gridTile=10`, `medium=18`, `large=26`, `dialog=28`, `sheet=28`, `nav=32`, `full=999`.

## Navigation

- Three primary destinations: **Library**, **Recent**, **Settings**.
- Prominent **Search** action on the navigation shell and Library header.
- **Transfers** accessible one tap from the top bar or active progress pill without taking a permanent bottom navigation seat.
- Responsive `NavigationRail` at width `>= 720dp`.
