class_name FlickerLight
extends OmniLight3D
## 火光闪烁：叠加两路噪声扰动亮度。

@export var base_energy: float = 2.5
@export var flicker_amount: float = 0.6
@export var speed: float = 9.0

var _t: float = randf() * 100.0


func _process(delta: float) -> void:
	_t += delta * speed
	var n := sin(_t) * 0.5 + sin(_t * 2.37 + 1.3) * 0.3 + sin(_t * 5.11) * 0.2
	light_energy = base_energy + n * flicker_amount
