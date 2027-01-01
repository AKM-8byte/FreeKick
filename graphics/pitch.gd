extends Node3D

var blades: MultiMeshInstance3D
var stands := preload("res://graphics/stands.gd").new()

func _ready() -> void:
	# Replace only the old baked stands, benches and boards. Goal geometry ends at 60.
	for node in get_children():
		var label := String(node.name)
		if label.begins_with("MeshInstance3d") or label.begins_with("MultiMeshInstance3d") or label == "Node3d98":
			if label.get_slice("3d", 1).to_int() >= 61: node.hide()
	add_child(stands)
	dress_ball()
	# The chalk is now painted on both turf and blades, without raised cylinders.
	for i in range(4, 55):
		get_node("MeshInstance3d%d" % i).hide()

func apply_graphics(profile: Resource) -> void:
	stands.set_level(profile.level if profile.stadium_details else 0)
	if not profile.grass_details or profile.level == 0:
		if blades: blades.hide()
		return
	if not blades:
		blades = MultiMeshInstance3D.new()
		blades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tiles := MultiMesh.new()
		tiles.transform_format = MultiMesh.TRANSFORM_3D
		tiles.mesh = grass_tile()
		tiles.instance_count = 196
		tiles.custom_aabb = AABB(Vector3(-40,-0.2,-10), Vector3(80,0.5,70))
		blades.multimesh = tiles
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://graphics/blades.gdshader")
		blades.material_override = mat
		add_child(blades)
	blades.show()
	var radius := 7 if profile.level == 2 else 4
	var width := radius * 2
	blades.material_override.set_shader_parameter("radius", float(radius))
	blades.multimesh.visible_instance_count = width * width
	for i in width * width:
		blades.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(i % width, 0, i / width)))

func grass_tile() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 827
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 1300:
		var base := Vector3(rng.randf(), 0, rng.randf())
		var axis := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
		var half_width := axis * rng.randf_range(0.0018, 0.004)
		var color := Color(0.108, 0.19, 0.076) * rng.randf_range(0.66, 1.18)
		surface.set_normal(Vector3.UP)
		surface.set_color(Color(color.r, color.g, color.b))
		surface.add_vertex(base - half_width)
		surface.add_vertex(base + half_width)
		surface.set_color(Color(color.r * 1.51, color.g * 1.38, color.b * 1.46))
		surface.add_vertex(base + Vector3.UP * rng.randf_range(0.012, 0.026) + axis.cross(Vector3.UP) * 0.009)
	return surface.commit()

func dress_ball() -> void:
	# Replay duplicates these meshes. Leave the body, radius and transforms alone.
	var ball := get_parent().get_node_or_null("Ball")
	if not ball: return
	var leather := ShaderMaterial.new()
	leather.shader = preload("res://graphics/match_ball.gdshader")
	for part in ball.get_children():
		if part is MeshInstance3D and part.mesh is SphereMesh:
			if is_equal_approx(part.mesh.radius, 0.11):
				part.material_override = leather
			elif is_equal_approx(part.mesh.radius, 0.042):
				part.hide()
