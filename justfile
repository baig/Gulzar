set shell := ["bash", "-cu"]

original_glyphs_file := "sources/Gulzar.glyphs"
glyphs_file := "sources/build/Gulzar.glyphs"
final_font := "fonts/ttf/Gulzar-Regular.ttf"
optimization_level := "-O0"
python := "python3"
release_arg := ""

export FONTTOOLS_LOOKUP_DEBUGGING := "1"
export PYTHONPATH := "."
export FONTTOOLS_GPOS_COMPACT_MODE := "9"

fea_files := "sources/build/fea/languagesystem.fea sources/build/featurenames.fea sources/build/fea/decomposition.fea sources/build/fea/connections.fea sources/build/fea/bariye-drop.fea sources/build/fea/bariye-drop2.fea sources/build/fea/anchor-attachment.fea sources/build/fea/kerning.fea sources/build/fea/latin-kerning.fea sources/build/fea/post-mkmk-repositioning.fea sources/build/fea/bariye-overhang.fea"

# Default recipe: build the font (debug)
build: venv _glyphs _features
    . venv/bin/activate; fontmake -f --master-dir . -g {{glyphs_file}} --filter DecomposeTransformedComponentsFilter --no-production-names -o ttf --output-path {{final_font}}
    . venv/bin/activate; {{python}} -m fontTools.feaLib -o {{final_font}} -v -v sources/build/features.fea {{final_font}}

# Create/update the virtual environment
venv:
    test -d venv || python3 -m venv venv
    . venv/bin/activate; pip install -Ur requirements.txt

# Build release version of the font
release: build
    hb-subset --unicodes='*' --name-IDs='*' {{final_font}} --layout-features="*" -o {{final_font}}
    . venv/bin/activate; ttfautohint {{final_font}} {{final_font}}.autohint
    . venv/bin/activate; gftools-fix-font.py --include-source-fixes -o {{final_font}} {{final_font}}.autohint
    . venv/bin/activate; font-v write --sha1 {{release_arg}} {{final_font}}

# Replace features in an existing font
replace: venv _features
    . venv/bin/activate; fonttools feaLib -o {{final_font}} -v -v sources/build/features.fea {{final_font}}

# Concatenate all .fea files into the combined features file
_features: _fea-languagesystem _fea-decomposition _fea-connections _fea-bariye-drop _fea-bariye-drop2 _fea-anchor-attachment _fea-kerning _fea-latin-kerning _fea-post-mkmk-repositioning _fea-bariye-overhang
    cat {{fea_files}} > sources/build/features.fea

# Process the Glyphs source with utility glyphs
_glyphs: venv
    . venv/bin/activate; python3 scripts/add-utility-glyphs.py {{original_glyphs_file}} {{glyphs_file}}

# Export connection rules to CSV
rules-csv: _glyphs
    python3 scripts/dump-glyphs-rules.py {{glyphs_file}}

# Run full fontbakery QA checks
test: build
    . venv/bin/activate; fontbakery check-googlefonts -l WARN --html fontbakery-report.html --ghmarkdown fontbakery-report.md {{final_font}}

# Run shaping tests
test-shaping: build
    . venv/bin/activate; fontbakery check-profile --html report.html --config fontbakery.yml --ghmarkdown report.md fontbakery.profiles.shaping {{final_font}}

# Generate proof PDF
proof: build
    sile qa/proof.sil

# Generate specimen PDF
specimen: build
    cd specimen; sile specimen.sil

# Remove all build artifacts
clean:
    rm -f {{final_font}} sources/build/features.fea sources/build/rules.csv sources/build/fea/*

# --- FEZ compilation recipes ---

_fea-languagesystem: venv _glyphs
    . venv/bin/activate; fez2fea --omit-gdef {{optimization_level}} {{glyphs_file}} sources/build/fez/languages.fez > sources/build/fea/languagesystem.fea

_fea-decomposition: venv _glyphs
    . venv/bin/activate; fez2fea --omit-gdef {{optimization_level}} {{glyphs_file}} sources/build/fez/decomposition.fez > sources/build/fea/decomposition.fea

_fea-connections: venv _glyphs rules-csv
    . venv/bin/activate; fez2fea --omit-gdef {{optimization_level}} {{glyphs_file}} sources/build/fez/connections.fez > sources/build/fea/connections.fea

_fea-anchor-attachment: venv _glyphs
    . venv/bin/activate; fez2fea --omit-gdef {{optimization_level}} {{glyphs_file}} sources/build/fez/anchor-attachment.fez > sources/build/fea/anchor-attachment.fea

_fea-kerning: venv _glyphs
    . venv/bin/activate; fez2fea {{optimization_level}} {{glyphs_file}} sources/build/fez/kerning.fez > sources/build/fea/kerning.fea

_fea-latin-kerning: venv _glyphs
    . venv/bin/activate; fez2fea --omit-gdef {{optimization_level}} {{glyphs_file}} sources/build/fez/latin-kerning.fez > sources/build/fea/latin-kerning.fea

_fea-post-mkmk-repositioning: venv _glyphs
    . venv/bin/activate; fez2fea --omit-gdef {{optimization_level}} {{glyphs_file}} sources/build/fez/post-mkmk-repositioning.fez > sources/build/fea/post-mkmk-repositioning.fea

_fea-bariye-drop: venv _glyphs
    . venv/bin/activate; fez2fea --omit-gdef {{optimization_level}} {{glyphs_file}} sources/build/fez/bariye-drop.fez > sources/build/fea/bariye-drop.fea

_fea-bariye-drop2: venv _glyphs
    . venv/bin/activate; fez2fea --omit-gdef {{optimization_level}} {{glyphs_file}} sources/build/fez/bariye-drop2.fez > sources/build/fea/bariye-drop2.fea

_fea-bariye-overhang: venv _glyphs
    . venv/bin/activate; fez2fea --omit-gdef {{optimization_level}} {{glyphs_file}} sources/build/fez/bariye-overhang.fez > sources/build/fea/bariye-overhang.fea
