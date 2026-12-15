class_name DamageText extends Node2D

var travel_distance: Vector2 = Vector2(10, -20)

func start(_damage: float, _pos: Vector2, _crit: bool = false) -> void:
    if _damage == 1000000.0:
        $Label.text = "Stunned"
        $Label.set("theme_override_colors/font_color", Color(230, 230, 0))
    else:
        $Label.text = str(int(_damage))
        if _crit == true:
            $Label.set("theme_override_colors/font_color", Color(1, 0, 0))
    global_position = _pos

    travel_distance.x *= randf_range(0.5, 1.5)
    travel_distance.y *= randf_range(-1.5, 1.5)

    var duration: float = randf_range(0.75, 1.25)

    var tween: Tween = create_tween().set_parallel(true)
    tween.set_ease(Tween.EASE_IN_OUT)
    tween.set_trans(Tween.TRANS_EXPO)

    tween.tween_property(self, "global_position", global_position + travel_distance, duration)
    tween.tween_property(self, "modulate", Color(1, 1, 1, 0), duration).set_ease(Tween.EASE_OUT)

    tween.chain().tween_callback(self.queue_free)
    pass