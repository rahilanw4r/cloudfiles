# CloudFiles design system

This is the target. Where code differs (notably the orange accent in
`app/lib/ui/tokens.dart`), change the code toward this.

## Character
A quiet, precise tool. Typography, alignment and spacing do the work.
No gradients, glow, shadows, glass, pills, icon tiles or circles, decorative
illustrations or marketing copy.

## Color
| Token | Dark | Light |
| --- | --- | --- |
| background | #121212 | #F4F4F1 |
| surface | #1E1E1E | #FFFFFF |
| textPrimary | #EDEDE8 | #161616 |
| textSecondary | #9A9A93 | #6B6B66 |
| hairline | #2E2E2B | #DEDED8 |
| accent (primary button) | #E6E6E1 | #161616 |
| onAccent | #161616 | #FFFFFF |
| danger | #FF7B76 | #B3261E |

Monochrome. Red only for errors and destructive actions. Dynamic color off by default.
Active state is shown by weight and fill, not hue. Keep 4.5:1 contrast.

## Type
Plus Jakarta Sans (`CloudFilesSans`), Noto Sans Devanagari fallback.
Screen title 24/600, total size 32/600, row title 16/500, description 13/400,
section heading 13/500 sentence case. Tabular figures for sizes and counts.

## Space and shape
4dp grid (4, 8, 12, 16, 24, 32). Screen margin 16. Groups and sheets 12 radius,
buttons and fields 8. Rows 56, or 68 with a description. Targets 48 minimum.

## Icons
One outline set (`ui/cloudfiles_icons.dart`), 22dp. For navigation, header actions,
file types, selection and chevrons only. No Settings row icons.

## Components
- Header: title at one position on all screens; search and overflow at most.
- Bottom bar: Library, Recent, Settings with labels. Rail at 720dp and wider.
- Add button: bottom right, never covers content (pad lists by 96dp).
- File row: 48dp thumbnail, name with middle ellipsis keeping the extension,
  "size · date", overflow.
- Empty state: one line and at most one action.
- Destructive or plaintext-producing actions always confirm.
- Every screen has loading, empty, error with retry, and offline states.

## Settings order
Separate surface blocks, heading above, 24dp apart, one shared left text edge.
1. Backup: Telegram, Camera folder, Wi-Fi only, Charging only, Resilient mode, Vault check, Transfers
2. Security: App lock, Block screenshots, Recovery phrase, Privacy & encryption
3. Files: Trash, On-device OCR, Files & media access, Export decrypted
4. Appearance: Theme, Dynamic color, Language
5. About: App updates, Where files live, Source code, Privacy Policy, License
Footer: version and the Telegram non-affiliation notice.
One line of description at most; long explanations go behind info or detail screens.

## Copy
Sentence case, plain words, verbs on buttons. State only verified facts.

## Motion
150-200ms fades, subtle page transition, honor reduced motion.

## Review before shipping UI
Dark and light, empty and full, long filenames, 320dp width, 200% text, Hindi.
