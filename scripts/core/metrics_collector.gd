class_name MetricsCollector
extends Node
## Tracks runtime performance metrics (FPS, frame time)
## and show current rendering driver.

# How often (in seconds) the HUD receives a refreshed metrics snapshot.
const HUD_UPDATE_INTERVAL := 0.2

# Emitted whenever metrics or app state change to refresh MetricsHud.
signal metrics_updated(snapshot: Dictionary)

# Live frame performance metrics.
var fps: float = 0.0
var frame_time_ms: float = 0.0

# Rendering driver and current UI status flags.
var rendering_driver: String = ""
var is_vulkan: bool = false
var app_state_label: String = "Konfiguracja"
var vsync_enabled: bool = false

# Private wall-clock accumulators for the current measurement window.
var _last_window_usec: int = 0
var _frame_count: int = 0


func _ready() -> void:
	_last_window_usec = Time.get_ticks_usec()
	rendering_driver = RenderingServer.get_current_rendering_driver_name()
	is_vulkan = rendering_driver.to_lower() == "vulkan"
	if not is_vulkan:
		push_warning(
			"Wykryto sterownik '%s' zamiast zalecanego 'vulkan'. " % rendering_driver
			+ "Uruchom aplikację z flagą --rendering-driver vulkan."
		)


func _process(_delta: float) -> void:
	# Measure real wall-clock time via Time.get_ticks_usec()
	_frame_count += 1
	var now_usec: int = Time.get_ticks_usec()
	var elapsed_s: float = float(now_usec - _last_window_usec) / 1_000_000.0
	if elapsed_s >= HUD_UPDATE_INTERVAL:
		frame_time_ms = (elapsed_s / float(_frame_count)) * 1000.0
		fps = (float(_frame_count) / elapsed_s) if (elapsed_s > 0.0) else (0.0)
		_last_window_usec = now_usec
		_frame_count = 0
		metrics_updated.emit(get_hud_snapshot())


## Updates the current mode label.
func set_app_state(label: String) -> void:
	app_state_label = label
	metrics_updated.emit(get_hud_snapshot())


## Updates the displayed VSync status flag.
func set_vsync_state(enabled: bool) -> void:
	vsync_enabled = enabled
	metrics_updated.emit(get_hud_snapshot())


## Builds a dictionary snapshot for MetricsHud.
func get_hud_snapshot() -> Dictionary:
	return {
		"fps": fps,
		"frame_time_ms": frame_time_ms,
		"rendering_driver": rendering_driver,
		"is_vulkan": is_vulkan,
		"vsync_enabled": vsync_enabled,
		"app_state_label": app_state_label,
	}