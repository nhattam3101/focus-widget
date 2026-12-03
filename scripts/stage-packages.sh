#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 1 ]]; then
    printf 'Usage: %s OUTPUT_DIRECTORY\n' "$0" >&2
    exit 2
fi
project="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
mkdir -p -- "$1"
output="$(cd -- "$1" && pwd)"
cmake -S "$project" -B "$output/build" -DCMAKE_BUILD_TYPE=Release
cmake --build "$output/build" --parallel 4
cmake --install "$output/build" --prefix "$output/module"

for package in plasmoid calendar-plasmoid; do
    mkdir -p "$output/$package"
    cp -a "$project/$package/." "$output/$package/"
    cp -a "$output/module/FocusPlanner" "$output/$package/contents/ui/"
    cp -a "$project/assets/seasons" "$output/$package/contents/images/"
done

# The original Focus Tasks components also supply the Calendar design system.
for component in Theme.qml Glyph.qml UiButton.qml UiMenu.qml UiMenuItem.qml TaskEditor.qml ScheduleEditor.qml Tasks.js CalendarDates.js CategorySelector.qml CategoryEditor.qml WheelTimePicker.qml PlannerDatePicker.qml Seasons.js SeasonalDecoration.qml SeasonalHeader.qml SeasonalMotif.qml EventCardSurface.qml PosterEditor.qml Posters.js UiDropdown.qml PlannerDateDialog.qml AppearanceSettings.qml; do
    cp "$project/plasmoid/contents/ui/$component" "$output/calendar-plasmoid/contents/ui/"
done
