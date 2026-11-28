class_name StateDestroy extends State

signal death_anim_finished

var death_anim_done: bool = false

func init() -> void:
    GlobalPlayerManager.player_stats.health_depleted.connect(_on_player_death)
    player.animation_player.animation_finished.connect(_on_animation_end)
    pass

func enter() -> void:
    death_anim_done = false

    player.update_animation("destroy")
    pass

func exit() -> void:
    player.sprite.modulate = Color(1, 1, 1, 1)
    pass

func _on_player_death() -> void:
    state_machine.change_state(self)

func _on_animation_end(anim: String) -> void:
    if anim == "destroy":
        death_anim_done = true
        death_anim_finished.emit()
    pass