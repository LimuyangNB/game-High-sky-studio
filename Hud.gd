extends CanvasLayer

## HUD 统一入口：Player 只通过这里更新界面，避免散落的节点路径。

@onready var mode_label: Label = get_node_or_null("维度指示器/模式文本") as Label
@onready var health_bar: ProgressBar = get_node_or_null("生命值条") as ProgressBar
@onready var health_label: Label = get_node_or_null("生命值文本") as Label
@onready var status_label: Label = get_node_or_null("状态提示/状态提示") as Label
@onready var prompt_label: Label = get_node_or_null("交互提示") as Label

func _ready() -> void:
	if prompt_label != null:
		prompt_label.visible = false
	if status_label != null:
		var version := str(ProjectSettings.get_setting("application/config/version", "2.0.0"))
		status_label.text = "版本：BETA %s\n【单机原型】\nWASD 移动 / Shift 疾跑\nCtrl·C 下蹲·滑铲 / 空格跳跃\nF 交互 / R 二向箔 / E 冲锋 / Q 预留\nTab 背包 / Esc 菜单 / L 手电" % version

func set_health(current: float, maximum: float) -> void:
	if health_bar != null:
		health_bar.max_value = maximum
		health_bar.value = current
	if health_label != null:
		health_label.text = "玩家生命值: %d / %d" % [roundi(current), roundi(maximum)]

func set_mode_text(text: String) -> void:
	if mode_label != null:
		mode_label.text = text

func set_prompt(text: String) -> void:
	if prompt_label == null:
		return
	prompt_label.text = text
	prompt_label.visible = not text.is_empty()
