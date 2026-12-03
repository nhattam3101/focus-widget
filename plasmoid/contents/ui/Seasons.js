.pragma library

const preferences = { mode: "automatic", theme: "default", baseTheme: "default", overrides: {},
                      intensity: "standard", greeting: true, animations: false, eventCardStyle: "solid" }
const appearanceModes = ["light", "dark", "system"]

// Lunar month 1, day 1 in Vietnamese civil time (UTC+7); see docs/SEASONAL-THEMES.md.
const tetDays = {
    2024: "2024-02-10", 2025: "2025-01-29", 2026: "2026-02-17", 2027: "2027-02-06",
    2028: "2028-01-26", 2029: "2029-02-13", 2030: "2030-02-02", 2031: "2031-01-23",
    2032: "2032-02-11", 2033: "2033-01-31", 2034: "2034-02-19", 2035: "2035-02-08"
}

// Day 15 of lunar month 8 (non-leap) in Vietnam, 2024–2199.
// Dates derived from Hồ Ngọc Đức’s calendar at https://honguyenviet.com/amlich/JavaScript/.
const midAutumnDays = [
    "09-17", "10-06", "09-25", "09-15", "10-03", "09-22", "09-12", "10-01",
    "09-19", "09-08", "09-26", "09-16", "10-04", "09-24", "09-13", "10-02",
    "09-20", "09-09", "09-28", "09-17", "10-05", "09-25", "09-15", "10-04",
    "09-22", "09-11", "09-30", "09-19", "09-07", "09-26", "09-16", "10-05",
    "09-24", "09-13", "10-02", "09-21", "09-09", "09-28", "09-17", "10-06",
    "09-25", "09-14", "10-03", "09-23", "09-11", "09-29", "09-19", "09-08",
    "09-26", "09-16", "10-05", "09-24", "09-12", "10-01", "09-20", "09-10",
    "09-27", "09-17", "10-06", "09-26", "09-14", "10-03", "09-22", "09-11",
    "09-29", "09-18", "09-08", "09-27", "09-16", "10-05", "09-24", "09-13",
    "09-30", "09-20", "09-09", "09-28", "09-18", "10-07", "09-26", "09-15",
    "10-03", "09-22", "09-12", "10-01", "09-19", "09-09", "09-28", "09-17",
    "10-05", "09-24", "09-13", "10-02", "09-21", "09-10", "09-29", "09-19",
    "10-07", "09-26", "09-15", "10-04", "09-22", "09-12", "10-01", "09-20",
    "09-09", "09-28", "09-17", "10-05", "09-24", "09-13", "10-02", "09-22",
    "09-10", "09-29", "09-18", "10-07", "09-25", "09-14", "10-03", "09-23",
    "09-12", "10-01", "09-20", "09-09", "09-27", "09-16", "10-05", "09-24",
    "09-13", "10-02", "09-22", "09-11", "09-29", "09-18", "10-06", "09-26",
    "09-14", "10-03", "09-23", "09-13", "09-30", "09-19", "09-08", "09-27",
    "09-16", "10-05", "09-24", "09-14", "10-02", "09-21", "09-10", "09-29",
    "09-17", "10-06", "09-26", "09-15", "10-03", "09-23", "09-12", "10-01",
    "09-19", "09-08", "09-27", "09-17", "10-05", "09-24", "09-14", "10-02",
    "09-20", "09-10", "09-28", "09-18", "10-06", "09-26", "09-15", "10-04"
].map((monthDay, i) => (2024 + i) + "-" + monthDay)

const midAutumnCalendar = midAutumnDays.reduce((calendar, day) => {
    calendar[Number(day.slice(0, 4))] = day
    return calendar
}, {})

const categories = ["All", "Seasonal", "Nature", "Lifestyle", "Minimal"]

function mix(surface, ink, amount) {
    let color = "#"
    for (let i = 1; i < 6; i += 2) {
        const a = parseInt(surface.slice(i, i + 2), 16)
        const b = parseInt(ink.slice(i, i + 2), 16)
        color += Math.round(a + (b - a) * amount).toString(16).padStart(2, "0")
    }
    return color
}

