# GymFlow Design System
## Monolith Athletic — Architectural Minimalism

---

## 1. Creative North Star: The Digital Gallery
GymFlow rejects the cluttered "gamified" app aesthetic. Every metric, schedule, and profile is treated as curated art in a high-end architectural gallery. Intentional asymmetry, extreme whitespace, and editorial typography define the experience.

---

## 2. Color Tokens

| Token | Value | Usage |
|---|---|---|
| `surface` | `#FFFFFF` | Primary canvas |
| `primary` | `#000000` | Headers, CTAs, active states |
| `secondary` | `#404040` | Secondary info |
| `onSurface` | `#000000` | Body text |
| `onSurfaceVariant` | `#525252` | Captions, secondary text |
| `outline` | `#737373` | Ghost borders |
| `outlineVariant` | `#E5E5E5` | Ghost borders (subtle) |
| `surfaceContainerLowest` | `#FFFFFF` | Card surfaces |
| `surfaceContainerLow` | `#FAFAFA` | App background |
| `surfaceContainer` | `#F5F5F5` | Section backgrounds |
| `surfaceContainerHigh` | `#E8E8E8` | Hover states |
| `surfaceContainerHighest` | `#E5E5E5` | Highest elevation |
| `error` | `#BA1A1A` | Errors (use sparingly) |

### Heatmap Intensity Scale (Grayscale)
- None: `transparent` with `#E5E5E5` border
- Low: `#E5E5E5` (neutral-200)
- Medium: `#A3A3A3` (neutral-400)
- High: `#000000` (black)

---

## 3. Typography

| Role | Font | Weight | Size | Special |
|---|---|---|---|---|
| Display | Manrope | 900 | 48–72sp | letter-spacing: -0.02 |
| Headline | Manrope | 800 | 28–40sp | UPPERCASE, letter-spacing: -0.02 |
| Title | Manrope | 700 | 20–24sp | |
| Body | Inter | 500 | 14–16sp | |
| Label | Inter | 700 | 10–12sp | UPPERCASE, letter-spacing: +0.1 |
| Caption | Inter | 600 | 10sp | UPPERCASE, letter-spacing: +0.2 |

---

## 4. Elevation & Shape

### Border Radius
- **ALL components: 0px** (sharp, architectural edges)
- Exception: Full circle for avatar photo containers only

### Shadow / Depth
- No drop shadows. Depth via **tonal layering** (background color shifts).
- Floating FABs: `Colors.black.withOpacity(0.04)` blur 32px

### Ghost Borders
- `outlineVariant.withOpacity(0.15)` — felt, not seen
- Hard borders: `1px solid #000000` for bento cards and section dividers

---

## 5. Components

### Buttons
- **Primary**: `bg-black`, white text, 0px radius, uppercase tracking-widest
- **Secondary (Ghost)**: `border-black`, black text, transparent bg
- **Tertiary**: text-only with underline on press

### Input Fields
- Sharp border `1px solid black`
- No rounded corners
- Label: 10px UPPERCASE tracking-widest
- Placeholder: `black.withOpacity(0.30)`

### Cards (Bento Grid)
- `1px solid #000000` border
- White (`#FFFFFF`) background on `#F9F9F9` page
- Stats: `display-sm` top-left, intentional whitespace bottom-right

### Bottom Navigation
- `bg-white`, `border-t: 1px solid black`
- Active: `#000000` icon + label + bottom border indicator
- Inactive: `#A3A3A3`

### Status Badges
- Active: `bg-black`, white text
- Expired: `border-black`, black text, transparent bg

### Attendance Heatmap
- GitHub-style grid, 7 rows × 52 cols
- Monochrome intensity: none → `#E5E5E5` → `#A3A3A3` → `#000000`

---

## 6. Spacing Scale

| Token | Value |
|---|---|
| xs | 4dp |
| sm | 8dp |
| md | 16dp |
| lg | 24dp |
| xl | 32dp |
| xxl | 48dp |
| display | 56–88dp (top margins) |

---

## 7. Animation
- Fade + Slide Up: 200ms, ease-out
- Page transitions: slide from right
- Loading bar: shimmer sweeping left-to-right on black line

---

## 8. Do's & Don'ts

### Do:
- Embrace whitespace — use 48dp–88dp top margins
- Uppercase labels with +0.1em letter-spacing
- Bento-grid stats layouts
- Tonal layering for depth

### Don't:
- No colored gradients (gym reds, blues, purples)
- No rounded corners beyond full circles
- No heavy drop shadows
- No crowded layouts
