class_name SimulationConfig
extends Resource
## Central configuration resource shared between the UI, terrain generator,
## Boids simulation, and benchmark subsystems.

# Execution backend identifiers.
const BACKEND_CPU_MT := "cpu_mt"
const BACKEND_GPU_CS := "gpu_cs"

# UI section keys matching containers in ConfigPanel.
const SECTION_TERRAIN := "terrain"
const SECTION_BENCHMARK := "benchmark"

# Allowed voxel grid bounds along a single axis and voxel scale.
const MIN_TERRAIN_AXIS := 8
const MAX_TERRAIN_AXIS := 1024
const MIN_VOXEL_SCALE := 0.25
const MAX_VOXEL_SCALE := 8.0

# --- Terrain ---
@export var terrain_backend: String = BACKEND_GPU_CS
@export var terrain_size_x: int = 256
@export var terrain_size_y: int = 192
@export var terrain_size_z: int = 256
@export var voxel_scale: float = 1.0

# --- Benchmark ---
@export var vsync_enabled: bool = false


## Restores all configuration properties to their default values.
func reset_to_defaults() -> void:
	terrain_backend = BACKEND_GPU_CS
	terrain_size_x = 256
	terrain_size_y = 192
	terrain_size_z = 256
	voxel_scale = 1.0
	vsync_enabled = false


## Returns the physical bounding-box size of the voxel grid.
func get_world_size() -> Vector3:
	return Vector3(
		float(terrain_size_x) * voxel_scale,
		float(terrain_size_y) * voxel_scale,
		float(terrain_size_z) * voxel_scale
	)


## Converts an internal backend ID into a human-readable UI label.
static func format_backend_label(backend: String) -> String:
	match backend:
		BACKEND_CPU_MT:
			return "CPU (GDScript)"
		BACKEND_GPU_CS:
			return "GPU (Compute Shader)"
		_:
			return "-"


## Returns dropdown entries for selecting CPU vs GPU execution.
static func get_backend_options() -> Array[Dictionary]:
	return [
		{"label": "GPU - Compute Shader", "value": BACKEND_GPU_CS},
		{"label": "CPU - GDScript", "value": BACKEND_CPU_MT},
	]


## Returns declarative UI specifications for the currently enabled parameters.
static func get_parameter_specs() -> Array[ParameterSpec]:
	var backend_opts := get_backend_options()
	return [
		# --- Terrain ---
		ParameterSpec.make_option(
			SECTION_TERRAIN, "terrain_backend", "Metoda generacji",
			backend_opts, false,
			"Wybór jednostki wykonującej algorytm Marching Cubes wraz z szumem Simplex."
		),
		ParameterSpec.make_int(
			SECTION_TERRAIN, "terrain_size_x", "Szerokość terenu (oś X)",
			MIN_TERRAIN_AXIS, MAX_TERRAIN_AXIS, 8, " woks.", true,
			"Liczba wokseli wzdłuż osi X (%d–%d)." % [MIN_TERRAIN_AXIS, MAX_TERRAIN_AXIS]
		),
		ParameterSpec.make_int(
			SECTION_TERRAIN, "terrain_size_y", "Wysokość terenu (oś Y)",
			MIN_TERRAIN_AXIS, MAX_TERRAIN_AXIS, 8, " woks.", true,
			"Liczba wokseli wzdłuż osi Y (%d–%d)." % [MIN_TERRAIN_AXIS, MAX_TERRAIN_AXIS]
		),
		ParameterSpec.make_int(
			SECTION_TERRAIN, "terrain_size_z", "Długość terenu (oś Z)",
			MIN_TERRAIN_AXIS, MAX_TERRAIN_AXIS, 8, " woks.", true,
			"Liczba wokseli wzdłuż osi Z (%d–%d)." % [MIN_TERRAIN_AXIS, MAX_TERRAIN_AXIS]
		),
		ParameterSpec.make_float(
			SECTION_TERRAIN, "voxel_scale", "Rozmiar woksela",
			MIN_VOXEL_SCALE, MAX_VOXEL_SCALE, 0.25, " m", true,
			"Rozmiar pojedynczego woksela w metrach (%.2f–%.1f m)." % [MIN_VOXEL_SCALE, MAX_VOXEL_SCALE]
		),

		# --- Benchmark ---
		ParameterSpec.make_bool(
			SECTION_BENCHMARK, "vsync_enabled", "Synchronizacja pionowa (VSync)",
			true,
			"Wyłącz w trybie pomiarowym, aby nie ograniczać liczby klatek (FPS) do odświeżania monitora."
		),
	]