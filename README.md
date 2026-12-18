# Beta 2.0.0 — 第三人称武侠动作原型

本目录由 `beta-1.2.9` 复制而来，原项目未覆盖。版本已统一为 **2.0.0**：

- 目录名：`beta-2.0.0`
- `project.godot`：`config/name="Beta 2.0.0"`，`config/version="2.0.0"`
- HUD：`版本：BETA 2.0.0`
- 主场景：`res://test_map.tscn`

当前定位：单机可玩原型；联机后置；美术全部使用占位几何体/纯色/发光材质。

## 操作

| 按键 | 行为 |
| --- | --- |
| W/A/S/D | 移动（相对角色朝向） |
| Shift | 疾跑 |
| 空格 | 跳跃（原有键位保留） |
| Ctrl 或 C | 下蹲；疾跑中按下触发滑铲 |
| F | 交互（靠近补给站后按 F 恢复生命） |
| R | 技能槽 1：二向箔（3D ↔ 2D） |
| E | 技能槽 2：冲锋 |
| Q | 技能槽 3：预留（当前为空） |
| L | 手电筒（原 F 键改为 L，给交互让位） |
| Tab | 背包 |
| Esc | 设置菜单（返回游戏/改键/退出） |

## 已实现内容

### 第三人称相机
- 角色 `CharacterBody3D` → `CameraPivot` → `SpringArm3D`（4.5m，碰撞避让）→ `Camera3D`。
- 鼠标控制角色朝向和相机俯仰，带肩部偏移；初次捕获鼠标会忽略一次大位移，避免视角跳变。

### 二向箔（最小原型）
- R 键切换 3D / 2D 形态，HUD 左上角与 HUD 状态区显示当前形态。
- 2D 形态下：
  - 水平碰撞体缩窄到 0.08 × 0.08；
  - 不再与 `fence` 物理层碰撞，可直接穿过测试地图中的栅栏；
  - 模型横向压扁，视觉上变成薄片。
- 冷却 1.0 秒（文档未规定二向箔 CD，这是为切换手感设定的原型值）。
- 3D 形态下会被栅栏挡住；2D 形态可穿过。

### 冲锋
- E 键触发：沿角色朝向前方快速位移 0.25 秒，速度 26 m/s，约 6.5 米。
- 冲锋路径上的敌人受到一次伤害：基础 20 × (1 + 20%) = 24。
  - 文档只写“伤害 +20%”，没有给基础伤害；此处以 20 为基础值实现加成。
- 冷却 15 秒。
- 冲锋时显示占位刀模型，结束自动收起。

### 下蹲 / 滑铲
- 按住 Ctrl/C 下蹲，碰撞体高度从 1.8 降到 0.9，相机与角色模型同步降低。
- 疾跑中按下 Ctrl/C 进入滑铲，约 0.6 秒衰减，松开按键或离开地面后结束。
- 滑铲结束后若仍按住下蹲键，会继续保持蹲姿。

### 交互
- 玩家按距离检测 `interactable` 组中的对象，HUD 显示“按 F …”。
- 测试地图中的补给站（`SupplyStation.gd`）按 F 恢复满血，带 5 秒冷却。

### 测试地图
- `test_map.tscn`：40×40 地面、带栅栏的房间、栅栏后的敌人、补给站、两根柱子、方向光/环境光/霓虹点光。
- 栅栏与补给站上方有 `Label3D` 提示。
- 敌人使用原有的 `Enemy.gd`，已补上重力、碰撞层、无碰撞层时的死亡处理和零变换修复。

