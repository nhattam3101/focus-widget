#!/usr/bin/env bash
set -euo pipefail
umask 077

project="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
qt_bin="$(qtpaths6 --query QT_INSTALL_BINS)"
work="$(mktemp -d "${TMPDIR:-/tmp}/focus-planner-tests.XXXXXXXX")"
trap 'rm -rf -- "$work"' EXIT
stage="$work/stage"
"$project/scripts/stage-packages.sh" "$stage"
cp -a "$project/tests" "$stage/"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
"$qt_bin/qmllint" "$stage"/{plasmoid,calendar-plasmoid}/contents/ui/*.qml

for scale in 1 1.25 1.5 2; do
    printf '\nQt Quick Test at scale %s\n' "$scale"
    for suite in focus calendar seasonal; do
        QT_SCALE_FACTOR="$scale" XDG_DATA_HOME="$work/ui-$scale" XDG_CONFIG_HOME="$work/ui-config" \
            "$qt_bin/qmltestrunner" -import "$stage/module" -input "$stage/tests/tst_$suite.qml"
    done
done

storage() {
    local profile="$1" test="$2"
    XDG_DATA_HOME="$work/$profile/data" XDG_CONFIG_HOME="$work/$profile/config" \
        "$qt_bin/qmltestrunner" -import "$stage/module" -input "$stage/tests/tst_storage.qml" "Storage::test_$test"
}

mkdir -p "$work/migration/config"
legacy="$work/migration/config/plasma-org.kde.plasma.desktop-appletsrc"
cat > "$legacy" <<'KCONFIG'
[Containments][11][Applets][2]
plugin=io.github.nhattam3101.focustasks
[Containments][11][Applets][2][Configuration][General]
tasksJson=[{"id":"legacy-1","title":"Kế hoạch tuần","description":"Dòng một\\nDòng hai","category":"Study","priority":"High","status":"Done","dueDate":"2028-02-29"}]
themeMode=dark
[Containments][21][Applets][3]
plugin=io.github.nhattam3101.focustasks
[Containments][21][Applets][3][Configuration][General]
tasksJson=[{"id":"legacy-1","title":"Kế hoạch tuần","description":"Dòng một\\nDòng hai","category":"Study","priority":"High","status":"Done","dueDate":"2028-02-29"},{"id":"legacy-2","title":"In progress","category":"Work","priority":"Low","status":"In Progress","dueDate":""}]
KCONFIG

storage migration fixture
cmp "$legacy" "$work/migration/data/focus-planner/legacy-appletsrc.backup"
# Change the original after the first launch. The new store is authoritative on restart.
printf '\n[Containments][22][Applets][8]\nplugin=io.github.nhattam3101.focustasks\n[Containments][22][Applets][8][Configuration][General]\ntasksJson={invalid\n' >> "$legacy"
storage migration fixture
mkdir -p "$work/invalid-legacy/config"
cp "$legacy" "$work/invalid-legacy/config/plasma-org.kde.plasma.desktop-appletsrc"
storage invalid-legacy invalid
test ! -e "$work/invalid-legacy/data/focus-planner/planner.json"

if [[ -n "${FOCUS_PLANNER_EMPTY_LEGACY_COPY:-}" ]]; then
    mkdir -p "$work/legacy-copy/config"
    cp "$FOCUS_PLANNER_EMPTY_LEGACY_COPY" "$work/legacy-copy/config/plasma-org.kde.plasma.desktop-appletsrc"
    storage legacy-copy empty
    cmp "$FOCUS_PLANNER_EMPTY_LEGACY_COPY" "$work/legacy-copy/data/focus-planner/legacy-appletsrc.backup"
fi

mkdir -p "$work/late/data/focus-planner" "$work/late/config"
late_store="$work/late/data/focus-planner"
late_config="$work/late/config/plasma-org.kde.plasma.desktop-appletsrc"
cat > "$late_store/legacy-appletsrc.backup" <<'KCONFIG'
[Containments][1][Applets][2]
plugin=io.github.nhattam3101.focustasks
[Containments][1][Applets][2][Configuration][General]
tasksJson=[{"id":"deleted","title":"Intentionally deleted","category":"Personal","status":"To Do","priority":"Medium","dueDate":""},{"id":"shared","title":"Old title","category":"Work","status":"To Do","priority":"Medium","dueDate":""}]
KCONFIG
sed '/^tasksJson=/s/]$/,{"id":"late","title":"Late writer","category":"Personal","status":"To Do","priority":"Medium","dueDate":""}]/' \
    "$late_store/legacy-appletsrc.backup" > "$late_config"
cat > "$late_store/planner.json" <<'JSON'
{"schemaVersion":1,"tasks":[{"id":"shared","title":"Newer shared title","category":"Workshop","status":"Done","priority":"High","dueDate":"2028-02-29","sortOrder":0}],"schedules":[{"id":"unchanged","taskId":"shared","isAllDay":true,"startDateTime":"2028-02-29","endDateTime":"2028-03-01"}]}
JSON
storage late lateLegacy
storage late lateLegacy
test -s "$late_store/planner.schema1.backup"
storage late writeCategory
storage late readCategory

mkdir -p "$work/seasonal/data/focus-planner" "$work/seasonal/config"
cat > "$work/seasonal/data/focus-planner/planner.json" <<'JSON'
{"schemaVersion":2,"tasks":[],"schedules":[],"categories":[{"id":"daily","name":"Daily","color":"#D99A23","icon":"sun"}]}
JSON
cat > "$work/seasonal/config/plasma-org.kde.plasma.desktop-appletsrc" <<'KCONFIG'
[Containments][50][Applets][24]
plugin=io.github.nhattam3101.focustasks
[Containments][50][Applets][25]
plugin=io.github.nhattam3101.weeklycalendar
KCONFIG
storage seasonal saveAppearance
storage seasonal loadAppearance

storage concurrent empty
storage concurrent watchWriters & reader=$!
storage concurrent writer & first=$!
storage concurrent writer & second=$!
wait "$first"
wait "$second"
wait "$reader"
storage concurrent readWriters
snapshot="$work/concurrent/data/focus-planner"
printf '{corrupt' > "$snapshot/planner.json"
storage concurrent invalid
[[ "$(<"$snapshot/planner.json")" == '{corrupt' ]]
cp "$snapshot/planner.previous.json" "$snapshot/restored"
mv "$snapshot/restored" "$snapshot/planner.json"
storage concurrent recoveredWriters
