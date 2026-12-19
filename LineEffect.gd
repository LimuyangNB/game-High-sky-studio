extends MeshInstance3D

## 一次性 3D 线条特效：两点之间生成细圆柱，用于墨线钩索。

var _age: float = 0.0
var _life: float = 0.2
var _mat: StandardMaterial3D

func setup(from_point: Vector3, to_point: Vector3, color: Color, radius: float = 0.025, life: float = 0.2) -> void:
	var delta := to_point - from_point
	var length := delta.length()
	if length < 0.01:
		queue_free()
		return

	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 6
	mesh.rings = 1
	self.mesh = mesh

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = color.a
	_mat = mat
	self.material_override = mat

	var up := delta.normalized()
	var reference := Vector3.UP if absf(up.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var right := up.cross(reference).normalized()
	var forward := right.cross(up).normalized()
	global_transform = Transform3D(Basis(right, up, forward), (from_point + to_point) * 0.5)
	_life = maxf(0.01, life)

func _process(delta: float) -> void:
	_age += delta
	var t := clampf(_age / _life, 0.0, 1.0)
	if _mat != null:
		_mat.albedo_color.a = (1.0 - t) * 0.95
	if _age >= _life:
		queue_free()
