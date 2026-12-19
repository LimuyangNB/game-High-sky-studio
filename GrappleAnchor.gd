extends StaticBody3D

## 钩索锚点：位于第 5 物理层（bit 16），供玩家摄像机的准星射线命中。

func _ready() -> void:
	add_to_group("grapple_anchor")
	collision_layer = 16
	collision_mask = 0