function palette(background, surface, ink, accent, fill, accentInk) {
    return { background, surface, ink, accent, fill, accentInk,
             secondarySurface: mix(surface, ink, 0.07), hover: mix(surface, ink, 0.13),
             pressed: mix(surface, ink, 0.19), selected: mix(surface, accent, 0.14),
             border: mix(surface, ink, 0.20), secondary: mix(ink, surface, 0.25),
             muted: mix(ink, surface, 0.28) }
}

function theme(name, category, header, edge, greeting, light, dark, rule) {
    return { name, category, header, edge, greeting, light: palette(...light), dark: palette(...dark),
             decoration: category === "Seasonal" || category === "Nature" ? "banner" : "ribbon",
             art: "compact.svg", ornament: "mark.svg", trim: "trim.svg", corner: "",
             preview: "mark.svg", wideRatio: 2.7, rule }
}

const registry = {
    "default": { name: "Default", category: "Minimal", greeting: "", decoration: "none", art: "", ornament: "" },
    "christmas": {
        name: "Christmas", category: "Seasonal", decoration: "banner", corner: "corner.svg", trim: "trim.svg",
        glow: "glow.svg", rule: { from: "12-01", to: "12-26", priority: 70 }, greeting: "Merry Christmas", art: "christmas.svg", ornament: "pine.svg",
        header: "#0d322a", edge: "#d8b46a",
        light: { background: "#f8f0f5f1", surface: "#fbfdfb", secondarySurface: "#e4ede7", hover: "#dbe9e0",
                 border: "#cfded5", accent: "#286747", fill: "#286747", accentInk: "#ffffff" },
        dark: { background: "#f51c2a25", surface: "#263731", secondarySurface: "#30443a", hover: "#3b5347",
                border: "#435b4d", accent: "#8bddaf", fill: "#286747", accentInk: "#ffffff" }
    },
    "new-year": {
        name: "New Year", category: "Seasonal", decoration: "banner", corner: "corner.svg", trim: "trim.svg",
        yearGreeting: true, rule: { from: "12-27", to: "01-05", priority: 80 }, greeting: "Happy New Year", art: "new-year.svg", ornament: "spark.svg",
        header: "#101e39", edge: "#dab96c",
        light: { background: "#f8f8f4eb", surface: "#fffdf8", secondarySurface: "#eee7d8", hover: "#e9deca",
                 border: "#ded5c1", accent: "#775717", fill: "#856323", accentInk: "#ffffff" },
        dark: { background: "#f518243d", surface: "#23304a", secondarySurface: "#303c55", hover: "#3a4866",
                border: "#465673", accent: "#f1cc78", fill: "#dab96c", accentInk: "#18243d" }
    },
    "tet": {
        name: "Vietnamese Tết", category: "Seasonal", decoration: "banner", corner: "corner.svg", trim: "trim.svg",
        rule: { lunar: "tet", before: 14, after: 9, priority: 100 }, greeting: "Chúc mừng năm mới", art: "tet.svg", ornament: "blossom.svg",
        header: "#6e1922", edge: "#ebbd65",
        light: { background: "#f8fff4e2", surface: "#fffaf1", secondarySurface: "#f6e8d8", hover: "#f1decd",
                 border: "#e8d4be", accent: "#a72f2b", fill: "#ac332d", accentInk: "#ffffff" },
        dark: { background: "#f5312225", surface: "#402b2e", secondarySurface: "#503638", hover: "#614144",
                border: "#6d4b4c", accent: "#ff9e96", fill: "#ae3932", accentInk: "#ffffff" }
    },
    "mid-autumn": theme("Mid-Autumn", "Seasonal", "#142647", "#f1cf80", "Happy Mid-Autumn Festival",
        ["#f3f1e7", "#fffdf5", "#24283e", "#725417", "#795a22", "#ffffff"],
        ["#151f31", "#202d43", "#f5eedb", "#f1ce7e", "#e4bc67", "#282016"], { lunar: "mid-autumn", before: 7, after: 0, priority: 55 }),
    "halloween": theme("Halloween", "Seasonal", "#2c163f", "#ffab5f", "Happy Halloween",
        ["#f8edf4", "#fff9f4", "#351d39", "#8b430e", "#9a431d", "#ffffff"],
        ["#251933", "#332342", "#fff1e5", "#ffb171", "#f6a153", "#301c28"], { from: "10-25", to: "10-31", priority: 60 }),
    "valentine": theme("Valentine", "Seasonal", "#671d38", "#f3aebd", "Happy Valentine’s Day",
        ["#faedf0", "#fff9fa", "#462032", "#962c54", "#9a2f54", "#ffffff"],
        ["#311c2c", "#412638", "#ffedf2", "#f6a5bc", "#ee9db6", "#411b2b"], { from: "02-12", to: "02-14", priority: 50 }),
    "vietnam-national-day": theme("Vietnam National Day", "Seasonal", "#8b1f28", "#ffd77a", "Vietnam National Day",
        ["#fcf0e1", "#fffaf0", "#462324", "#98282b", "#a22b31", "#ffffff"],
        ["#301e25", "#40282a", "#fff2db", "#ffd174", "#f0bd57", "#3d2319"], { from: "09-01", to: "09-03", priority: 65 }),
    "spring-sakura": theme("Spring Sakura", "Nature", "#70405a", "#ffd1d9", "Hello, spring",
        ["#f9eef1", "#fff9f7", "#463140", "#8d4267", "#91476b", "#ffffff"],
        ["#2b212d", "#3b2c3a", "#f9eef3", "#f8b7cb", "#e9a8c4", "#3d2130"]),
    "summer-ocean": theme("Summer Ocean", "Nature", "#104559", "#9de7de", "A little sea breeze",
        ["#e9f6f6", "#f7fdfc", "#183743", "#14646d", "#16696f", "#ffffff"],
        ["#122831", "#193944", "#e6f9f8", "#89ded4", "#71ceca", "#142d31"]),
    "autumn-forest": theme("Autumn Forest", "Nature", "#66402b", "#ffc581", "Golden days",
        ["#f8eee4", "#fff9f0", "#402c23", "#8a4c21", "#925122", "#ffffff"],
        ["#2c231d", "#3d2d24", "#fff0da", "#f2ba76", "#efb269", "#3a2418"]),
    "winter-snow": theme("Winter Snow", "Nature", "#274760", "#d1f0ff", "Hello, winter",
        ["#edf5fa", "#f8fcff", "#243747", "#365a7b", "#3b6282", "#ffffff"],
        ["#1b2a39", "#25384a", "#eff8ff", "#acd9f5", "#a2cdea", "#173146"]),
    "monochrome": theme("Monochrome", "Minimal", "#292a2c", "#d5d5d6", "",
        ["#eeeeef", "#ffffff", "#232427", "#414246", "#36373b", "#ffffff"],
        ["#1d1e20", "#292a2c", "#f6f6f6", "#d4d4d7", "#e6e6e8", "#252527"]),
    "nord": theme("Nord", "Minimal", "#344052", "#a1c9d3", "",
        ["#e7edf1", "#f7f9fb", "#2e394a", "#496378", "#486276", "#ffffff"],
        ["#2e3440", "#3b4252", "#eceff4", "#94c6d0", "#89b8c5", "#253541"]),
    "matcha": theme("Matcha", "Lifestyle", "#394b35", "#cadb9c", "",
        ["#eef2e4", "#fbfcf3", "#2b3a27", "#4e662d", "#4c642f", "#ffffff"],
        ["#252e23", "#32402e", "#eff5e4", "#bed88a", "#b3c985", "#273219"]),
    "cyberpunk": theme("Cyberpunk", "Lifestyle", "#241940", "#76f2e9", "",
        ["#eeedf8", "#f9f7ff", "#2e2349", "#424298", "#45479d", "#ffffff"],
        ["#201632", "#2f2247", "#f1eaff", "#79e9e6", "#6de3e0", "#192e3c"]),
    "developer": theme("Developer", "Lifestyle", "#17283a", "#8de1ac", "",
        ["#e9eef0", "#f6fbfa", "#243341", "#2c694e", "#28694d", "#ffffff"],
        ["#152230", "#213342", "#e4f3ed", "#8bdfae", "#7ccc9b", "#192d28"]),
    "coffee": theme("Coffee", "Lifestyle", "#563727", "#efc393", "",
        ["#f3e9dc", "#fff8ec", "#402c23", "#795237", "#805438", "#ffffff"],
        ["#2c211d", "#3d2c25", "#faeddf", "#ecc398", "#deb386", "#3b251b"]),
    "lavender": theme("Lavender", "Lifestyle", "#503964", "#e2c5fa", "",
        ["#f3eafa", "#fdf8ff", "#39264c", "#704b91", "#714b92", "#ffffff"],
        ["#2a2035", "#39294a", "#faefff", "#dcc0f1", "#d1adea", "#352041"]),
    "midnight-galaxy": theme("Midnight Galaxy", "Lifestyle", "#201e4c", "#d4b7fa", "",
        ["#eeedf8", "#f8f6ff", "#302746", "#584586", "#604891", "#ffffff"],
        ["#18172f", "#252445", "#efebff", "#cab3f5", "#bfa4ed", "#292044"])
}

