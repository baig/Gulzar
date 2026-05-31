# Contributing to Gulzar

Thank you for your interest in contributing to Gulzar! This document explains how to set up your environment, understand the font's architecture, and contribute fixes or new glyphs/ligatures.

## Table of Contents

- [Getting Started](#getting-started)
- [Repository Structure](#repository-structure)
- [Understanding the Shaping Pipeline](#understanding-the-shaping-pipeline)
- [Adding New Glyphs](#adding-new-glyphs)
- [Adding Ligatures](#adding-ligatures)
- [Fixing Dot Collisions](#fixing-dot-collisions)
- [Adding Language Support](#adding-language-support)
- [Testing](#testing)
- [Submitting Changes](#submitting-changes)
- [Common Issue Categories](#common-issue-categories)

---

## Getting Started

### Prerequisites

- Python 3.8+
- [Glyphs](https://glyphsapp.com/) font editor (for editing outlines)
- A virtual environment manager (the Makefile creates one automatically)
- `hb-subset` (from HarfBuzz) for release builds

### Setup

```bash
# Clone the repository
git clone https://github.com/googlefonts/Gulzar.git
cd Gulzar

# Install dependencies (creates a venv automatically)
make venv
```

The `requirements.txt` includes:
- `fontmake` — font compilation
- `glyphsLib` — parsing Glyphs sources
- `uharfbuzz` — shaping engine bindings
- `fontbakery` — quality assurance
- `karakul` — Nastaliq tooling plugins
- `kurbopy` — path manipulation
- `gftools` — Google Fonts tooling

### Building the Font

```bash
# Debug build (includes Debg table for lookup debugging)
make

# Release build (stripped, hinted, versioned)
make release
```

> **Important:** Do NOT export from Glyphs directly. The font relies on the FEZ shaping pipeline which is compiled externally via the Makefile.

Output: `fonts/ttf/Gulzar-Regular.ttf`

---

## Repository Structure

```
sources/
  Gulzar.glyphs              # Primary glyph source (outlines, anchors, metrics)
  build/
    featurenames.fea          # Feature name strings
    fez/                      # FEZ shaping rules (compiled to .fea)
      shared.fez              # Shared class definitions
      languages.fez           # Language-specific substitutions
      decomposition.fez       # Unicode → decomposed rasm + nukta
      connections.fez         # Glyph variant selection (contextual forms)
      bariye-drop.fez         # Bari ye dot handling
      bariye-drop2.fez        # Bari ye collision avoidance
      anchor-attachment.fez   # Mark attachment & dot collision avoidance
      kerning.fez             # Nastaliq kerning
      latin-kerning.fez       # Latin kerning
      post-mkmk-repositioning.fez  # Special-case repositioning
      bariye-overhang.fez     # Bari ye spacing adjustments
    fea/                      # Compiled .fea output (generated, do not edit)
qa/
  shaping_tests/              # Test-driven shaping expectations
    collisions.json           # Collision detection patterns
    issues.json               # Regression tests for fixed issues
    bari-ye.json              # Bari ye specific tests
    basic-regression.json     # General regression tests
scripts/
  add-utility-glyphs.py      # Adds .one/.two collision-avoidance glyphs
  dump-glyphs-rules.py       # Exports connection rules to CSV
  find-notdefs.py            # Finds unmapped characters
```

---

## Understanding the Shaping Pipeline

Gulzar uses the [FEZ language](https://fez.readthedocs.io/en/latest/) — a programmable alternative to Adobe's OpenType feature language. The shaping process runs in this order:

1. **Decomposition** (`decomposition.fez`) — Splits encoded characters into rasm (skeleton) + nukta (dots/marks). Example: `beh-ar` → `BEu1 sdb`
2. **Positional forms** — Applies `init`/`medi`/`fina` features
3. **Connections** (`connections.fez`) — Selects correct glyph variant based on neighbors
4. **Bari ye handling** (`bariye-drop.fez`, `bariye-drop2.fez`) — Manages dots under bari ye tails
5. **Anchor attachment** (`anchor-attachment.fez`) — Mark positioning and dot collision avoidance
6. **Kerning** (`kerning.fez`, `latin-kerning.fez`) — Spacing adjustments
7. **Post-mkmk repositioning** (`post-mkmk-repositioning.fez`) — Final special-case fixes
8. **Bari ye overhang** (`bariye-overhang.fez`) — Extra space for short bari ye sequences

---

## Adding New Glyphs

### Glyph Naming Convention

Gulzar follows the Linotype Qalmi naming scheme:

```
[LETTER][form][variant]
```

- **LETTER**: Uppercase letter name — `BE`, `JIM`, `SIN`, `LAM`, `KAF`, etc.
- **form**: Position indicator — `i` (initial), `m` (medial), `f` (final), `u` (isolated)
- **variant**: Numeric index — `1`, `2`, `3`, etc.

Examples: `LAMi1` through `LAMi16`, `BEm3`, `JIMf2`

Nukta glyphs use Qalmi notation:
- `sdb` — single dot below
- `sda` — single dot above
- `dda` — double dot above
- `ddb` — double dot below
- `tda` — triple dot above
- `tdb` — triple dot below
- `toeda` — ṭoē (inverted v-shaped mark)

### Step-by-Step: Adding a New Glyph

1. **Design the glyph in Glyphs:**
   - Open `sources/Gulzar.glyphs`
   - Create the rasm glyph (without dots) following the naming convention
   - Design all positional forms needed (initial, medial, final, isolated)
   - Add entry/exit anchors for cursive attachment
   - Add mark anchors (`top`, `bottom`) for nukta placement

2. **Create glyph variants:**
   - Determine how many contextual variants are needed
   - Name them sequentially: e.g., `NEWi1`, `NEWi2`, `NEWi3`...
   - Each variant represents a different connection shape based on neighbors

3. **Set up connections:**
   - Use the [Nastaliq Connection Editor](https://github.com/simoncozens/GlyphsScripts/blob/master/Nastaliq%20Connection%20Editor.py) Glyphs script
   - For each preceding glyph, specify which variant of your new glyph to use
   - This data is stored in the `.glyphs` file and exported to `sources/build/rules.csv`

4. **Add decomposition rules:**
   - Edit `sources/build/fez/decomposition.fez`
   - Add a `Substitute` rule in the `ccmp1` routine:
     ```
     Substitute newchar-ar -> NEWu1 sdb;
     ```
   - This maps the Unicode character to the isolated rasm + appropriate nukta(s)

5. **Update shared classes:**
   - Edit `sources/build/fez/shared.fez`
   - Add the new glyph to the appropriate class definitions:
     - `@medis`, `@inits`, `@finas`, `@isols` (auto-matched by regex)
     - Shape-based classes like `@dal_like`, `@vao_like`, `@kaf_like` if applicable
     - `@behs` if the glyph carries nuktas below the rasm
     - `@bariye` if relevant to bari ye handling

6. **Add utility glyphs:**
   - The script `scripts/add-utility-glyphs.py` auto-generates `.one` and `.two` variants for collision avoidance
   - Verify it handles your new nukta patterns

7. **Add Unicode mapping:**
   - Map the encoded glyph (e.g., `newchar-ar`) to the appropriate Unicode codepoint
   - The decomposition rule will immediately replace it with rasm + nukta

8. **Build and test:**
   ```bash
   make
   make test-shaping
   ```

### Adding Dot Variants for Existing Letters

If a letter exists but needs additional dot patterns (e.g., adding ڃ as a jeem-family letter):

1. The rasm glyph already exists (e.g., `JIMi1`...`JIMf1`...)
2. Add a decomposition rule mapping the new character to existing rasm + new nukta pattern:
   ```
   Substitute nyeh-ar -> JIMu1 ddvb;
   ```
3. Ensure the nukta glyph exists (create it if not)
4. Collision-avoidance variants (`.one`, `.two`, `.yb`) will be generated automatically

---

## Adding Ligatures

### Mark Ligatures (Combining Mark Sequences)

Mark ligatures combine multiple marks into a single precomposed glyph for better rendering:

1. Edit `sources/build/fez/decomposition.fez`
2. Add to the `MarkLigatures` routine:
   ```
   Substitute MARK_A MARK_B -> MARK_AB;
   ```
3. Design the combined glyph in `Gulzar.glyphs`

Example from the font:
```
Substitute SHADDA DAMMA -> SHADDA_DAMMA;
Substitute HAMZA_ABOVE DAMMA -> HAMZA_DAMMA;
```

### Contextual Ligatures (Rasm Connections)

Nastaliq doesn't use traditional ligatures in the Arabic typesetting sense. Instead, smooth connections between letters are achieved through **glyph variant selection**:

1. The connection system selects the best-fitting variant of each glyph based on its neighbors
2. This is handled by `connections.fez` reading from the connection rules CSV
3. To add a new connection pattern:
   - Design the new variant in Glyphs (e.g., `LAMi17` for a new lam-initial form)
   - Open the Nastaliq Connection Editor
   - Specify which preceding glyphs should trigger this new variant
   - Rebuild the font

### Special Ligatures (e.g., Allah Ligature)

For specialized Unicode ligatures:

1. Add the encoded glyph with the appropriate Unicode mapping in `Gulzar.glyphs`
2. Add decomposition/substitution rules in `decomposition.fez`
3. If the ligature has unique positioning needs, add rules in `post-mkmk-repositioning.fez`

---

## Fixing Dot Collisions

This is the most common type of contribution. When dots collide with adjacent glyphs:

1. **Document the collision:**
   - Add the colliding sequence to `qa/shaping_tests/collisions.json`
   - Example: `{"input": "وبج"}`

2. **Build a debug font:**
   ```bash
   make  # Debug build is the default
   ```

3. **Identify the height context:**
   - Open [Crowbar](http://www.corvelsoftware.co.uk/crowbar/) with the debug font
   - Paste the minimal colliding string
   - Look for lookup names like `At_600_800_AtHeight600sub` — this tells you the height range

4. **Edit the collision-avoidance rules:**
   - Open `sources/build/fez/anchor-attachment.fez`
   - Find the height-specific lookup (e.g., `AtHeight600sub` / `AtHeight600pos`)
   - Add a Chain rule calling the appropriate mitigation:

   **Substitution mitigations (`sub` lookups):**
   - `DropOne` — move dot down one position
   - `DropTwo` — move dot down two positions

   **Positioning mitigations (`pos` lookups):**
   - `OpenSmallSpaceBeforeKern` — add small horizontal space
   - `OpenSpaceBeforeKern` — add larger horizontal space
   - `Tighten` — bring final glyph closer to initial
   - `DropATinyBitMore` — small additional downward shift
   - `DropALotMore` — large additional downward shift
   - `Raise` — shift dots upward
   - `DoNothing` / `DoNothingPos` — ignore rules for exceptions

5. **Write general rules:**
   - Use shape-based classes (e.g., `@dal_like`, `@kaf_like`) rather than specific glyphs
   - Check existing similar sequences for patterns
   - Use `DoNothing`/`DoNothingPos` to create exceptions where needed

6. **Test thoroughly:**
   ```bash
   make
   make test-shaping
   ```
   This catches unintended interactions with other sequences.

---

## Adding Language Support

Gulzar supports multiple languages using the Arabic script. To add support for a new language:

1. **Identify required characters:**
   - Run `python3 scripts/find-notdefs.py` to see which codepoints are unmapped
   - Cross-reference with the target language's character repertoire

2. **Add missing glyphs** (see [Adding New Glyphs](#adding-new-glyphs))

3. **Add language-specific substitutions:**
   - Edit `sources/build/fez/languages.fez`
   - Add language-tagged rules for any contextual differences

4. **Add shaping tests:**
   - Add test strings in `qa/shaping_tests/` covering the new characters
   - Include both common words and edge cases

Currently supported: Urdu, Arabic (partial), Turkish (Arabic script), Sindhi (partial), Balochi

Languages with open requests: Kashmiri (#94), Burushaski (#111)

---

## Testing

### Shaping Tests

```bash
# Run collision detection and shaping regression tests
make test-shaping
```

Results appear in `qa/shaping_tests/report.html`.

### Adding a Shaping Test

Edit the appropriate JSON file in `qa/shaping_tests/`:

**For collision tests** (`collisions.json`):
```json
{
    "input": "colliding text here"
}
```

**For regression tests** (`issues.json`):
```json
{
    "input": "ینٹر",
    "expectation": "REf3=3+509|toeda=2@-316,478+0|...",
    "note": "Issue #51"
}
```

To capture the expected shaping output, use `hb-shape`:
```bash
hb-shape fonts/ttf/Gulzar-Regular.ttf "your text"
```

### Full QA Check

```bash
# Google Fonts fontbakery checks
make test
```

### Proofing

```bash
# Generate comparison PDF
make proof
```

---

## Submitting Changes

### Workflow

1. Fork the repository
2. Create a feature branch: `git checkout -b fix/issue-NUMBER`
3. Make your changes
4. Build and test:
   ```bash
   make
   make test-shaping
   ```
5. Commit with a descriptive message referencing the issue:
   ```
   Fix dot collision in وبج (fixes #87)
   ```
6. Open a Pull Request against `main`

### PR Guidelines

- **One issue per PR** where practical (collision fixes can be batched if related)
- Include before/after screenshots showing the rendered text
- If adding shaping tests, include the test expectations in the commit
- Run `make test-shaping` and confirm no regressions
- For new glyphs, include sample words demonstrating all positional forms

### Commit Message Format

```
[Category] Brief description (fixes #N)

Category options:
- collision: Dot/glyph collision fix
- glyph: New glyph or glyph variant
- ligature: New ligature or mark combination  
- build: Build system fix
- language: Language support addition
- shaping: Shaping rule change
```

---

## Common Issue Categories

The following categories cover most open issues and represent good contribution opportunities:

### Collision Fixes (Most Common)
Issues where dots or glyphs overlap visually. Examples:
- #80, #83, #86–#96, #99, #112–#118

**Skill required:** Understanding of the anchor-attachment system and FEZ Chain rules.

### Missing Characters/Language Support
Issues requesting new Unicode codepoints or language coverage. Examples:
- #84 (ڃ & ڇ for Sindhi), #85 (Sindhi ڪ), #94 (Kashmiri), #111 (Burushaski), #122 (U+066C)

**Skill required:** Glyph design in Glyphs + decomposition rule authoring.

### Glyph Shape/Connection Issues
Issues where glyph shapes need correction or new variants. Examples:
- #92 (connection gaps), #97 (new form for ڭ), #110 (hamza rendering), #128 (هر/هز), #130 (heh shapes)

**Skill required:** Glyphs editor + Nastaliq Connection Editor + understanding of variant selection.

### Build System Issues
Issues with the Makefile or dependency chain. Examples:
- #121, #123–#126

**Skill required:** Python, Make, fontmake toolchain.

### Ligature Issues
- #107 (Allah ligature)

**Skill required:** Understanding of special-case shaping rules.

---

## Resources

- [FEZ Language Documentation](https://fez.readthedocs.io/en/latest/)
- [engineering.md](engineering.md) — Detailed technical documentation of Gulzar's architecture
- [Linotype Qalmi Patent](https://github.com/simoncozens/nastaliq-engineering/blob/master/GB2208556A.pdf) — Naming scheme reference
- [Collidoscope](https://github.com/simoncozens/collidoscope) — Collision detection tool
- [Crowbar](http://www.corvelsoftware.co.uk/crowbar/) — OpenType shaping debugger
- [Nastaliq Connection Editor](https://github.com/simoncozens/GlyphsScripts/blob/master/Nastaliq%20Connection%20Editor.py) — Glyphs plugin for connection rules
- [fontbakery](https://github.com/googlefonts/fontbakery) — Font QA testing
- [Test-Driven OTL Development](https://simoncozens.github.io/tdd-for-otl/) — TDD approach for shaping

## Code of Conduct

Please be respectful and constructive in all interactions. This project follows the [Google Open Source Community Guidelines](https://opensource.google/conduct/).

## License

Contributions are made under the [SIL Open Font License 1.1](OFL.txt).
