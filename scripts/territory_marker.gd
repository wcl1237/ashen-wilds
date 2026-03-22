extends Node2D
## res://scripts/territory_marker.gd
## Territory marker — draws a semi-transparent circle showing wolf patrol zone

@export var radius: float = 200.0
@export var color: Color = Color(1, 0.2, 0.2, 0.25)


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	# Draw filled circle with additive-friendly approach:
	# Use a lighter, more saturated red so it reads as red on green backgrounds
	var fill := Color(0.85, 0.15, 0.15, 0.35)
	draw_circle(Vector2.ZERO, radius, fill)

	# Bright dashed red border — clearly visible on any background
	var border_color := Color(1.0, 0.05, 0.05, 0.85)
	var border_width: float = 3.0
	var dash_count: int = 36
	var dash_arc: float = (TAU / dash_count) * 0.5
	for i in range(dash_count):
		var start_angle: float = (i / float(dash_count)) * TAU
		draw_arc(Vector2.ZERO, radius, start_angle, start_angle + dash_arc, 10, border_color, border_width)