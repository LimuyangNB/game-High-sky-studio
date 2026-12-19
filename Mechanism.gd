extends AnimatableBody3D

## 旋转机关：可被“赛博点穴·断流”定住 2 秒，便于通过沙盒解谜。

@export var spin_speed: float = 1.2
@export var freeze_time: float = 2.0

@onready var status_label: Label3D = get_node_or_null("StateLabel") as Label3D

var _frozen_left: float = 0.0

func _ready() -> void:
	add_to_group("mechanisms")

func _physics_process(delta: float) -> void:
	if _frozen_left > 0.0:
		_frozen_left = maxf(0.0, _frozen_left - delta)
		if status_label != null:
			if _frozen_left > 0.0:
				status_label.text = "定住 %.1fs" % _frozen_left
				status_label.visible = true
			else:
				status_label.visible = false
	else:
		rotate_y(spin_speed * delta)

func apply_duanliu() -> void:
	_frozen_left = freeze_time
	if status_label != null:
		status_label.text = "定住 %.1fs" % _frozen_left
		status_label.visible = true

func is_frozen() -> bool:
	return _frozen_left > 0.0