const illustratedThemes = {
    "monochrome": "cat-nap",
    "nord": "cat-dream",
    "matcha": "cat-matcha",
    "cyberpunk": "cat-headphones",
    "developer": "cat-code",
    "coffee": "cat-coffee",
    "lavender": "cat-nap",
    "midnight-galaxy": "cat-astronaut"
}
for (const id of Object.keys(illustratedThemes)) {
    Object.assign(registry[id], {
        identity: true,
        decoration: "banner",
        art: "identity-header.svg",
        corner: "identity-corner.svg",
        motif: "identity-motif.svg",
        ornament: "identity-corner.svg",
        empty: "identity-empty.svg",
        preview: "identity-header.svg",
        sticker: illustratedThemes[id]
    })
}

function calendarDay(date) {
    return date.getFullYear() + "-" + String(date.getMonth() + 1).padStart(2, "0")
        + "-" + String(date.getDate()).padStart(2, "0")
}

const automaticThemes = Object.keys(registry).filter(id => registry[id].rule)
    .sort((a, b) => registry[b].rule.priority - registry[a].rule.priority || a.localeCompare(b))

function hasTheme(id) {
    return Object.prototype.hasOwnProperty.call(registry, id)
}

function matchesRule(rule, day, tables) {
    if (!rule.lunar) {
        const monthDay = day.slice(5)
        return rule.from <= rule.to ? monthDay >= rule.from && monthDay <= rule.to
                                    : monthDay >= rule.from || monthDay <= rule.to
    }
    const year = Number(day.slice(0, 4))
    const table = tables[rule.lunar]
    return [table[year], table[year + 1]].some(holiday => {
        // Compare civil dates at UTC midnight so local DST cannot shift the window.
        const offset = (Date.parse(day) - Date.parse(holiday)) / 86400000
        return offset >= -rule.before && offset <= rule.after
    })
}

function themeForDay(day, dates = tetDays, overrides = {}) {
    const tables = { tet: dates, "mid-autumn": midAutumnCalendar }
    return automaticThemes.find(id => overrides[id] !== false && matchesRule(registry[id].rule, day, tables))
        ?? "default"
}

function effectiveTheme(settings, day) {
    if (settings.mode === "manual")
        return hasTheme(settings.theme) ? settings.theme : "default"
    const seasonal = themeForDay(day, tetDays, settings.overrides ?? {})
    return seasonal !== "default" ? seasonal : hasTheme(settings.baseTheme) ? settings.baseTheme : "default"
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
    if (!registry[season]?.yearGreeting)
        return greeting
    const year = Number(day.slice(0, 4))
    return greeting + " " + (day.slice(5) <= "01-05" ? year : year + 1)
}
