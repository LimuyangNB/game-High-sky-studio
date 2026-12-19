extends StaticBody3D

## 简易可破坏掩体：被钢卷撞击后销毁。

const BILLBOARD_FX := preload("res://BillboardEffect.gd")
const SMOKE_TEX := preload("res://assets/textures/effects/kenney/smoke_08.png")

var destroyed: bool = false

func _ready() -> void:
	add_to_group("destructible")

func destroy() -> void:
	if destroyed:
		return
	destroyed = true
	var parent := get_parent()
	if parent != null:
		var fx := Sprite3D.new()
		fx.set_script(BILLBOARD_FX)
		parent.add_child(fx)
		fx.global_position = global_position + Vector3.UP * 0.2
		fx.call("setup", SMOKE_TEX, Color(0.72, 0.62, 0.48, 0.65), 0.9, 2.0, 0.45)
	queue_free()
