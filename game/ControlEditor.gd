extends CanvasLayer

# Экран настройки кнопок: перетаскивание, размер, прозрачность.
const Controls = preload("res://Controls.gd")

signal closed

var area: Control
var info: Label
var selected = "jump"
var drag_index = -1
var grab = Vector2.ZERO


func _ready():
    layer = 30
    Controls.load_layout()

    area = Control.new()
    add_child(area)
    area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    area.draw.connect(draw_area)

    var box = VBoxContainer.new()
    area.add_child(box)
    var s = screen_size()
    box.position = Vector2(s.x * 0.5 - 220.0, s.y * 0.22)
    box.size = Vector2(440.0, 190.0)

    info = Label.new()
    info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    info.add_theme_font_size_override("font_size", 19)
    box.add_child(info)

    var first = HBoxContainer.new()
    box.add_child(first)
    add_button(first, "МЕНЬШЕ", func(): change_size(-0.1))
    add_button(first, "БОЛЬШЕ", func(): change_size(0.1))

    var second = HBoxContainer.new()
    box.add_child(second)
    add_button(second, "БЛЕДНЕЕ", func(): change_opacity(-0.1))
    add_button(second, "ЯРЧЕ", func(): change_opacity(0.1))

    var third = HBoxContainer.new()
    box.add_child(third)
    add_button(third, "СБРОС", reset)
    add_button(third, "ГОТОВО", finish)

    refresh()


func add_button(row: HBoxContainer, text_value: String, action: Callable):
    var button = Button.new()
    button.text = text_value
    button.custom_minimum_size = Vector2(216.0, 52.0)
    button.add_theme_font_size_override("font_size", 19)
    button.pressed.connect(action)
    row.add_child(button)


func screen_size() -> Vector2:
    return get_viewport().get_visible_rect().size


func refresh():
    info.text = "%s: размер %d%%, прозрачность %d%%\nПеретащи кнопку пальцем" % [
        Controls.NAMES[selected],
        roundi(Controls.scale_of(selected) * 100.0),
        roundi(Controls.opacity * 100.0)
    ]
    area.queue_redraw()


func change_size(step: float):
    Controls.set_size(selected, Controls.scale_of(selected) + step)
    refresh()


func change_opacity(step: float):
    Controls.set_opacity(Controls.opacity + step)
    refresh()


func reset():
    Controls.reset_layout()
    refresh()


func finish():
    Controls.save_layout()
    closed.emit()
    queue_free()


func draw_area():
    var s = screen_size()
    area.draw_rect(Rect2(Vector2.ZERO, s), Color(0.03, 0.08, 0.12, 0.97))

    for id in Controls.NAMES:
        var c = Controls.pos(id, s)
        var r = Controls.radius(id)
        var edge = Color.WHITE

        if id == selected:
            edge = Color("82ffe0")

        area.draw_circle(c, r, Color(0.1, 0.35, 0.4, 0.55 * Controls.opacity))
        area.draw_arc(c, r, 0.0, TAU, 48, edge, 3.0, true)
        area.draw_string(
            ThemeDB.fallback_font,
            c + Vector2(-80.0, 6.0),
            Controls.NAMES[id],
            HORIZONTAL_ALIGNMENT_CENTER,
            160.0,
            15,
            Color.WHITE
        )


func _input(event):
    var s = screen_size()

    if event is InputEventScreenTouch:
        if not event.pressed:
            if event.index == drag_index:
                drag_index = -1
            return

        for id in Controls.NAMES:
            if Controls.hit(id, event.position, s):
                selected = id
                drag_index = event.index
                grab = Controls.pos(id, s) - event.position
                refresh()
                return

    elif event is InputEventScreenDrag and event.index == drag_index:
        Controls.set_pos(selected, event.position + grab, s)
        area.queue_redraw()
