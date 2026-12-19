extends Sprite3D

## 一次性 3D 公告板特效：用于刀光、脉冲、尘烟、命中火花等。

var _age: float = 0.0
var _life: float = 0.2
var _scale_from: float = 1.0
var _scale_to: float = 1.4
var _alpha: float = 1.0

func setup(texture: Texture2D, color: Color, from_size: float, to_size: float, life: float) -> void:
	self.texture = texture
	modulate = color
	_alpha = color.a
	pixel_size = 0.005
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shaded = false
	double_sided = true
	no_depth_test = false
	_scale_from = from_size
	_scale_to = to_size
	life = maxf(0.01, life)
	_life = life
	scale = Vector3.ONE * from_size

func _process(delta: float) -> void:
	_age += delta
	var t := clampf(_age / _life, 0.0, 1.0)
	scale = Vector3.ONE * lerpf(_scale_from, _scale_to, t)
	modulate.a = _alpha * (1.0 - t)
	if _age >= _life:
		queue_free()
