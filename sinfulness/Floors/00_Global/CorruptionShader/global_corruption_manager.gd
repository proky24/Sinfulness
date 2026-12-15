extends Node
## Turns the player's corruption into a tier and a smoothed ratio. Other systems read it or
## listen to its signals. Reaching max corruption kills the player through the normal death flow;
## player._die() then calls on_player_died(). Also adds the screen darkening layer
## (CorruptionDarkness.tscn, tuned there). Must load after GlobalPlayerManager.

signal tier_changed(old_tier: Tier, new_tier: Tier)
## Emitted once each time corruption reaches max_corruption.
signal corruption_maxed

enum Tier { BLESSED, TAINTED, CORRUPTED, ABYSSAL }

const BUFF_SOURCE: StringName = &"corruption"
const DARKNESS_SCENE: PackedScene = preload("res://Floors/00_Global/CorruptionShader/CorruptionDarkness.tscn")

## A tier starts when the ratio is above its threshold.
@export var tainted_threshold: float = 0.25
@export var corrupted_threshold: float = 0.50
@export var abyssal_threshold: float = 0.75
## A tier is left only when the ratio drops to its threshold minus this.
@export var hysteresis: float = 0.05
## How fast display_ratio follows ratio. Higher is faster.
@export var display_speed: float = 4.0

@export_group("Buffs (Corrupted and Abyssal)")
@export var corrupted_damage_multiplier: float = 1.2
## 1 luck = +1 % crit chance.
@export var corrupted_luck_bonus: float = 10.0

## corruption / max_corruption, for logic.
var ratio: float = 0.0
## ratio smoothed over time, for every visual effect.
var display_ratio: float = 0.0
var tier: Tier = Tier.BLESSED
var stats: PlayerStats

var _maxed: bool = false
var _corruption_death: bool = false


func _ready() -> void:
	bind_stats(GlobalPlayerManager.player_stats)
	add_child(DARKNESS_SCENE.instantiate())


func _process(delta: float) -> void:
	display_ratio = lerpf(display_ratio, ratio, 1.0 - exp(-display_speed * delta))
	if absf(display_ratio - ratio) < 0.001:
		display_ratio = ratio


## Follows [param new_stats] and reads its corruption at once: setup() emitted the first
## corruption_changed before this autoload existed.
func bind_stats(new_stats: PlayerStats) -> void:
	stats = new_stats
	stats.corruption_changed.connect(_on_corruption_changed)
	_on_corruption_changed(stats.corruption, stats.max_corruption)
	display_ratio = ratio


## Called by the death flow after every death. After a corruption death the player loses all
## orbs and the corruption; a normal death keeps both.
func on_player_died() -> void:
	if not _corruption_death:
		return
	_corruption_death = false
	stats.set_orbs(0)
	stats.add_corruption(-stats.corruption)
	display_ratio = ratio  # no slow fade back from the dark on the new floor


## The tier for [param value] coming from [param old_tier]: up above a threshold,
## down only at threshold - hysteresis or below.
func get_tier(old_tier: Tier, value: float) -> Tier:
	var thresholds: Dictionary[Tier, float] = {
		Tier.TAINTED: tainted_threshold,
		Tier.CORRUPTED: corrupted_threshold,
		Tier.ABYSSAL: abyssal_threshold,
	}
	var new_tier: Tier = Tier.BLESSED
	for next: Tier in thresholds:
		var threshold: float = thresholds[next]
		if next <= old_tier:
			threshold -= hysteresis
		if value > threshold:
			new_tier = next
	return new_tier


func _on_corruption_changed(corruption: float, max_corruption: float) -> void:
	ratio = corruption / max_corruption
	var old_tier: Tier = tier
	tier = get_tier(old_tier, ratio)
	if tier != old_tier:
		_update_buffs()
		tier_changed.emit(old_tier, tier)
	if corruption < max_corruption:
		_maxed = false
	elif not _maxed:
		_maxed = true
		corruption_maxed.emit()
		# Also when already dying from health 0, so nobody respawns alive at max corruption.
		_corruption_death = true
		if not stats.is_dead():
			stats.kill()


## Corrupted and Abyssal get the same damage and luck buffs; lower tiers get none.
func _update_buffs() -> void:
	if tier < Tier.CORRUPTED:
		stats.remove_buffs(BUFF_SOURCE)
		return
	var buffs: Array[StatBuff] = [
		StatBuff.new(Stats.Stat.DAMAGE, StatBuff.BuffType.MULTIPLY, corrupted_damage_multiplier),
		StatBuff.new(Stats.Stat.LUCK, StatBuff.BuffType.ADD, corrupted_luck_bonus),
	]
	stats.add_buffs(buffs, BUFF_SOURCE)
