extends TestCase
## Corruption: GlobalCorruptionManager tiers, hysteresis, corruption_maxed, display_ratio and the
## death at max corruption. Each test uses its own manager (not in the tree) bound to fresh stats.

const Manager: GDScript = preload("res://Floors/00_Global/CorruptionShader/global_corruption_manager.gd")


func test_tiers_start_above_their_thresholds() -> void:
	var manager: Node = _new_manager()
	for step: Array in [[25.0, Manager.Tier.BLESSED], [25.01, Manager.Tier.TAINTED], [50.0, Manager.Tier.TAINTED],
			[50.01, Manager.Tier.CORRUPTED], [75.0, Manager.Tier.CORRUPTED], [75.01, Manager.Tier.ABYSSAL]]:
		_set_corruption(manager, step[0])
		assert_eq(manager.tier, step[1], "at %s" % step[0])
	manager.free()


func test_going_down_needs_hysteresis() -> void:
	var manager: Node = _new_manager()
	var changes: Array = []
	manager.tier_changed.connect(func(old_tier: int, new_tier: int) -> void: changes.append([old_tier, new_tier]))
	_set_corruption(manager, 60.0)
	assert_eq(changes, [[Manager.Tier.BLESSED, Manager.Tier.CORRUPTED]], "one jump over two tiers")
	_set_corruption(manager, 46.0)
	assert_eq(manager.tier, Manager.Tier.CORRUPTED, "0.46 stays")
	_set_corruption(manager, 45.0)
	assert_eq(manager.tier, Manager.Tier.TAINTED, "0.45 drops")
	assert_eq(changes.size(), 2, "tier_changed only on real changes")
	_set_corruption(manager, 0.0)
	assert_eq(manager.tier, Manager.Tier.BLESSED)
	manager.free()


func test_corruption_maxed_once_per_reaching_max() -> void:
	var manager: Node = _new_manager()
	var count: Array[int] = [0]
	manager.corruption_maxed.connect(func() -> void: count[0] += 1)
	_set_corruption(manager, 100.0)
	_set_corruption(manager, 100.0)
	assert_eq(count[0], 1, "not again while at max")
	_set_corruption(manager, 99.0)
	_set_corruption(manager, 100.0)
	assert_eq(count[0], 2, "again after dropping below max")
	manager.free()


func test_display_ratio_follows_smoothly() -> void:
	var manager: Node = _new_manager()
	_set_corruption(manager, 50.0)
	assert_eq(manager.display_ratio, 0.0, "no jump")
	manager._process(0.1)
	assert_true(manager.display_ratio > 0.0 and manager.display_ratio < 0.5, "moving, got %s" % manager.display_ratio)
	for i: int in 100:
		manager._process(0.1)
	assert_eq(manager.display_ratio, 0.5, "snaps at the end")
	manager.free()


func test_max_corruption_kills_once_and_resets_on_death() -> void:
	var manager: Node = _new_manager()
	var stats: PlayerStats = manager.stats
	var deaths: Array[int] = [0]
	stats.health_depleted.connect(func() -> void: deaths[0] += 1)
	stats.add_orbs(7)
	stats.add_corruption(1000.0)
	assert_true(stats.is_dead(), "max corruption kills")
	for i: int in 10:
		manager._process(0.1)
	stats.add_corruption(-10.0)  # corruption changes during the death animation
	stats.add_corruption(1000.0)
	assert_eq(deaths[0], 1, "one death")
	stats.restore_all()
	manager.on_player_died()
	assert_eq(stats.orbs, 0, "all orbs lost")
	assert_eq(stats.corruption, 0.0, "corruption reset")
	assert_eq(manager.tier, Manager.Tier.BLESSED)
	assert_eq(manager.display_ratio, 0.0, "display snaps instead of fading")
	manager.on_player_died()
	stats.add_orbs(3)
	manager.on_player_died()
	assert_eq(stats.orbs, 3, "the next death is a normal one again")
	manager.free()


func test_normal_death_keeps_orbs_and_corruption() -> void:
	var manager: Node = _new_manager()
	var stats: PlayerStats = manager.stats
	stats.add_orbs(7)
	stats.add_corruption(42.0)
	var corruption: float = stats.corruption
	stats.kill()
	stats.restore_all()
	manager.on_player_died()
	assert_eq(stats.orbs, 7)
	assert_eq(stats.corruption, corruption)
	manager.free()


