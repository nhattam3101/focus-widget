.pragma library

const preferences = { mode: "automatic", theme: "default", intensity: "standard", greeting: true, animations: false }
const appearanceModes = ["light", "dark", "system"]

// Lunar month 1, day 1 in Vietnamese civil time (UTC+7); see docs/SEASONAL-THEMES.md.
const tetDays = {
    2024: "2024-02-10", 2025: "2025-01-29", 2026: "2026-02-17", 2027: "2027-02-06",
    2028: "2028-01-26", 2029: "2029-02-13", 2030: "2030-02-02", 2031: "2031-01-23",
    2032: "2032-02-11", 2033: "2033-01-31", 2034: "2034-02-19", 2035: "2035-02-08"
}

const registry = {
    "default": { name: "Default", greeting: "", art: "", ornament: "" },
    "christmas": {
        name: "Christmas", greeting: "Merry Christmas", art: "christmas.svg", ornament: "pine.svg",
        header: "#0d322a", edge: "#d8b46a",
        light: { background: "#f8f0f5f1", surface: "#fbfdfb", secondarySurface: "#e4ede7", hover: "#dbe9e0",
                 border: "#cfded5", accent: "#286747", fill: "#286747", ink: "#ffffff" },
        dark: { background: "#f51c2a25", surface: "#263731", secondarySurface: "#30443a", hover: "#3b5347",
                border: "#435b4d", accent: "#8bddaf", fill: "#286747", ink: "#ffffff" }
    },
    "new-year": {
        name: "New Year", greeting: "Happy New Year", art: "new-year.svg", ornament: "spark.svg",
        header: "#101e39", edge: "#dab96c",
        light: { background: "#f8f8f4eb", surface: "#fffdf8", secondarySurface: "#eee7d8", hover: "#e9deca",
                 border: "#ded5c1", accent: "#775717", fill: "#856323", ink: "#ffffff" },
        dark: { background: "#f518243d", surface: "#23304a", secondarySurface: "#303c55", hover: "#3a4866",
                border: "#465673", accent: "#f1cc78", fill: "#dab96c", ink: "#18243d" }
    },
    "tet": {
        name: "Vietnamese Tết", greeting: "Chúc mừng năm mới", art: "tet.svg", ornament: "blossom.svg",
        header: "#6e1922", edge: "#ebbd65",
        light: { background: "#f8fff4e2", surface: "#fffaf1", secondarySurface: "#f6e8d8", hover: "#f1decd",
                 border: "#e8d4be", accent: "#a72f2b", fill: "#ac332d", ink: "#ffffff" },
        dark: { background: "#f5312225", surface: "#402b2e", secondarySurface: "#503638", hover: "#614144",
                border: "#6d4b4c", accent: "#ff9e96", fill: "#ae3932", ink: "#ffffff" }
    }
}

function calendarDay(date) {
    return date.getFullYear() + "-" + String(date.getMonth() + 1).padStart(2, "0")
        + "-" + String(date.getDate()).padStart(2, "0")
}

function themeForDay(day, dates = tetDays) {
    const year = Number(day.slice(0, 4))
    for (const firstDay of [dates[year], dates[year + 1]]) {
        if (!firstDay)
            continue
        // ISO civil dates parsed at UTC midnight keep the distance independent of DST.
        const offset = (Date.parse(day) - Date.parse(firstDay)) / 86400000
        if (offset >= -14 && offset <= 9)
            return "tet"
    }
    const monthDay = day.slice(5)
    if (monthDay >= "12-27" || monthDay <= "01-05")
        return "new-year"
    if (monthDay >= "12-01" && monthDay <= "12-26")
        return "christmas"
    return "default"
}

function effectiveTheme(settings, day) {
    if (settings.mode === "manual")
        return Object.prototype.hasOwnProperty.call(registry, settings.theme) ? settings.theme : "default"
    return themeForDay(day)
}

function appearance(saved, legacy) {
    return appearanceModes.includes(saved) ? saved : legacy ? "light" : "system"
}

function isDark(mode, systemColor) {
    return mode === "dark" || (mode === "system"
        && (0.2126 * systemColor.r + 0.7152 * systemColor.g + 0.0722 * systemColor.b) < 0.5)
}


function greetingForTheme(season, day) {
    const greeting = registry[season]?.greeting ?? ""
    if (season !== "new-year")
        return greeting
    const year = Number(day.slice(0, 4))
    return greeting + " " + (day.slice(5) <= "01-05" ? year : year + 1)
}
