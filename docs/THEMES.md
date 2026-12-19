# THEMES — Design system specification
## Theme modes
- Light: warm/neutral surfaces, strong text contrast, restrained borders.
- Dark: purpose-built dark surfaces, not simple colour inversion; preserve contrast and hierarchy.
- System / Light / Dark selection may be offered; persist locally.

## Five accent palettes
The owner must approve exact colour values before final visual implementation. Create five complete semantic palettes, each with light and dark variants. Suggested palette identities (names are placeholders): Ocean, Forest, Plum, Ember, Slate.

Each palette must define primary, on-primary, primary-container, on-primary-container, secondary, tertiary, surface, surface-container, background, on-surface, outline, error and focus roles. Validate text contrast and interactive state contrast.

## Rules
- Accent applies to selected controls, focus, progress and selected navigation; not every surface.
- Emergency Mode uses fixed accessible semantic treatment and must not become unreadable when accent changes.
- Never use colour alone for severity or confirmation.
- Use professional icons with text labels; no emoji icons.
- Consistent typography, spacing, corner radii, elevation, field heights and focus states.
- Support text scaling and screen readers.
- Avoid excessive gradients, glow, blur and motion.
- No non-essential animation in Emergency Mode.
