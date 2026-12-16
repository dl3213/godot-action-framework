class_name HitBox extends Area2D

signal hit_landed(target: Node, damage: float)
signal hit_resolved(target: Node, damage: float, feedback: Dictionary)
signal contact_detected(target: Node)

@export var damage: float = 10.0
@export var knockback: Vector2 = Vector2(50, -20)

var segment_ledger: bool = true
var contact_only: bool = false
var guard_current_shapes: bool = false
var _segment_active: bool = false
var _segment_key: String = ""
var _segment_targets: Dictionary = {}
## 身体用实时provider；独立弹/对象用生成时快照，避免换装后串上下文。
var feedback_provider: Callable
## 只在命中通过门禁后计算当前目标的倍率，不写回同一攻击段共享的 damage。
var target_multiplier: Callable
var feedback_snapshot: Dictionary = {}
var last_hit_feedback: Dictionary = {}

func capture_feedback(target: HurtBox) -> Dictionary:
	var value: Dictionary = feedback_provider.call() if feedback_provider.is_valid() else feedback_snapshot
	last_hit_feedback = value.duplicate(true)
	last_hit_feedback["point"] = (global_position + target.global_position) * 0.5
	return last_hit_feedback


func set_attack_segment(active: bool, key: String) -> void:
	_segment_active = active
	if active and key != _segment_key:
		_segment_key = key
		_segment_targets = {}


## 仅供同一攻击拆成身体与飞行判定时使用。任何一方开始下一段即自动分离。
func share_current_segment(other: HitBox) -> void:
	if segment_ledger and _segment_active and other.segment_ledger and other._segment_active:
		_segment_targets = other._segment_targets


## 持续攻击帧进入下一次多段判定。沿用当前形状，不能把上一轮目标直接算作命中。
func sample_next_pulse() -> void:
	if not segment_ledger or not _segment_active:
		return
	_segment_targets = {}
	sample_attack_segment()


func accept_segment_hit(target: Node, ignore_guard: bool = false) -> bool:
	if is_queued_for_deletion() or target.is_queued_for_deletion(): return false
	if ignore_guard:
		if segment_ledger:
			_segment_targets[target.get_instance_id()] = true
		return true
	if guard_current_shapes and not _intersects_target(target):
		return false
	if not segment_ledger:
		return true
	if not _segment_active or _segment_targets.has(target.get_instance_id()):
		return false
	_segment_targets[target.get_instance_id()] = true
	return true


func _intersects_target(target: Node) -> bool:
	# area_entered/overlap缓存可能来自上一物理帧；先核当前形状，避免换段/取消后误击。
	for attack: Node in get_children():
		if not attack is CollisionShape2D or attack.disabled or attack.shape == null:
			continue
		for hurt: Node in target.get_children():
			if hurt is CollisionShape2D and not hurt.disabled and hurt.shape != null:
				if attack.shape.collide(attack.global_transform, hurt.shape, hurt.global_transform):
					return true
	return false


func _physics_process(_delta: float) -> void:
	sample_attack_segment()


func sample_attack_segment() -> void:
	if not segment_ledger or not _segment_active:
		return

	var space := get_world_2d().direct_space_state
	for child: Node in get_children():
		if not child is CollisionShape2D or child.disabled or child.shape == null:
			continue
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = child.shape
		query.transform = child.global_transform
		query.collision_mask = collision_mask
		query.collide_with_areas = true
		query.collide_with_bodies = false
		for result: Dictionary in space.intersect_shape(query,128):
			var area: Node = result.collider
			if area is HurtBox and (area.collision_mask & collision_layer) != 0:
				var key_before := _segment_key
				area.receive_hit(self)
				if _segment_key != key_before or not _segment_active:
					return # 接触可能触发技能换段；不把旧查询结果喂给新段。
