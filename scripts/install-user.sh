#!/usr/bin/env bash
set -euo pipefail
umask 077

project="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
state="${XDG_STATE_HOME:-$HOME/.local/state}"
config="${XDG_CONFIG_HOME:-$HOME/.config}"
installed="$data/plasma/plasmoids"
tasks_id=io.github.nhattam3101.focustasks
calendar_id=io.github.nhattam3101.weeklycalendar
export QT_QPA_PLATFORM=offscreen

usage() {
    printf 'Usage: %s [--package-only|--tasks-only|--calendar-only|--staged DIRECTORY|--place|--uninstall tasks|calendar|--rollback BACKUP]\n' "$0" >&2
    exit 2
}

backup_current() {
    local id file backup_root="$state/focus-planner/backups"
    mkdir -p -- "$backup_root"
    backup="$(mktemp -d "$backup_root/install.XXXXXXXX")"
    printf 'Focus Planner backup: %s\n' "$backup"
    mkdir "$backup/packages"
    for id in "$tasks_id" "$calendar_id"; do
        if [[ -d "$installed/$id" ]]; then
            cp -a -- "$installed/$id" "$backup/packages/"
        fi
    done
    if [[ -f "$config/plasma-org.kde.plasma.desktop-appletsrc" ]]; then
        cp -a -- "$config/plasma-org.kde.plasma.desktop-appletsrc" "$backup/"
    fi
    if [[ -d "$data/focus-planner" ]]; then
        mkdir "$backup/data"
        for file in planner.json planner.previous.json planner.schema1.backup planner.schema2.backup legacy-appletsrc.backup legacy-appletsrc.pre14.backup; do
            if [[ -f "$data/focus-planner/$file" ]]; then
                cp -a -- "$data/focus-planner/$file" "$backup/data/"
            fi
        done
    fi
}

# Hold the installed directory aside during reinstalls so KPackage can reinstall
# even the same metadata version. A failed install restores the package in place.
replace_package() {
    local id="$1" source="$2" held
    held="$(mktemp -d "$installed/.focus-planner-replace.XXXXXXXX")" || return 1
    if [[ -d "$installed/$id" ]]; then
        mv -- "$installed/$id" "$held/original" || return 1
    fi
    if ! kpackagetool6 --type Plasma/Applet --install "$source"; then
        if [[ -d "$installed/$id" ]]; then
            mv -- "$installed/$id" "$held/failed" || return 1
        fi
        if [[ -d "$held/original" ]]; then
            mv -- "$held/original" "$installed/$id" || return 1
        fi
        printf 'Package %s could not be installed. Backup: %s\n' "$id" "$backup" >&2
        rm -rf -- "$held"
        return 1
    fi
    rm -rf -- "$held"
}

case "${1:-}" in
    --place)
        [[ $# == 1 ]] || usage
        qdbus=""
        for candidate in qdbus6 qdbus-qt6 "$(qtpaths6 --query QT_INSTALL_BINS)/qdbus"; do
            if command -v "$candidate" >/dev/null; then
                qdbus="$candidate"
                break
            fi
        done
        if [[ -z "$qdbus" ]]; then
            printf 'Use Desktop Edit Mode → Add Widgets to place Weekly Calendar.
' >&2
            exit 1
        fi
        "$qdbus" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
            "$(<"$project/scripts/place-on-desktop.js")"
        exit 0
        ;;
    --uninstall)
        [[ $# == 2 ]] || usage
        case "$2" in
            tasks) id="$tasks_id" ;;
            calendar) id="$calendar_id" ;;
            *) usage ;;
        esac
        if [[ -d "$installed/$id" ]]; then
            backup_current
            kpackagetool6 --type Plasma/Applet --remove "$id"
        fi
        exit 0
        ;;
    --rollback)
        [[ $# == 2 && -d "$2/packages" ]] || usage
        old="$(cd -- "$2" && pwd)"
        backup_current
        mkdir -p -- "$installed"
        for id in "$tasks_id" "$calendar_id"; do
            if [[ -f "$old/packages/$id/metadata.json" ]]; then
                replace_package "$id" "$old/packages/$id"
            elif [[ -d "$installed/$id" ]]; then
                kpackagetool6 --type Plasma/Applet --remove "$id"
            fi
        done
        printf 'Package rollback complete. Sign in again to reload the applets.\n'
        exit 0
        ;;
    ""|--package-only|--tasks-only|--calendar-only)
        (( $# <= 1 )) || usage
        ;;
    --staged)
        [[ $# == 2 && -f "$2/plasmoid/metadata.json" && -f "$2/calendar-plasmoid/metadata.json" ]] || usage
        ;;
    *) usage ;;
esac

if [[ "${1:-}" == --staged ]]; then
    stage="$(cd -- "$2" && pwd)"
else
    stage="$(mktemp -d "${TMPDIR:-/tmp}/focus-planner-packages.XXXXXXXX")"
    trap 'rm -rf -- "$stage"' EXIT
    "$project/scripts/stage-packages.sh" "$stage"
fi
declare -a ids=() sources=()
if [[ "${1:-}" != --calendar-only ]] && ! diff -qr -- "$stage/plasmoid" "$installed/$tasks_id" >/dev/null 2>&1; then
    ids+=("$tasks_id")
    sources+=("$stage/plasmoid")
fi
if [[ "${1:-}" != --tasks-only ]] && ! diff -qr -- "$stage/calendar-plasmoid" "$installed/$calendar_id" >/dev/null 2>&1; then
    ids+=("$calendar_id")
    sources+=("$stage/calendar-plasmoid")
fi

if (( ${#ids[@]} == 0 )); then
    printf 'Selected packages are already up to date.\n'
    exit 0
fi

backup_current
mkdir -p -- "$installed"
applied=()
for index in "${!ids[@]}"; do
    id="${ids[index]}"
    if ! replace_package "$id" "${sources[index]}"; then
        for prior in "${applied[@]}"; do
            if [[ -d "$backup/packages/$prior" ]]; then
                replace_package "$prior" "$backup/packages/$prior"
            else
                kpackagetool6 --type Plasma/Applet --remove "$prior"
            fi
        done
        exit 1
    fi
    applied+=("$id")
done
printf 'Packages installed. Sign in again to reload any previously running Focus Tasks instance, then use Add Widgets.\n'