func test_reaching_max_while_dying_is_a_corruption_death() -> void:
	var manager: Node = _new_manager()
	var stats: PlayerStats = manager.stats
	stats.add_orbs(7)
	stats.kill()
	stats.add_corruption(1000.0)
	stats.restore_all()
	manager.on_player_died()
	assert_eq(stats.orbs, 0, "no respawn alive at max corruption")
	assert_eq(stats.corruption, 0.0)
	manager.free()


func test_buffs_follow_the_tier_with_hysteresis() -> void:
	var manager: Node = _new_manager()
	var stats: PlayerStats = manager.stats
	_set_corruption(manager, 50.0)
	assert_eq(stats.get_stat(Stats.Stat.DAMAGE), 10.0, "Tainted: no buff")
	_set_corruption(manager, 50.01)
	assert_eq(stats.get_stat(Stats.Stat.DAMAGE), 12.0, "Corrupted: 10 × 1.2")
	assert_eq(stats.get_stat(Stats.Stat.LUCK), 10.0)
	assert_eq(stats.get_crit_chance(), 0.15, "0.05 + 10 luck")
	_set_corruption(manager, 80.0)
	assert_eq(stats.get_stat(Stats.Stat.DAMAGE), 12.0, "Abyssal: same buffs, not stacked")
	_set_corruption(manager, 46.0)
	assert_eq(stats.get_stat(Stats.Stat.DAMAGE), 12.0, "0.46 keeps them")
	_set_corruption(manager, 45.0)
	assert_eq(stats.get_stat(Stats.Stat.DAMAGE), 10.0, "0.45 removes them")
	assert_eq(stats.get_stat(Stats.Stat.LUCK), 0.0)
	assert_false(stats.has_buffs(Manager.BUFF_SOURCE))
	manager.free()


func test_buffs_leave_armor_and_potion_buffs_alone() -> void:
	var manager: Node = _new_manager()
	var stats: PlayerStats = manager.stats
	var armor: Array[StatBuff] = [StatBuff.new(Stats.Stat.DAMAGE, StatBuff.BuffType.ADD, 5.0)]
	var potion: Array[StatBuff] = [StatBuff.new(Stats.Stat.DAMAGE, StatBuff.BuffType.MULTIPLY, 1.25)]
	stats.add_buffs(armor, PlayerStats.EQUIPMENT_SOURCE)
	stats.add_buffs(potion, &"berserk_potion")
	_set_corruption(manager, 60.0)
	assert_eq(stats.get_stat(Stats.Stat.DAMAGE), 22.5, "(10 + 5) × 1.25 × 1.2")
	_set_corruption(manager, 0.0)
	assert_eq(stats.get_stat(Stats.Stat.DAMAGE), 18.75, "(10 + 5) × 1.25")
	assert_true(stats.has_buffs(PlayerStats.EQUIPMENT_SOURCE))
	assert_true(stats.has_buffs(&"berserk_potion"))
	manager.free()


func test_corruption_death_removes_the_buffs() -> void:
	var manager: Node = _new_manager()
	var stats: PlayerStats = manager.stats
	stats.add_corruption(1000.0)
	assert_true(stats.has_buffs(Manager.BUFF_SOURCE))
	stats.restore_all()
	manager.on_player_died()
	assert_false(stats.has_buffs(Manager.BUFF_SOURCE))
	manager.free()


func test_darkness_starts_at_half_and_peaks_at_max() -> void:
	var darkness: CanvasLayer = load("res://Floors/00_Global/CorruptionShader/CorruptionDarkness.tscn").instantiate()
	assert_eq(darkness.get_intensity(0.0), 0.0)
	assert_eq(darkness.get_intensity(0.5), 0.0, "nothing up to 0.50")
	assert_eq(darkness.get_intensity(0.75), darkness.max_darkness / 2.0, "halfway")
	assert_eq(darkness.get_intensity(1.0), darkness.max_darkness)
	assert_eq(darkness.get_cracks(0.75), 0.0, "no cracks up to Abyssal")
	assert_eq(darkness.get_cracks(0.875), 0.5)
	assert_eq(darkness.get_cracks(1.0), 1.0)
	darkness.free()


