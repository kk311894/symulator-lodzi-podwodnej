class_name ConfigPanel
extends PanelContainer
## Docked configuration panel on right using a hybrid architecture:
## fixed action buttons and section containers in the scene tree,
## with parameter controls generated declaratively from SimulationConfig.

# Signals emitted upward to AppController (Observer pattern).
signal parameter_changed(property_name: String, new_value: Variant, live_update: bool)
signal generate_terrain_requested()
signal exploration_requested()
signal reset_camera_requested()
signal reset_defaults_requested()

# Scene node references resolved when the node enters the scene tree.
@onready var terrain_params: VBoxContainer = %TerrainParams
@onready var benchmark_params: VBoxContainer = %BenchmarkParams

@onready var generate_terrain_button: Button = %GenerateTerrainButton
@onready var benchmark_status_label: Label = %BenchmarkStatusLabel
@onready var explore_button: Button = %ExploreButton
@onready var reset_camera_button: Button = %ResetCameraButton
@onready var reset_defaults_button: Button = %ResetDefaultsButton

# Helper responsible for building and syncing parameter widgets.
var _builder := ParameterBuilder.new()
var _config: SimulationConfig


func _ready() -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.16, 0.21, 0.27, 0.95)
	add_theme_stylebox_override("panel", bg)

	# Forward button clicks to signals.
	generate_terrain_button.pressed.connect(func() -> void: generate_terrain_requested.emit())
	explore_button.pressed.connect(func() -> void: exploration_requested.emit())
	reset_camera_button.pressed.connect(func() -> void: reset_camera_requested.emit())
	reset_defaults_button.pressed.connect(func() -> void: reset_defaults_requested.emit())


## Binds a SimulationConfig instance and builds every section with widgets.
func bind_config(config: SimulationConfig) -> void:
	_config = config
	var all_specs := SimulationConfig.get_parameter_specs()

	# Map each config section ID to its target VBoxContainer in the scene.
	var section_containers: Dictionary = {
		SimulationConfig.SECTION_TERRAIN: terrain_params,
		SimulationConfig.SECTION_BENCHMARK: benchmark_params,
	}

	for section_key: String in section_containers.keys():
		var filtered: Array[ParameterSpec] = []
		for spec in all_specs:
			if spec.section == section_key:
				filtered.append(spec)
		var container: VBoxContainer = section_containers[section_key]
		_builder.build_section(
			container,
			filtered,
			_config,
			_on_parameter_value_changed
		)


## Refreshes all UI controls to match the current values stored in _config.
func sync_from_config() -> void:
	if _config != null:
		_builder.sync_from_config(_config)


## Displays a short status message in the panel and hides the label when empty.
func set_benchmark_status(message: String) -> void:
	benchmark_status_label.text = message
	benchmark_status_label.visible = not message.is_empty()


## Callback invoked by ParameterBuilder whenever the user edits any widget.
func _on_parameter_value_changed(spec: ParameterSpec, new_value: Variant) -> void:
	parameter_changed.emit(spec.property_name, new_value, spec.live_update)