### HUD / 系统修复
- 修复了原先 `player.tscn` 内嵌一份 `UI.tscn`、主场景又放一份导致的双 HUD。
- 快捷栏改为 3 个技能槽（R/E/Q），显示图标与冷却数字。
- 生命值条、生命值文本、形态文本、交互提示、版本文字统一由 `Hud.gd` 更新。
- 将 `01_Normal.png`（实际是 Windows 光标文件）转换为真正的 128×128 PNG。因 Godot 4.6.2 在 D3D12/Mobile 下退出时会报告自定义鼠标光标纹理泄漏，`project.godot` 中暂时关闭了自定义光标设置，改用系统光标（PNG 资源仍保留）。
- 修复 `sprite_2d.gd` 中不存在的 `UI/选中光标` 节点引用（新 HUD 不再使用该脚本/光标）。
- 修复 `Enemy` 的 `set_collision_layer_value(0, false)` 错误层号。
- 改键面板保存/读取/显示改为使用 physical_keycode，和项目输入映射保持一致。
- 关闭改键面板后重新捕获鼠标。

## 运行与验证

引擎：

```powershell
$godot = 'D:\Godot\Godot_v4.6.2-stable_win64_console.exe'
```

导入与检查：

```powershell
& $godot --headless --path 'C:\Users\Administrator\Documents\beta-2.0.0' --import
& $godot --headless --path 'C:\Users\Administrator\Documents\beta-2.0.0' --check-only --script res://player.gd
& $godot --headless --path 'C:\Users\Administrator\Documents\beta-2.0.0' --quit-after 30
```

逻辑测试（57 项检查，无头）：

```powershell
& $godot --headless --path 'C:\Users\Administrator\Documents\beta-2.0.0' --script res://tests/prototype_test.gd
```

窗口运行（视觉/输入/手感验证）：

```powershell
& $godot --path 'C:\Users\Administrator\Documents\beta-2.0.0'
```

测试脚本 `tests/prototype_test.gd` 覆盖：版本号、输入映射、HUD 单实例、3 个技能槽、相机距离、3D 被栅栏挡住、2D 穿过栅栏、2D 模型压扁、冲锋位移与 24 点伤害、15 秒冷却、蹲/滑铲碰撞高度与模型高度、F 交互恢复生命、R 输入动作触发二向箔、空 Q 槽不改变形态。

## 目录变化

- 新增：`Hud.gd`、`ErxiangSkill.gd`、`ChargeSkill.gd`、`SupplyStation.gd`、`chongfeng.tres`、`icons/erxiangbo.svg`、`icons/chongfeng.svg`、`test_map.tscn`、`tests/prototype_test.gd`、`README.md`。
- 改写：`player.gd`、`player.tscn`、`UI.tscn`、`Slot.gd`、`Skill.gd`、`skill_list.tres`、`Enemy.gd`、`enemy.tscn`、`SkillIcon.gd`、`RebindUI.gd`（部分修复）。
- `project.godot`：版本、主场景、输入动作、物理层名称、TAA 关闭、光标设置调整。
- 角色场景由旧的 0.3 缩放包装节点改为标准 1.8 米 `CharacterBody3D`；旧测试场景中的玩家实例缩放/位置已同步调整。
- 旧的 `node_3d.tscn` / `node_3d (2).tscn` 保留为旧测试场景，并更新了玩家实例的缩放/位置和重复 UI 的引用；主场景已切换到 `test_map.tscn`。

## 已知限制

- 二向箔是“最小原型”：通过缩窄碰撞体 + 忽略 fence 层来表现穿栅栏，并不是真正的 2D/纸片物理。3D 状态下在窄缝内切回 3D、或在低矮空间站起时，没有做“空间不足则无法恢复”的检测。
- 敌人 AI 仍是最基础的巡逻/追击/近战，没有寻路、动画和受击反馈。
- 没有音效、动画、正式美术、攻击按键；`Q` 槽为空。
- 联机未实现（按当前方向后置）。
- `node_3d*.tscn` 是旧场景，未重新布置地图，只保证玩家实例缩放/位置和 HUD 不再重复。
- 改键面板仍只列出原有 7 个基础动作，新增的 R/E/Q、F、下蹲等动作固定在 InputMap 中。
