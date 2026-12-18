extends StaticBody3D

## 测试用交互点：按 F 恢复生命，带冷却。

@export var prompt: String = "按 F 补充生命"
@export var cooldown: float = 5.0

var _cooldown_left: float = 0.0

func _ready() -> void:
	add_to_group("interactable")

func _process(delta: float) -> void:
	_cooldown_left = maxf(0.0, _cooldown_left - delta)

func get_prompt(_player: Node) -> String:
	if _cooldown_left > 0.0:
		return "补给站冷却中（%0.1f 秒）" % _cooldown_left
	return prompt

func interact(player: Node) -> void:
	if _cooldown_left > 0.0 or player == null:
		return
	if player.has_method("heal"):
		player.heal(player.max_health)
		_cooldown_left = cooldown
		print("补给站：生命已恢复")
