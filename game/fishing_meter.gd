extends Control

const Fishing = preload("res://game/fishing.gd")
const FISH := preload("res://game/icons/fish.svg")
const TRACK := Rect2(9, 13, 49, 214)
const GAUGE := Rect2(64, 13, 12, 214)

var frame := StyleBoxFlat.new()
var channel := StyleBoxFlat.new()
var zone := StyleBoxFlat.new()
var full := StyleBoxFlat.new()
var fish_height := 0.34
var zone_center := 0.34
var progress := 0.38

func _ready() -> void:
	size = Vector2(85, 240)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style(frame, "#E9C993", "#775B41", 13, 2)
	frame.shadow_color = Color("#49381E58")
	frame.shadow_size = 4
	frame.shadow_offset = Vector2(1, 3)
	_style(channel, "#305A60", "#947850", 5, 2)
	_style(zone, "#78B36B", "#CAE99F", 5, 2)
	_style(full, "#EAC36B", "#F8DE94", 3, 1)

func _style(box: StyleBoxFlat, fill: String, edge: String, radius: int, width: int) -> void:
	box.bg_color = Color(fill)
	box.border_color = Color(edge)
	box.set_corner_radius_all(radius)
	box.set_border_width_all(width)

func display(fishing: Fishing) -> void:
	fish_height = fishing.fish_height
	zone_center = fishing.zone_center
	progress = fishing.progress
	zone.bg_color = Color("#77B968") if fishing.in_zone else Color("#568F69")
	queue_redraw()

func _draw() -> void:
	draw_style_box(frame, Rect2(Vector2.ZERO, size))
	draw_style_box(channel, TRACK.grow(2))
	draw_style_box(channel, GAUGE.grow(2))
	for i in range(1, 10):
		var y := TRACK.position.y + TRACK.size.y * i / 10.0
		var tick := 9.0 if i == 5 else 5.0
		draw_line(Vector2(TRACK.position.x + 2, y), Vector2(TRACK.position.x + tick, y), Color("#91B8AB"), 1)
	var zone_size := TRACK.size.y * Fishing.ZONE_HEIGHT
	var zone_y := TRACK.end.y - zone_center * TRACK.size.y - zone_size * 0.5
	draw_style_box(zone, Rect2(TRACK.position.x + 2, zone_y, TRACK.size.x - 4, zone_size))
	var fish_y := TRACK.end.y - fish_height * TRACK.size.y
	draw_texture_rect(FISH, Rect2(TRACK.get_center().x - 23, fish_y - 17.25, 46, 34.5), false)
	var fill_height := (GAUGE.size.y - 4) * progress
	if fill_height >= 1.0:
		draw_style_box(full, Rect2(GAUGE.position.x + 2, GAUGE.end.y - 2 - fill_height, GAUGE.size.x - 4, fill_height))
	for y in [6.5, size.y - 6.5]:
		for x in [14.0, size.x - 14.0]:
			draw_circle(Vector2(x, y), 1.8, Color("#A48556"), true, -1.0, true)
