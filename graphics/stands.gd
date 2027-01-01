extends Node3D

# Positions below are metres from the inside edge of each grandstand.
const STEEL := Color("364552")
const DECK := Color("535e65")
const EDGE := Color("a8b0ad")
const CROWD := ["25293c", "922f36", "163c60", "c0bdb0", "354955", "c58a36", "446587", "245548"]
const SKIN := ["925b41","b98264","cf9b76","6b4131"]
var rng := RandomNumberGenerator.new()
var batches := {}
var detail: Array[MultiMeshInstance3D] = []
var people: Array[MultiMeshInstance3D] = []

func _ready() -> void:
	rng.seed = 8314
	for end in [true, false]:
		for side in [-1, 1]:
			var anchor := Node3D.new()
			anchor.position = Vector3(0,0,-7 if side == -1 else 56) if end else Vector3(38*side,0,24.5)
			anchor.rotation.y = (0.0 if side == -1 else PI) if end else -side * PI * 0.5
			add_child(anchor)
			build_section(8 if end else 6)
			flush(anchor)
	for x in [-35,35]:
		for z in [-5,54]:
			var base := Vector3(x,0,z)
			for s in [-1,1]:
				beam(base+Vector3(s*0.6,0,0),base+Vector3(s*0.35,23,0),0.16,STEEL)
				for i in 11:
					beam(base+Vector3(s*0.42,i*2,0),base+Vector3(-s*0.42,i*2+2,0),0.062,DECK)
			var yaw := atan2(-x,24.0-z)
			var turn := Basis(Vector3.UP,yaw)
			var head := base+Vector3.UP*23
			part(head,Vector3(5.2,2.8,0.28),STEEL,"shell",turn)
			for i in 10:
				for j in 5:
					part(head+turn*Vector3((i-4.5)*0.51,(j-2)*0.54,0.18),Vector3(0.41,0.38,0.13),Color("fff6d8"),"lamp",turn)
	flush(self)

func part(p: Vector3, size: Vector3, color: Color, group := "shell", rotation_basis := Basis.IDENTITY) -> void:
	if not batches.has(group): batches[group] = []
	batches[group].append([Transform3D(rotation_basis.scaled_local(size),p),color])

func beam(a: Vector3,b: Vector3,width: float,color: Color) -> void:
	part((a+b)*0.5,Vector3(width,a.distance_to(b),width),color,"shell",Basis(Quaternion(Vector3.UP,a.direction_to(b))))

