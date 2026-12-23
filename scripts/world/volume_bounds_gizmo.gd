class_name VolumeBoundsGizmo
extends MeshInstance3D
## Draws a lightweight wireframe bounding box and seafloor reference grid
## matching the configured volumetric terrain dimensions (X * Y * Z * voxel_scale).

# Shared unshaded material used by the generated ImmediateMesh lines.
var _line_material: StandardMaterial3D


func _ready() -> void:
	_line_material = StandardMaterial3D.new()
	_line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line_material.vertex_color_use_as_albedo = true
	_line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_volume_size(Vector3(256.0, 192.0, 256.0))


## Rebuilds the wireframe box and bottom grid to match world_size.
func set_volume_size(world_size: Vector3) -> void:
	var half := world_size * 0.5
	var imm := ImmediateMesh.new()
	var box_color := Color(0.35, 0.82, 0.95, 0.85)
	var grid_color := Color(0.25, 0.58, 0.72, 0.35)

	imm.surface_begin(Mesh.PRIMITIVE_LINES, _line_material)

	# 8 corners of the bounding volume centered at the world origin (0, 0, 0).
	var c000 := Vector3(-half.x, -half.y, -half.z)
	var c100 := Vector3(half.x, -half.y, -half.z)
	var c101 := Vector3(half.x, -half.y, half.z)
	var c001 := Vector3(-half.x, -half.y, half.z)
	var c010 := Vector3(-half.x, half.y, -half.z)
	var c110 := Vector3(half.x, half.y, -half.z)
	var c111 := Vector3(half.x, half.y, half.z)
	var c011 := Vector3(-half.x, half.y, half.z)

	# 12 box edges: 4 bottom, 4 top, and 4 vertical pillars.
	var edges := [
		[c000, c100], [c100, c101], [c101, c001], [c001, c000],
		[c010, c110], [c110, c111], [c111, c011], [c011, c010],
		[c000, c010], [c100, c110], [c101, c111], [c001, c011],
	]
	for edge: Array in edges:
		imm.surface_set_color(box_color)
		imm.surface_add_vertex(edge[0])
		imm.surface_set_color(box_color)
		imm.surface_add_vertex(edge[1])

	# Subtle reference grid on the bottom face (y = -half.y) for depth perception.
	var steps := 8
	for i in range(1, steps):
		var t := float(i) / float(steps)
		var x := lerpf(-half.x, half.x, t)
		var z := lerpf(-half.z, half.z, t)

		# Line running along Z at fixed X.
		imm.surface_set_color(grid_color)
		imm.surface_add_vertex(Vector3(x, -half.y, -half.z))
		imm.surface_set_color(grid_color)
		imm.surface_add_vertex(Vector3(x, -half.y, half.z))

		# Line running along X at fixed Z.
		imm.surface_set_color(grid_color)
		imm.surface_add_vertex(Vector3(-half.x, -half.y, z))
		imm.surface_set_color(grid_color)
		imm.surface_add_vertex(Vector3(half.x, -half.y, z))

	imm.surface_end()
	mesh = imm