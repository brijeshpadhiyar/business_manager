# StitchFlow Brand Guidelines

**Version:** 2.3 (Unified Navy & Teal Identity)  
**Product Name:** StitchFlow (`સ્ટિચફ્લો`)  
**Tagline:** *From Fabric to Finished.* (`કાપડથી તૈયાર વસ્ત્ર સુધી.`)

---

## 1. Official Brand Color Palette (Two-Color System)

StitchFlow uses **strictly two brand colors** paired with neutral Slate surfaces:

| Role | Name | Hex | Usage |
| :--- | :--- | :---: | :--- |
| **Primary Brand** | Deep Navy | `#142D4E` | Light primary actions, headers, navigation highlights, needle stroke, brand banners |
| **Secondary Brand** | Stitch Teal | `#159B91` | Secondary accents, active borders, hero gradient secondary stop, thread symbol S, dark secondary highlights |
| **Accessible Light Text Teal** | Deep Teal | `#0B6B63` | Small text & filled secondary buttons on light `#F8FAFC` surfaces (`>= 6.3:1` WCAG AA contrast) |
| **Dark Mode Primary** | Soft Navy | `#7F9CC2` | Primary actions & headings on dark `#09111E` surfaces (`>= 6.3:1` WCAG AA contrast) |
| **Light Canvas / Card** | Slate 50 / White | `#F8FAFC` / `#FFFFFF` | Light backgrounds, cards, forms |
| **Dark Canvas / Surface** | Navy Night | `#09111E` / `#132238` | Dark mode backgrounds, elevated containers |

### Semantic Status Colors (Status Only — Never Decorative)
- **Success / Good Stock:** `#166534` on `#DCFCE7` (Light), `#4ADE80` on `#14532D` (Dark)
- **Warning / Pending:** `#B45309` on `#FEF3C7` (Light), `#FCD34D` on `#78350F` (Dark)
- **Error / Damaged / Expired:** `#B91C1C` on `#FEE2E2` (Light), `#FCA5A5` on `#7F1D1D` (Dark)
- **Info / Advance Credit:** `#0369A1` on `#E0F2FE` (Light), `#7DD3FC` on `#0C4A6E` (Dark)

---

## 2. Logo System (`assets/branding/`)

- **Concept:** Geometric continuous S-shaped thread in `#159B91` crossed by a clean diagonal stitch-needle line in `#142D4E` (white on dark backgrounds) with a precision needle eye.
- **Files:**
  - `assets/branding/logo/stitchflow_symbol.svg` / `.png` (`1024x1024`)
  - `assets/branding/logo/stitchflow_logo.svg` / `.png` (`1024x1024`)
  - `assets/branding/logo/stitchflow_logo_horizontal.svg` / `.png` (`1600x512`)
  - `assets/branding/logo/stitchflow_logo_dark.svg`
  - `assets/branding/logo/stitchflow_logo_monochrome.svg`
  - Platform icons across Android adaptive (`#142D4E` background), iOS (`1024x1024` opaque), Windows `.ico`, Linux `.svg`/`.png`, and Web PWA icons.

---

## 3. Centralized Design Tokens (`lib/core/design_system/`)

- `AppColors` — Navy & Teal ramps, neutral surfaces, semantic tokens, `AppChartPalette`
- `AppTheme` & `AppPresetPalette` — unified `navyTeal` Light & Dark Material 3 themes
- `AppTypography` — `NotoSansGujarati` + platform Latin/numeral pairing
- `AppSpacing`, `AppRadius`, `AppSizing`, `AppDimensions`
- `AppButtonStyles`, `AppInputStyles`, `AppCardStyles`, `AppNavigationStyles`
