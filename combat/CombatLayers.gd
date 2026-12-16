class_name CombatLayers
extends RefCounted
## Assign physics layers by node role.
const PLAYER_BODY := 1      # 第1层：玩家物理体（CharacterBody2D）
const ENEMY_BODY := 2       # 第2层：敌人物理体
const PLAYER_ATTACK := 4    # 第3层：玩家攻击盒（AttackHitBox / Bullet / HitBox）
const ENEMY_ATTACK := 8     # 第4层：敌人攻击盒（HitBox）
const PLAYER_HURT := 32     # 第6层：玩家受击盒（HurtBox）
const ENEMY_HURT := 64      # 第7层：敌人受击盒（HurtBox）

## 角色 → [layer, mask]。**唯一映射表**：改层语义只改这里。
const ROLE_LAYERS := {
	"enemy_body": [ENEMY_BODY, 0],
	"enemy_hurt": [ENEMY_HURT, PLAYER_ATTACK],
	"enemy_attack": [ENEMY_ATTACK, PLAYER_HURT],
	"enemy_detect": [0, PLAYER_BODY],
	"player_body": [PLAYER_BODY, 0],
	"player_attack": [PLAYER_ATTACK, ENEMY_HURT],
	"player_hurt": [PLAYER_HURT, ENEMY_ATTACK],
	"door_trigger": [0, PLAYER_BODY],
}

## 节点名 → 角色（根节点的角色由 apply() 的 side 参数决定）
const NAME_ROLES := {
	"HurtBox": "enemy_hurt",
	"HitBox": "enemy_attack",
	"DetectionArea": "enemy_detect",
	"HitArea": "player_attack",
	"HurtArea": "player_hurt",
	"Trigger": "door_trigger",
}


## 把角色层值施加到 root 整棵子树（含 root 自身）。side ∈ "enemy"/"player"/"door"。
## 返回施加的碰撞节点数；未识别角色的碰撞节点 push_warning 并跳过（层保持 0 = 漏网可见）。
static func apply(root: Node, side: String) -> int:
	var body_role := "player_body" if side == "player" else ("door_trigger" if side == "door" else "enemy_body")
	var count := 0
	for n: Node in _walk(root):
		if not (n is CollisionObject2D):
			continue
		var role: String = String(NAME_ROLES.get(String(n.name), ""))
		if role.is_empty():
			if n == root:
				role = body_role
			else:
				push_warning("CombatLayers.apply：未识别角色的碰撞节点 '%s'（side=%s）→ 层未施加（保持 0）" % [n.name, side])
				continue
		var v: Array = ROLE_LAYERS[role]
		var co := n as CollisionObject2D
		co.collision_layer = int(v[0])
		co.collision_mask = int(v[1])
		count += 1
	return count


static func _walk(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_walk(c))
	return out
