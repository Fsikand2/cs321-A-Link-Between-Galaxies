extends Control
## New Game prologue. All artwork uses the supplied frame rectangles at 12 FPS.

const WORLD := "res://scenes/testworld.tscn"
const TITLES := ["A signal beyond the stars", "A sudden fall", "The first step"]
const STORIES := [
	"The scout ship Wayfarer follows a distress signal through a forgotten gateway between galaxies.\nOn the other side, an unfamiliar planet waits beneath its rings.",
	"A surge from the surface tears through the Wayfarer's engines.\nWith power failing, you struggle to guide the ship toward the ground.",
	"You survive the crash, but the Wayfarer cannot fly. An abandoned laboratory lies nearby.\nExplore its halls and reach the deeper dungeon. Somewhere beyond, compatible parts may offer a way home."
]

var card := 0
var elapsed := 0.0
var total_time := 0.0
var leaving := false
var assets: Dictionary = {}
var stars: Array[Vector2] = []
var canvas: Control
var title_label: Label
var story_label: Label
var chapter_label: Label
var continue_button: Button
var fade: ColorRect

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for asset_name in ["ringed-planet", "shade-fighter", "explosion-medium"]:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/intro/%s.json" % asset_name))
		var layers: Array[Texture2D] = []
		for layer in ["lit", "shine", "glow"]:
			var path := "res://assets/intro/%s_%s.png" % [asset_name, layer]
			if ResourceLoader.exists(path):
				layers.append(load(path))
		assets[asset_name] = {"frames": data.frames, "layers": layers}
	var rng := RandomNumberGenerator.new()
	rng.seed = 321
	for i in range(110):
		stars.append(Vector2(rng.randf_range(30, 1250), rng.randf_range(65, 455)))
	canvas = Control.new()
	canvas.draw.connect(_draw_scene)
	add_child(canvas)
	chapter_label = _label(Vector2(64, 28), Vector2(1152, 32), 18, Color("8de3d0"))
	title_label = _label(Vector2(64, 476), Vector2(1152, 48), 32, Color("edf6ff"))
	story_label = _label(Vector2(64, 533), Vector2(1152, 98), 22, Color("cad5e4"))
	story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	continue_button = _button("Continue  [Enter / X]", Vector2(906, 642), Vector2(310, 40), _advance)
	_button("Skip intro  [Esc]", Vector2(64, 642), Vector2(240, 40), _finish)
	fade = ColorRect.new()
	fade.size = Vector2(1280, 720)
	fade.color = Color.BLACK
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(fade)
	_show_card()
	_resize_canvas()
	resized.connect(_resize_canvas)

func _label(pos: Vector2, dimensions: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = dimensions
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	canvas.add_child(label)
	return label

func _button(text: String, pos: Vector2, dimensions: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = dimensions
	button.add_theme_font_size_override("font_size", 19)
	button.pressed.connect(action)
	canvas.add_child(button)
	return button

func _resize_canvas() -> void:
	var factor := minf(size.x / 1280.0, size.y / 720.0)
	canvas.scale = Vector2.ONE * factor
	canvas.position = (size - Vector2(1280, 720) * factor) / 2.0
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("060b18"))

func _show_card() -> void:
	elapsed = 0.0
	chapter_label.text = "WAYFARER  /  PROLOGUE                                      %02d / 03" % (card + 1)
	title_label.text = TITLES[card]
	story_label.text = STORIES[card]
	continue_button.text = "Begin exploration  [Enter / X]" if card == 2 else "Continue  [Enter / X]"
	continue_button.disabled = true

func _process(delta: float) -> void:
	elapsed += delta
	total_time += delta
	if not leaving:
		continue_button.disabled = elapsed < 0.6
		fade.color.a = maxf(0.0, 1.0 - elapsed / 0.5)
	canvas.queue_redraw()

func _input(event: InputEvent) -> void:
	if leaving or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_finish()
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_X, KEY_SPACE]:
		get_viewport().set_input_as_handled()
		_advance()

func _advance() -> void:
	if leaving or elapsed < 0.6:
		return
	if card == 2:
		_finish()
	else:
		card += 1
		_show_card()

func _finish() -> void:
	if leaving:
		return
	leaving = true
	continue_button.disabled = true
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.35)
	tween.tween_callback(func(): get_tree().change_scene_to_file(WORLD))

func _sprite(asset_name: String, frame_index: int, center: Vector2, zoom: float, tint := Color.WHITE) -> void:
	var asset: Dictionary = assets[asset_name]
	var frame: Dictionary = asset.frames[frame_index].frame
	var source := Rect2(frame.x, frame.y, frame.w, frame.h)
	var destination := Rect2(center - source.size * zoom / 2.0, source.size * zoom)
	for texture in asset.layers:
		canvas.draw_texture_rect_region(texture, destination, source, tint)

func _draw_scene() -> void:
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color("060b18"))
	for i in range(stars.size()):
		var brightness := 0.35 + 0.25 * sin(total_time * 0.7 + i)
		canvas.draw_rect(Rect2(stars[i], Vector2.ONE * (2 if i % 7 == 0 else 1)), Color(0.7, 0.85, 1.0, brightness))
	var planet_frame := int(total_time * 12.0) % 64
	if card < 2:
		_sprite("ringed-planet", planet_frame, Vector2(906, 240), 4.0)
	if card == 0:
		var approach := minf(elapsed / 7.0, 1.0)
		_sprite("shade-fighter", 18 + int(total_time * 12.0) % 8, Vector2(230 + approach * 270, 242 + sin(total_time) * 5), 3.0)
	elif card == 1:
		var fall := clampf((elapsed - 1.3) / 3.2, 0.0, 1.0)
		var ship_pos := Vector2(500 + fall * 180, 240 + fall * 260)
		var visibility := Color(1, 1, 1, 1.0 - smoothstep(0.6, 1.0, fall))
		_sprite("shade-fighter", 26 + mini(int(elapsed * 12.0), 3), ship_pos, 3.0, visibility)
		if elapsed >= 0.7 and elapsed < 1.7:
			_sprite("explosion-medium", mini(int((elapsed - 0.7) * 12.0), 11), ship_pos + Vector2(-42, 0), 2.0)
		canvas.draw_rect(Rect2(0, 62, 1280, 400), Color(0.02, 0.03, 0.07, smoothstep(0.4, 1.0, fall)))
	else:
		# A quiet crash-site silhouette establishes the surviving ship and the laboratory.
		canvas.draw_rect(Rect2(0, 62, 1280, 400), Color(0.025, 0.045, 0.08, 0.65))
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, 400), Vector2(210, 350), Vector2(480, 410), Vector2(770, 360), Vector2(1040, 380), Vector2(1280, 330), Vector2(1280, 462), Vector2(0, 462)]), Color("172332"))
		_sprite("shade-fighter", 29, Vector2(285, 375), 3.0)
		canvas.draw_rect(Rect2(850, 290, 240, 120), Color("273447"))
		canvas.draw_rect(Rect2(875, 272, 190, 18), Color("34475b"))
		canvas.draw_rect(Rect2(940, 335, 56, 75), Color("081321"))
		canvas.draw_rect(Rect2(940, 328, 56, 5), Color("8de3d0"))
		for x in [875, 1025]:
			canvas.draw_rect(Rect2(x, 310, 25, 12), Color("527f8c"))
	canvas.draw_rect(Rect2(0, 462, 1280, 258), Color("0d1524"))
	canvas.draw_line(Vector2(64, 462), Vector2(1216, 462), Color("35556a"), 1.0)
