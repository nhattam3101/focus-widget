#!/usr/bin/env bash
set -euo pipefail

if (( $# > 1 )) || [[ -n "${1:-}" && "$1" != --package-only ]]; then
    printf 'Usage: %s [--package-only]\n' "$0" >&2
    exit 2
fi

project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
plugin="io.github.nhattam3101.focustasks"
target="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/$plugin"
operation=--install

if [[ -f "$target/metadata.json" ]]; then
    if diff -qr -- "$project_dir/plasmoid" "$target" >/dev/null; then
        printf 'Focus Tasks is already installed at %s.\n' "$target"
        operation=""
    else
        operation=--upgrade
    fi
fi

if [[ -n "$operation" ]]; then
    QT_QPA_PLATFORM=offscreen kpackagetool6 --type Plasma/Applet "$operation" "$project_dir/plasmoid"
    if [[ ! -f "$target/metadata.json" ]]; then
        printf 'Plasma did not install the widget at %s.\n' "$target" >&2
        exit 1
    fi
fi

if [[ "${1:-}" == --package-only ]]; then
    exit 0
fi

qdbus=""
for candidate in qdbus-qt6 qdbus6 "$(qtpaths6 --query QT_INSTALL_BINS 2>/dev/null || true)/qdbus"; do
    if command -v "$candidate" >/dev/null; then
        qdbus="$candidate"
        break
    fi
done

if [[ -z "$qdbus" ]]; then
    printf 'Qt 6 qdbus is required for Desktop placement.\n' >&2
    exit 1
fi

"$qdbus" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
    "$(<"$project_dir/scripts/place-on-desktop.js")"