func build_section(blocks: int) -> void:
	var span := blocks*9.6
	part(Vector3(0,0.65,0),Vector3(span,1.3,0.42),STEEL)
	part(Vector3(0,1.31,0),Vector3(span,0.08,0.52),EDGE)
	part(Vector3(0,9.05,-15.7),Vector3(span,5.4,0.26),STEEL)
	part(Vector3(0,11.8,-8.5),Vector3(span+0.2,0.18,15.6),DECK)
	part(Vector3(0,11.54,-0.7),Vector3(span,0.57,0.16),STEEL)
	part(Vector3(0,11.3,-0.59),Vector3(span,0.065,0.1),Color("d6ad60"))
	# Glazed commentary booths and canopy purlins.
	for j in 8:
		part(Vector3(0,11.65,-1.8-j*1.91),Vector3(span,0.19,0.12),STEEL)
	for j in blocks*4:
		var pos := Vector3(j*2.4-span*0.5+1.2,10.0,-15.48)
		part(pos,Vector3(2.32,1.53,0.12),Color("213546") if j%3 else Color("304353"))
		part(pos+Vector3.UP*0.32,Vector3(2.38,0.04,0.15),DECK)
	part(Vector3(0,9.19,-15.16),Vector3(span,0.18,0.75),EDGE)
	for row in 18:
		var height := 1.38+row*0.396
		var depth := -0.85-row*0.82
		part(Vector3(0,height-0.22,depth),Vector3(span,0.44,0.83),DECK)
		for block in blocks:
			var x := block*9.6-span*0.5
			for step in 2:
				part(Vector3(x+0.62,height+step*0.198,depth+0.2-step*0.41),Vector3(1.22,0.072,0.41),EDGE)
				part(Vector3(x+0.62,height+0.041+step*0.198,depth+0.38-step*0.41),Vector3(1.2,0.02,0.047),Color("dfb857"))
			for seat in 16:
				var p := Vector3(x+1.51+seat*0.519,height,depth)
				var blue := Color("2a5776") if (row/3+block)%2 else Color("15334c")
				part(p+Vector3(0,0.57,-0.21),Vector3(0.46,0.41,0.072),blue,"seat",Basis(Vector3.RIGHT,-0.14))
				part(p+Vector3(0,0.395,0),Vector3(0.46,0.068,0.39),blue,"seat")
				if rng.randf() < 0.69: spectator(p)
	for i in blocks+1:
		var x := i*9.6-span*0.5
		beam(Vector3(x,0,-15.5),Vector3(x,11.8,-15.5),0.22,STEEL)
		beam(Vector3(x,9.75,-15.5),Vector3(x,11.36,-0.72),0.13,EDGE)
		for j in 12:
			var z := -1.0-j*1.2
			beam(Vector3(x,11.31-j*0.13,z),Vector3(x,11.76,z-0.98),0.074,EDGE)
			part(Vector3(x,11.5,z),Vector3(0.11,0.11,1.3),EDGE)
		if i == blocks: continue
		beam(Vector3(x+0.62,2.23,-0.4),Vector3(x+0.62,9.12,-14.81),0.043,EDGE)
		for j in 6:
			var p := Vector3(x+0.62,1.38+j*1.188,-0.55-j*2.46)
			beam(p,p+Vector3.UP*0.88,0.04,EDGE)
		# Alternating geometric LED hoardings. No lettering or sponsorship.
		var board := Vector3(x+4.8,0.58,1.64)
		var ink := Color("154754") if i%2 else Color("192644")
		part(board,Vector3(9.54,1.04,0.13),ink)
		for j in 17:
			var mark := board+Vector3(-4.25+j*0.525,0,0.075)
			var color := Color("b7cfbf") if (j/3)%2 else Color("ce864e")
			part(mark,Vector3(0.20,0.59,0.02),color,"graphic",Basis(Vector3.BACK,0.52))
		for j in 5:
			part(Vector3(x+1+j*1.9,11.2,-0.61),Vector3(1.45,0.09,0.12),Color("ffedd8"),"lamp")

func spectator(p: Vector3) -> void:
	var h := rng.randf_range(0.46,0.62)
	var shirt := Color(CROWD[rng.randi_range(0,CROWD.size()-1)])
	var lean := rng.randf_range(-0.14,0.14)
	var body := p + Vector3(lean*0.25,0.39+h*0.5,0.02)
	part(body,Vector3(0.39,h,0.25),shirt,"body",Basis(Vector3.BACK,-lean))
	var head := p+Vector3(lean*0.52,0.49+h,0.05)
	part(head,Vector3(0.18,0.23,0.19),Color(SKIN[rng.randi_range(0,3)]),"head")
	part(head+Vector3(0,0.072,-0.01),Vector3(0.19,0.12,0.2),Color("251e1b"),"hair")
	for side in [-1,1]:
		part(p+Vector3(side*0.105,0.24,0.26),Vector3(0.125,0.44,0.16),Color("202836"),"limb")
		part(body+Vector3(side*0.193,-0.02,0.06),Vector3(0.09,0.39,0.105),shirt,"limb",Basis(Vector3.RIGHT,-0.45))

func flush(parent_node: Node3D) -> void:
	for group in batches:
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.use_colors = true
		var rounded: bool = group in ["head","body","hair"]
		if rounded:
			var shape := SphereMesh.new()
			shape.radius = 0.5
			shape.height = 1.0
			shape.radial_segments = 6
			shape.rings = 2
			mesh.mesh = shape
		else:
			mesh.mesh = BoxMesh.new()
		var items: Array = batches[group]
		mesh.instance_count = items.size()
		for i in items.size():
			mesh.set_instance_transform(i,items[i][0])
			var color: Color = items[i][1]
			# Approximate shade below the canopy without casting thousands of shadows.
			if group in ["head","body","hair","limb","seat","shell"]:
				var height: float = items[i][0].origin.y
				color = color.darkened(lerpf(0.16,0.58,smoothstep(1.0,9.2,height)))
			mesh.set_instance_color(i,color)
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = mesh
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.78
		if group == "lamp": material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		batch.material_override = material
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if group in ["hair","limb"]: detail.append(batch)
		if group in ["seat","body","head","graphic"]: people.append(batch)
		parent_node.add_child(batch)
	batches.clear()

func set_level(level: int) -> void:
	for batch in people: batch.visible = level >= 1
	for batch in detail: batch.visible = level >= 2