func test_hud_uses_corrupted_sprites_from_corrupted_except_the_potion() -> void:
	var hud: CanvasLayer = get_autoload("PlayerHud")
	var stats: PlayerStats = GlobalPlayerManager.player_stats
	stats.add_corruption(-stats.corruption)
	assert_false(_is_corrupted(hud.hp_bar.texture_progress.atlas), "Blessed: normal orb")
	stats.add_corruption(60.0)  # 57.1 after durability: Corrupted
	assert_true(_is_corrupted(hud.hp_bar.texture_progress.atlas), "HP orb")
	assert_true(_is_corrupted(hud.mana_bar.texture_under), "orb frame")
	assert_true(_is_corrupted(hud.abilities_dispaly.get_node("Q").texture), "ability icon")
	assert_true(_is_corrupted(hud.get_node("Control/Node3/TextureRect").texture), "potion box")
	var potion: Texture2D = hud.displayed_potion.texture
	assert_true(potion == null or not _is_corrupted(potion), "the potion stays")
	stats.add_corruption(-stats.corruption)
	assert_false(_is_corrupted(hud.hp_bar.texture_progress.atlas), "back to normal")
	assert_false(_is_corrupted(hud.abilities_dispaly.get_node("Q").texture))


func test_afterimages_start_above_three_quarters() -> void:
	var afterimages: Node2D = load("res://Entities/Player/Scripts/player_afterimages.gd").new()
	assert_eq(afterimages.get_strength(0.70), 0.0, "none at 70 %")
	assert_eq(afterimages.get_strength(0.75), 0.0)
	assert_true(afterimages.get_strength(0.80) > 0.0, "visible at 80 %")
	assert_eq(afterimages.get_strength(1.0), 1.0)
	afterimages.free()


func test_flagged_enemies_flee_only_at_abyssal() -> void:
	var stats: PlayerStats = GlobalPlayerManager.player_stats
	var fleeing: Enemy = Enemy.new()
	fleeing.flees_when_abyssal = true
	var normal: Enemy = Enemy.new()
	stats.add_corruption(-stats.corruption)
	stats.add_corruption(63.0)  # 60 after durability: Corrupted
	assert_false(fleeing.is_fleeing(), "Corrupted: chases")
	stats.add_corruption(21.0)  # 80: Abyssal
	assert_true(fleeing.is_fleeing(), "Abyssal: flees")
	assert_false(normal.is_fleeing(), "not flagged: chases")
	stats.add_corruption(-8.0)  # 72: still Abyssal (hysteresis)
	assert_true(fleeing.is_fleeing(), "0.72 still flees")
	stats.add_corruption(-3.0)  # 69
	assert_false(fleeing.is_fleeing(), "below 0.70 chases again")
	stats.add_corruption(-stats.corruption)
	fleeing.free()
	normal.free()


func test_only_the_bat_and_skeleton_flee() -> void:
	for scene_flag: Array in [["Bat/Bat", true], ["Skeleton/Skeleton", true], ["Parent/Enemy", false],
			["ArmoredSkeleton/ArmoredSkeleton", false], ["GreatswordSkeleton/GreatSwordSkeleton", false]]:
		var path: String = "res://Entities/Enemies/%s.tscn" % scene_flag[0]
		assert_true(ResourceLoader.exists(path), path)
		if not ResourceLoader.exists(path):
			continue
		var enemy: Enemy = load(path).instantiate()
		assert_eq(enemy.flees_when_abyssal, scene_flag[1], path)
		enemy.free()


func test_eyes_glow_from_tainted_and_peak_at_max() -> void:
	var player: Node = load("res://Entities/Player/Player.tscn").instantiate()
	var sprite: Sprite2D = player.get_node("Sprite2D")
	assert_eq((sprite.material as ShaderMaterial).shader.resource_path, "res://Entities/Player/corruption_eyes.gdshader")
	assert_false(player.has_node("Interactions/CorruptionEyes"), "the prototype light is gone")
	assert_eq(sprite.get_intensity(0.0), 0.0)
	assert_eq(sprite.get_intensity(0.25), 0.0, "off up to Tainted")
	assert_true(sprite.get_intensity(0.30) > 0.0, "on in Tainted")
	assert_eq(sprite.get_intensity(1.0), 1.0)
	player.free()


func test_autoload_reads_the_player_stats() -> void:
	var manager: Node = get_autoload("GlobalCorruptionManager")
	assert_not_null(manager, "GlobalCorruptionManager autoload")
	if manager == null:
		return
	var stats: PlayerStats = GlobalPlayerManager.player_stats
	assert_eq(manager.stats, stats)
	assert_eq(manager.ratio, stats.corruption / stats.max_corruption, "startup value read in _ready")


func _new_manager() -> Node:
	var stats: PlayerStats = PlayerStats.new()
	stats.setup()
	var manager: Node = Manager.new()
	manager.bind_stats(stats)
	return manager


func _is_corrupted(texture: Texture2D) -> bool:
	return texture.resource_path.ends_with("_corrupted.png")


func _set_corruption(manager: Node, corruption: float) -> void:
	manager._on_corruption_changed(corruption, 100.0)
