extends RefCounted

# Единая раскладка кнопок: позиция, размер и прозрачность.
const SAVE_PATH = "user://aether_controls.cfg"

const NAMES = {
    "stick": "Джойстик",
    "jump": "Прыжок",
    "attack": "Удар",
    "build": "Ставить",
    "pause": "Пауза",
    "run": "Бег",
    "crouch": "Присесть",
    "fly": "Полёт / Хлеб",
    "down": "Вниз",
    "fire": "Огонь",
    "weapon": "Инвентарь"
}

const RADII = {
    "stick": 80.0,
    "jump": 43.0,
    "attack": 43.0,
    "build": 43.0,
    "pause": 29.0,
    "run": 34.0,
    "crouch": 34.0,
    "fly": 36.0,
    "down": 34.0,
    "fire": 46.0,
    "weapon": 40.0
}

static var places: Dictionary = {}
static var sizes: Dictionary = {}
static var opacity: float = 1.0
static var loaded: bool = false


static func load_layout():
    if loaded:
        return

    loaded = true
    var cfg = ConfigFile.new()

    if cfg.load(SAVE_PATH) != OK:
        return

    for id in NAMES:
        if cfg.has_section_key("place", id):
            places[id] = cfg.get_value("place", id)

        if cfg.has_section_key("size", id):
            sizes[id] = float(cfg.get_value("size", id))

    opacity = float(cfg.get_value("common", "opacity", 1.0))


static func save_layout():
    var cfg = ConfigFile.new()

    for id in places:
        cfg.set_value("place", id, places[id])

    for id in sizes:
        cfg.set_value("size", id, sizes[id])

    cfg.set_value("common", "opacity", opacity)
    cfg.save(SAVE_PATH)


static func set_size(id: String, value: float):
    sizes[id] = clampf(value, 0.6, 1.8)


static func set_opacity(value: float):
    opacity = clampf(value, 0.3, 1.0)


static func reset_layout():
    places.clear()
    sizes.clear()
    opacity = 1.0
    save_layout()


static func default_pos(id: String, s: Vector2) -> Vector2:
    match id:
        "stick":
            return Vector2(133.0, s.y - 127.0)
        "jump":
            return Vector2(s.x - 85.0, s.y - 182.0)
        "attack":
            return Vector2(s.x - 181.0, s.y - 81.0)
        "build":
            return Vector2(s.x - 78.0, s.y - 81.0)
        "pause":
            return Vector2(s.x - 53.0, 50.0)
        "run":
            return Vector2(70.0, s.y - 259.0)
        "crouch":
            return Vector2(164.0, s.y - 259.0)
        "fly":
            return Vector2(70.0, s.y - 349.0)
        "down":
            return Vector2(164.0, s.y - 349.0)
        "fire":
            return Vector2(s.x - 84.0, s.y - 301.0)
        "weapon":
            return Vector2(s.x - 164.0, 45.0)

    return s * 0.5


static func pos(id: String, s: Vector2) -> Vector2:
    load_layout()

    if places.has(id):
        var part: Vector2 = places[id]
        return Vector2(part.x * s.x, part.y * s.y)

    return default_pos(id, s)


static func set_pos(id: String, point: Vector2, s: Vector2):
    places[id] = Vector2(
        clampf(point.x / s.x, 0.03, 0.97),
        clampf(point.y / s.y, 0.05, 0.95)
    )


static func scale_of(id: String) -> float:
    load_layout()
    return float(sizes.get(id, 1.0))


static func radius(id: String) -> float:
    return float(RADII[id]) * scale_of(id)


static func hit(id: String, point: Vector2, s: Vector2) -> bool:
    return point.distance_to(pos(id, s)) <= radius(id) + 7.0


static func rect(id: String, base: Vector2, s: Vector2) -> Rect2:
    var size = base * scale_of(id)
    return Rect2(pos(id, s) - size * 0.5, size)


static func stick_zone(point: Vector2, s: Vector2) -> bool:
    load_layout()

    # Пока джойстик не двигали, зона захвата широкая, как раньше.
    if not places.has("stick"):
        return point.x < s.x * 0.36 and point.y > s.y * 0.38

    return point.distance_to(pos("stick", s)) <= 150.0 * scale_of("stick")


# Масштабирует всё нарисованное вокруг центра кнопки.
static func begin_draw(canvas: CanvasItem, id: String, s: Vector2):
    var k = scale_of(id)
    var c = pos(id, s)
    canvas.draw_set_transform(c * (1.0 - k), 0.0, Vector2(k, k))


static func end_draw(canvas: CanvasItem):
    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
