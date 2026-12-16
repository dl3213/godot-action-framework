# Godot Action Framework

Reusable 2D action components for Godot 4. The included **Relay** scene uses the same contact, movement and timing code as the library. All visuals are drawn in GDScript. No asset packs, plugins or network services are needed.

[中文说明](#中文说明) · [Example](examples/Field.gd) · [Tests](tests/smoke.gd) · [MIT](LICENSE)

## Run Relay

Import `project.godot` in Godot 4.8 and press **F5**. Use the arrow keys to steer the mint circle, then press **Space** to dash through the five amber beacons. Walking through one does not count. The bar at the lower right refills when the dash becomes available. Press **R** to reset.

## Use the components

| Component | Integration |
| --- | --- |
| [HitBox](combat/HitBox.gd) and [HurtBox](combat/HurtBox.gd) | Add collision shapes and compatible layers. Start each distinct contact window with a new key. Listen for `hit_landed`. |
| [CombatLayers](combat/CombatLayers.gd) | Apply named roles to a subtree once its collision nodes exist. Relay uses `HitArea` and `HurtBox`. |
| [AIStateMachine](ai/AIStateMachine.gd) | Attach under the host, register [AIState](ai/AIState.gd) instances, then select the initial state. For fixed updates, disable processing and call `tick(delta)` manually. |
| [Cooldowns](common/Cooldowns.gd) | Store per-action deadlines using the engine's monotonic clock. Timers continue while the scene is paused. |
| [CombatCamera](combat/CombatCamera.gd) | Add under the active Camera2D. Call `begin(amount, milliseconds)` for an offset that restores itself. |
| [ConfigStore](common/ConfigStore.gd) and [WalkBoundary](common/WalkBoundary.gd) | Read and write UTF-8 configuration or mark a walkable edge in the editor. |

For a short contact window, sample the current shapes in a physics callback. A repeated sample with the same key will skip targets already counted. Call `sample_next_pulse()` to re-arm the window.

```gdscript
func check_contact(box: HitBox, action_id: int) -> void:
    box.set_attack_segment(true, str(action_id))
    box.sample_attack_segment()
    box.set_attack_segment(false, "")
```

## Verify a checkout

Use a Godot 4.8 executable on your PATH. The import step builds the global script class cache. Python 3 is only used for repository checks.

```sh
godot --headless --import
godot --headless --script tests/smoke.gd
python tools/check_public.py
```

Run `git config core.hooksPath .githooks` to enable the local pre-commit check. The checker inspects the complete staged tree. To propose a new source file, update the explicit paths in both `.gitignore` and `tools/check_public.py`. Review the diff for provenance and private data too. Automated pattern checks cannot determine redistribution rights.

## 中文说明

这是从实际 Godot 2D 项目中整理出的通用组件，涵盖分段碰撞去重、受击保护、冷却、状态切换、镜头反馈、配置读写和移动边界。首版附带独立的 Relay 示例。所有画面由代码绘制。

在 Godot 4.8 中导入 `project.godot`，按 **F5** 运行。用方向键移动，按 **空格** 冲过五个金色信标。普通移动不会触发收集。右下角显示冷却进度，按 **R** 重新开始。

复用时可以从 [Field.gd](examples/Field.gd) 查看节点、碰撞层和状态机的连接方式。贡献代码前请运行上面的测试。请只提交有权公开的源码，勿包含素材、导出数据、本机路径或凭据。
