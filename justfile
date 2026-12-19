alias b := build
alias bn := build-nightly
alias i := install
alias u := uninstall
alias c := clean
alias r := run
alias rb := run-bare
alias d := develop
alias dt := develop-themes
alias f := format
alias l := lint
alias t := test

# VARIABLES ----------------------------------------------------------------------------------------

PKGNAME := env("PKGNAME", "rofi-games")
PKGDIR := env("PKGDIR", "")
LIB_NAME := "librofi_games.so"
PLUGIN_NAME := "games.so"
THEMES_DIR := "/usr/share/rofi/themes"
LICENSES_DIR := "/usr/share/licenses/" + PKGNAME
PLUGINS_DIR := `pkg-config --variable pluginsdir rofi || if test -d "/usr/lib64"; then echo "/usr/lib64/rofi"; else echo "/usr/lib/rofi"; fi`
PLUGIN_PATH := join(PLUGINS_DIR, PLUGIN_NAME)

# Set rust flags if running a version of `rofi` with changes newer than the base `1.7.5`
# See https://github.com/SabrinaJewson/rofi-mode.rs/issues/8#event-11112343153
# Examples of version outputs
#     rofi: Version: 1.7.5
#     rofi(wayland): Version: 1.7.5+wayland2
#     rofi-git: Version: 1.7.5-187-gb43a82f8 (makepkg)
#     rofi-lbonn-wayland-git: Version: 1.7.5+wayland2-154-g36621af0 (makepkg)

RUSTFLAGS := if `rofi -version` =~ '^Version: 1\.7\.5(?:\+wayland2)?$' { "" } else { "--cfg rofi_next" }

# COMMANDS -----------------------------------------------------------------------------------------

# List commands
default:
    just --list

# Build
build:
    RUSTFLAGS="{{ RUSTFLAGS }}" cargo build --release --lib

build-nightly:
    RUSTFLAGS="{{ RUSTFLAGS }}" cargo +nightly build -Z build-std=std,panic_abort -Z build-std-features="optimize_for_size" --release --lib

# Build + install
install: build
    # Plugin
    sudo install -DT "target/release/{{ LIB_NAME }}" "{{ clean(PKGDIR + "/" + PLUGIN_PATH) }}"

    # Themes
    sudo install -m=0644 -Dt "{{ PKGDIR }}{{ THEMES_DIR }}" themes/games-default.rasi
    sudo install -m=0644 -Dt "{{ PKGDIR }}{{ THEMES_DIR }}" themes/games-smaller.rasi

    # License
    sudo install -Dt "{{ PKGDIR }}{{ LICENSES_DIR }}" LICENSE

# Uninstall
uninstall:
    rm {{ PLUGIN_PATH }}
    rm {{ THEMES_DIR }}/games-default.rasi
    rm {{ THEMES_DIR }}/games-smaller.rasi
    rm -rf {{ LICENSES_DIR }}

# Clean
clean:
    cargo clean --verbose

# Run with specific theme
run THEME=("games-default"):
    RUST_LOG=debug rofi -modi games -show games -theme {{ THEME }}

# Run with no theme
run-bare:
    RUST_LOG=debug rofi -modi games -show games -show-icons

# Rebuild and replace plugin file whenever a `.rs` file is updated
develop:
    fd --extension rs | entr -s 'RUSTFLAGS="{{ RUSTFLAGS }}" cargo build --lib && sudo cp --force target/debug/{{ LIB_NAME }} {{ PLUGIN_PATH }}'

# Replace theme files whenever a `.rasi` file is updated
develop-themes:
    fd --extension rasi | entr -s 'sudo cp --force themes/*.rasi {{ THEMES_DIR }}'

# Cargo check
check:
    cargo check

# Format
format:
    cargo +nightly fmt

# Lint
lint:
    cargo clippy --all -- -D warnings 

# Cargo deny
deny:
    cargo deny check

# Cargo msrv
msrv:
    cargo msrv verify

# Test and other checks
test: check lint format deny msrv
    cargo test
