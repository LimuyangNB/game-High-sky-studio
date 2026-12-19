extends Node3D

## 火把：火焰贴图、光晕、真实点光源与轻微闪烁。
## 光强与阴影由场景配置；本脚本仅负责自然的不稳定感与火焰摆动。

@export_range(0.2, 12.0, 0.1) var base_energy: float = 3.0
@export_range(0.0, 1.0, 0.01) var flicker_strength: float = 0.22
@export_range(0.1, 30.0, 0.1) var flicker_speed: float = 7.0
@export_range(0.0, 0.5, 0.01) var sway_strength: float = 0.06
@export var phase_offset: float = 0.0
@export var cast_shadows: bool = true

@onready var _light: OmniLight3D = $Light
@onready var _flame: Sprite3D = $Flame
@onready var _glow: Sprite3D = $Glow

var _time: float = 0.0
var _base_flame_scale: Vector3 = Vector3.ONE
var _base_glow_modulate: Color = Color.WHITE

func _ready() -> void:
	_light.light_energy = base_energy
	_light.shadow_enabled = cast_shadows
	if _flame != null:
		_base_flame_scale = _flame.scale
	if _glow != null:
		_base_glow_modulate = _glow.modulate

func _process(delta: float) -> void:
	_time += delta
	var phase := _time * flicker_speed + phase_offset
	var wobble := (
		sin(phase) * 0.55
		+ sin(phase * 1.91 + 2.7) * 0.30
		+ sin(phase * 0.47 + 0.6) * 0.15
	)
	if _light != null:
		_light.light_energy = base_energy * (1.0 + wobble * flicker_strength)
		# A tiny lateral jitter reads as a living flame without moving the fixture.
		_light.position.x = sin(phase * 0.83) * 0.012
		_light.position.z = cos(phase * 0.67) * 0.012
	if _flame != null:
		_flame.scale = _base_flame_scale * Vector3(1.0 + wobble * 0.025, 1.0 - wobble * 0.045, 1.0)
		_flame.rotation.z = sin(_time * 2.9 + phase_offset) * sway_strength
	if _glow != null:
		_glow.modulate = Color(
			_base_glow_modulate.r,
			_base_glow_modulate.g,
			_base_glow_modulate.b,
			clampf(_base_glow_modulate.a * (0.92 + wobble * 0.08), 0.0, 1.0)
		)
