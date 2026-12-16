class_name Cooldowns extends RefCounted
## Elapsed real time. A paused SceneTree does not stop these timers.
var _cooldowns: Dictionary = {}

func is_on_cooldown(skill_id: String) -> bool:
	var expires: int = _cooldowns.get(skill_id, 0)
	if expires <= Time.get_ticks_msec():
		_cooldowns.erase(skill_id)  # 惰性过期清理（顺带删键防泄漏）
		return false
	return true


func get_cooldown_remaining(skill_id: String) -> float:
	return maxf(0.0, (int(_cooldowns.get(skill_id, 0)) - Time.get_ticks_msec()) / 1000.0)


func start_cooldown(skill_id: String, duration: float) -> void:
	if duration > 0:
		_cooldowns[skill_id] = Time.get_ticks_msec() + int(duration * 1000)



func clear() -> void:
	_cooldowns.clear()
