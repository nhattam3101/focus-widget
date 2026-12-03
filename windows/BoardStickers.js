.pragma library

const groups = {
    Cats: ["cat-nap", "cat-stretch", "cat-happy", "cat-code", "cat-read", "cat-coffee", "cat-heart",
           "cat-box", "cat-study", "cat-glasses", "cat-dream", "cat-plant", "cat-yarn", "cat-lazy",
           "cat-headphones", "cat-matcha", "cat-astronaut", "cat-graduate"],
    Stationery: ["pin-red", "pin-pink", "pin-gold", "sticky-yellow", "taped-note", "pencil", "paperclip",
                 "washi-pink", "polaroid", "binder-clip", "tabbed-notebook", "spiral-notebook", "tabbed-paper", "bookmark"],
    Study: ["code-laptop", "university", "open-book", "graduation-cap", "cat-study", "cat-read"],
    Productivity: ["sport", "calendar", "target", "trophy", "medal", "football", "alarm-clock", "hourglass", "checkmark"],
    Nature: ["star", "sparkles", "sakura", "rose", "leaves", "potted-plant", "moon-photo", "paw"],
    Cozy: ["coffee", "iced-tea", "heart", "cat-coffee", "cat-matcha", "cat-lazy"]
}

const all = Array.from(new Set(Object.keys(groups).reduce((ids, group) => ids.concat(groups[group]), [])))

function entries(filter) {
    return groups[filter] ?? all
}

function url(id) {
    if (!all.includes(id))
        return ""
    const vector = id === "cat-astronaut" || id === "cat-graduate"
    return "../images/stickers/" + id + (vector ? ".svg" : ".png")
}
