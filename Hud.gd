extends CanvasLayer

## HUD 统一入口：生命、交互提示、消息、义眼遮罩与版本信息。

@onready var health_bar: ProgressBar = get_node_or_null("生命值条") as ProgressBar
@onready var health_label: Label = get_node_or_null("生命值文本") as Label
@onready var status_label: Label = get_node_or_null("状态提示/状态提示") as Label
@onready var prompt_label: Label = get_node_or_null("交互提示") as Label
@onready var message_label: Label = get_node_or_null("消息提示") as Label
@onready var scan_overlay: ColorRect = get_node_or_null("义眼遮罩") as ColorRect

var _message_time_left: float = 0.0
var _message_total: float = 0.01

func _ready() -> void:
	if prompt_label != null:
		prompt_label.visible = false
	if message_label != null:
		message_label.visible = false
	if scan_overlay != null:
		scan_overlay.visible = false
	if status_label != null:
		var version := str(ProjectSettings.get_setting("application/config/version", "2.1.1"))
		status_label.text = "版本：BETA %s\n【单机原型】\nWASD 移动 / Shift 疾跑 / 空格 二段轻功\nCtrl 下蹲 / C 滑铲 / L 手电\n鼠标左键 普攻 / 右键 格挡·招架\nF 交互 / Tab 技能背包 / M 地图 / V 义眼\nQ 二向箔 / E 冲锋 / R 断流 / X 钢卷 / G 钩索" % version

func _process(delta: float) -> void:
	if _message_time_left > 0.0:
		_message_time_left -= delta
		if message_label != null:
			message_label.modulate.a = clampf(_message_time_left / _message_total * 2.5, 0.0, 1.0)
		if _message_time_left <= 0.0 and message_label != null:
			message_label.visible = false

func set_health(current: float, maximum: float) -> void:
	if health_bar != null:
		health_bar.max_value = maximum
		health_bar.value = current
	if health_label != null:
		health_label.text = "玩家生命值: %d / %d" % [roundi(current), roundi(maximum)]

func set_prompt(text: String) -> void:
	if prompt_label == null:
		return
	prompt_label.text = text
	prompt_label.visible = not text.is_empty()

func show_message(text: String, duration: float = 2.5) -> void:
	if message_label == null:
		return
	message_label.text = text
	message_label.modulate.a = 1.0
	message_label.visible = true
	_message_total = maxf(0.01, duration)
	_message_time_left = duration

func set_scan_overlay(enabled: bool) -> void:
	if scan_overlay != null:
		scan_overlay.visible = enabled
