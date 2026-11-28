extends Node

const DAMAGE_TEXT = preload("res://Floors/00_Global/DamageText.tscn")

func damage_text(_damage: float, _pos: Vector2, _crit: bool = false) -> void:
    var _t: DamageText = DAMAGE_TEXT.instantiate()
    add_child(_t)
    _t.start(_damage, _pos, _crit)
    pass