class_name AppController
extends Node
## Root Mediator coordinating SimulationConfig, ConfigPanel, MetricsHud,
## ExplorationMenu, MetricsCollector and PreviewRig.

# Scene node references.
@onready var metrics: MetricsCollector = %MetricsCollector
@onready var preview_rig: PreviewRig = %PreviewRig
@onready var config_panel: ConfigPanel = %ConfigPanel
@onready var metrics_hud: MetricsHud = %MetricsHud
@onready var exploration_menu: ExplorationMenu = %ExplorationMenu

# Shared application configuration and current UI mode flags.
var config: SimulationConfig
var _exploration_mode: bool = false
var _exploration_menu_open: bool = false


func _ready() -> void:
	config = SimulationConfig.new()
	_apply_vsync(config.vsync_enabled)

	# Wire live metrics updates to the top-left HUD.
	metrics.metrics_updated.connect(metrics_hud.update_metrics)
	metrics.set_vsync_state(config.vsync_enabled)
	metrics.set_app_state("Konfiguracja")

	# Populate ConfigPanel from SimulationConfig and connect UI signals.
	config_panel.bind_config(config)
	_connect_panel_signals()
	_connect_exploration_menu_signals()

	# Initialize 3D bounding box and orbit camera from SimulationConfig.
	preview_rig.update_volume(config.get_world_size())
	preview_rig.reset_camera()

	# Push initial snapshot.
	metrics_hud.update_metrics(metrics.get_hud_snapshot())


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return

	if key.keycode == KEY_ESCAPE and _exploration_mode:
		_set_exploration_menu_open(not _exploration_menu_open)
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_F1:
		metrics_hud.visible = not metrics_hud.visible
		get_viewport().set_input_as_handled()


## Connects all signals emitted by ConfigPanel to local handler methods.
func _connect_panel_signals() -> void:
	config_panel.parameter_changed.connect(_on_parameter_changed)
	config_panel.generate_terrain_requested.connect(_on_generate_terrain_requested)
	config_panel.exploration_requested.connect(func() -> void: _set_exploration_mode(true))
	config_panel.reset_camera_requested.connect(func() -> void: preview_rig.reset_camera())
	config_panel.reset_defaults_requested.connect(_on_reset_defaults_requested)


## Connects ExplorationMenu overlay buttons to mode/menu transitions.
func _connect_exploration_menu_signals() -> void:
	exploration_menu.resume_requested.connect(func() -> void: _set_exploration_menu_open(false))
	exploration_menu.return_to_config_requested.connect(func() -> void: _set_exploration_mode(false))


## Switches between configuration UI and exploration mode.
func _set_exploration_mode(active: bool) -> void:
	_exploration_mode = active
	_exploration_menu_open = false
	exploration_menu.set_open(false)
	config_panel.visible = not active
	metrics_hud.set_exploration_mode(active)
	_refresh_app_state_label()


## Opens or closes the centered Esc menu while in exploration mode.
func _set_exploration_menu_open(open: bool) -> void:
	if not _exploration_mode:
		return
	_exploration_menu_open = open
	exploration_menu.set_open(open)
	_refresh_app_state_label()


## Updates the mode text displayed at the top of MetricsHud.
func _refresh_app_state_label() -> void:
	if _exploration_mode:
		if _exploration_menu_open:
			metrics.set_app_state("Eksploracja (Menu)")
		else:
			metrics.set_app_state("Eksploracja")
	else:
		metrics.set_app_state("Konfiguracja")


## Applies the VSync setting to the OS window and mirrors it to MetricsCollector.
func _apply_vsync(enabled: bool) -> void:
	var mode := DisplayServer.VSYNC_ENABLED if enabled else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(mode)
	if metrics != null:
		metrics.set_vsync_state(enabled)


## Reacts to live parameter changes emitted by ConfigPanel.
func _on_parameter_changed(property_name: String, new_value: Variant, _live_update: bool) -> void:
	match property_name:
		"terrain_size_x", "terrain_size_y", "terrain_size_z", "voxel_scale":
			preview_rig.update_volume(config.get_world_size())
		"vsync_enabled":
			_apply_vsync(bool(new_value))


## Temporary placeholder handler until the terrain generator module is added.
func _on_generate_terrain_requested() -> void:
	preview_rig.update_volume(config.get_world_size())
	config_panel.set_benchmark_status(
		"Generator terenu nie jest jeszcze podpięty (%s, %dx%dx%d)."
		% [
			SimulationConfig.format_backend_label(config.terrain_backend),
			config.terrain_size_x,
			config.terrain_size_y,
			config.terrain_size_z,
		]
	)


## Restores default settings and refreshes every bound UI widget and 3D view.
func _on_reset_defaults_requested() -> void:
	config.reset_to_defaults()
	config_panel.sync_from_config()
	_apply_vsync(config.vsync_enabled)
	preview_rig.update_volume(config.get_world_size())
	preview_rig.reset_camera()
	_refresh_app_state_label()
	config_panel.set_benchmark_status("Przywrócono ustawienia domyślne.")