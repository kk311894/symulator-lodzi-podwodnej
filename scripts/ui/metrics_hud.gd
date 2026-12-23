class_name MetricsHud
extends PanelContainer
## Compact top-left live measurement HUD shared between configuration
## and exploration modes.

# Bottom hint line shown depending on the active application mode.
const HINT_CONFIG := "[LPM] Obrót | [PPM/ŚPM] Przesuwanie | [Kółko] Zbliżenie | [F1] Ukryj/pokaż HUD"
const HINT_EXPLORATION := "[Esc] Menu | [F1] Ukryj/pokaż HUD"

# Scene label references.
@onready var state_label: Label = %StateLabel
@onready var fps_label: Label = %FpsLabel
@onready var driver_label: Label = %DriverLabel
@onready var hint_label: Label = %HintLabel

# Tracks whether exploration-mode controls hint should be displayed.
var _exploration_mode: bool = false


func _ready() -> void:
	_update_hint()


## Switches the hint line between configuration and exploration modes.
func set_exploration_mode(active: bool) -> void:
	_exploration_mode = active
	_update_hint()


## Refreshes all HUD labels from a snapshot dictionary emitted by MetricsCollector.
func update_metrics(snapshot: Dictionary) -> void:
	state_label.text = "Tryb: %s" % str(snapshot.get("app_state_label", "Konfiguracja"))

	var fps := float(snapshot.get("fps", 0.0))
	var frame_ms := float(snapshot.get("frame_time_ms", 0.0))
	fps_label.text = "Wydajność: %.1f FPS (%.2f ms)" % [fps, frame_ms]

	var driver := str(snapshot.get("rendering_driver", "nieznany"))
	var is_vulkan := bool(snapshot.get("is_vulkan", false))
	var vsync_text := "WŁ." if bool(snapshot.get("vsync_enabled", false)) else "WYŁ."
	if is_vulkan:
		driver_label.text = "Sterownik: Vulkan | VSync: %s" % vsync_text
		driver_label.remove_theme_color_override("font_color")
	else:
		driver_label.text = "Sterownik: %s (zalecany Vulkan) | VSync: %s" % [driver, vsync_text]
		driver_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))


## Applies the hint text matching the current mode.
func _update_hint() -> void:
	if hint_label != null:
		hint_label.text = HINT_EXPLORATION if _exploration_mode else HINT_CONFIG