# Beta 2.1.1 — 第三人称武侠游戏原型
> GODOT 游戏开发团队
> 更新日期：CHINA - BEIJING - 2026/12/19

规矩立住了，写代码才不烧心：
<img width="309" height="389" alt="捕获" src="https://github.com/user-attachments/assets/2c7b5a97-a65e-4246-8f25-58ff8ed97221" />

## 添加了一个来自 `@贰零零叁q` 的斗笠在人物头上，暂未添加相关玩法，仅装饰

本目录从 `Beta 2.1.0` 复制而来，保留 2.1.0 的玩法与操作文档；版本统一为 **2.1.1**：

- 目录：`beta-2.1.1`
- `project.godot`：`config/name="Beta 2.1.1"`，`config/version="2.1.1"`
- HUD：`版本：BETA 2.1.1`
- 主场景：`res://test_map.tscn`

当前定位：单机可玩原型；联机后置；2.1.1 重点完成环境美术、天空、白色块材质、火把与光影升级。

## 2.1.1 视觉更新（在 2.1.0 基础上新增）

- **黄昏天空**：新增程序化天空着色器 `assets/shaders/dusk_sky.gdshader`，包含太阳圆盘、日晕、冷/暖地平线渐变、多层体积感 FBM 云与随时间漂移的云层。天空同时用于背景和环境反射；太阳位置由场景中的 `DirectionalLight3D` 驱动，与场景阴影方向一致（Godot 4.6.2 实测验证）。太阳位于西北低空，默认视角抬头/左转即可看到。
- **太阳与氛围光**：低角度暖色太阳（西北方向，约 22° 仰角），PSSM 4 级阴影；冷色环境补光保持阴影中白色块的层次；使用 ACES 色调映射、Glow 辉光、指数雾与轻量后期对比/饱和度调整。渲染器继续保持 2.1.0 的 Mobile，不启用 Mobile 不支持的 SSAO/SSR/Volumetric Fog。
- **白色块测试材质**：主测试地图的地面、外围墙、门墙、栅栏房墙体、平台和角柱改用 `mat_whitebox_floor.tres` / `mat_whitebox_wall.tres` / `mat_whitebox_platform.tres`。材质使用世界三平面（world triplanar）白色网格贴图，2m 大格 + 0.5m 细分格；保留适度粗糙度与镜面反射，白盒表面可接住太阳、火把与天光。
- **火把模型与功能**：新增 `Torch.gd`、`Torch.tscn`（立式火把）和 `WallTorch.tscn`（壁挂火把）。火把包含底座/木杆/铜盆/炭火/火焰/光晕，`OmniLight3D` 投射动态阴影；`Torch.gd` 负责火焰摆动、光晕呼吸、光强闪烁与阴影开关。地图共 7 个火把：出生点两侧 2 个、门墙 2 个、栅栏房 1 个、机关区 1 个、掩体通道 1 个；其中 4 个投射动态阴影。
- **光照与反射细节**：火把、太阳、霓虹灯带和火盆炭火均有可读的发光/反射；白色块地板与金属火把盆使用 PBR 粗糙度/金属度；天空反射通过 `reflected_light_source = Sky` 生效。壁挂火把位于门墙朝出生点一侧（z=10.28），不再从墙背面漏光。
- **可读性**：3D 世界标签增加深色描边；环境/物件标签参与深度遮挡，避免从墙后透出；敌人状态/弱点与扫描标记保留穿透显示。HUD 生命值文本和交互提示增加深色描边，适配明亮白盒场景。
- **新增生成素材**：`assets/textures/whitebox/whitebox_grid.png`、`assets/textures/fx/torch_flame.png`、`assets/textures/fx/torch_glow.png` 为本版程序化生成；火把模型由 Godot 基础网格组合，不依赖新增外部模型。

视觉实现参考（Godot 4.6.2 官方文档）：

- Sky shaders：<https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/sky_shader.html>
- Environment and post-processing：<https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html>
- Environment 类参考：<https://docs.godotengine.org/en/stable/classes/class_environment.html>
- StandardMaterial3D（triplanar / PBR）：<https://docs.godotengine.org/en/stable/classes/class_standardmaterial3d.html>

## 操作

| 按键      | 行为                 |
| ------- | ------------------ |
| W/A/S/D | 移动                 |
| Shift   | 疾跑                 |
| 空格      | 跳跃 / 二段轻功          |
| Ctrl    | 下蹲                 |
| C       | 滑铲（与下蹲分离）          |
| 鼠标左键    | 普攻                 |
| 鼠标右键    | 格挡 / 招架            |
| F       | 交互（技能箱、补给站）        |
| Tab     | 技能背包 / 技能替换        |
| M       | 沙盒地图               |
| V       | 赛博义眼扫描（高亮锚点/敌人弱点）  |
| Q       | 二向箔·纸片化            |
| E       | 拔刀·冲锋              |
| R       | 赛博点穴·断流            |
| X       | 钢卷·大运压境            |
| G       | 墨线钩索               |
| L       | 手电筒（2.0 原有功能，避开 F） |
| Esc     | 设置菜单（返回/改键/退出）     |

## 技能（5 个）

默认键位按 `new.md` 的推荐方案 Q / E / R / X / G。玩家初始拥有 Q 二向箔与 E 冲锋；出生点旁的**技能箱**打开后解锁并自动装备 R 断流、X 钢卷、G 钩索。打开技能箱会自动弹出技能背包。

| 技能      | 键   | 冷却  | 实现                                                                                            |
| ------- | --- | --- | --------------------------------------------------------------------------------------------- |
| 二向箔·纸片化 | Q   | 18s | 3 秒 2D 状态；可穿栅栏、0.28m 门缝和窄缝，不能穿实心墙；2D 状态范围伤害 +30%；攻击、交互、受击会提前恢复；纸片化模型压扁并显示纸片图标                 |
| 拔刀·冲锋   | E   | 15s | 约 6.5m 快速突进；路径伤害 20×1.2=24；撞墙停止；刀光/残影特效                                                       |
| 赛博点穴·断流 | R   | 20s | 短扇形近战；给敌人挂 2.5 秒“断流”，打断其下一次技能并额外 1 秒冷却；命中机关则定住 2 秒                                            |
| 钢卷·大运压境 | X   | 30s | 沿地面滚动 8m（8m/s）；对路径敌人造成 18 伤害并击退；摧毁 3 个简易掩体；首次撞墙反弹并回滚 2m，再次撞墙或距离耗尽后消失；带“大运来了”提示；2D 纸片被钢卷掠过会被吹飞 |
| 墨线钩索    | G   | 12s | 从准星方向寻找锚点/敌人（带 25° 辅助索敌）；锚点会把自己拉近，敌人会被拉近；可打断敌人蓄力；可和二向箔一起使用                                    |

## 其他机制

- **普攻**：鼠标左键，2.2m 扇形，15 伤害，0.45s 冷却；2D 状态下会先恢复 3D。
- **格挡/招架**：按住鼠标右键格挡，0.25s 内受击为完美招架（免伤），超过窗口后普通格挡减伤 70%；2D 状态受击会恢复 3D。
- **二段轻功**：空中再按一次空格。
- **下蹲 / 滑铲**：Ctrl 只下蹲，C 在移动中触发滑铲；碰撞体、相机、模型同步压低。
- **赛博义眼**：V 开启屏幕扫描遮罩并显示敌人“弱点”、锚点“可钩索”的 3D 标记；再次按 V 关闭。
- **地图**：M 打开 2D 俯视地图，显示房间/栅栏/门缝/平台/机关/掩体/玩家/敌人/锚点/交互点；M 或 Esc 关闭。
- **技能背包**：Tab 打开；面板材质背景为皮革贴图；图标来自 Game-icons.net；把图标拖到下方 Q/E/R/X/G 槽位即可装备，HUD 槽位之间也可拖动交换。

## 测试地图

`test_map.tscn` 在 2.1.0 沙盒结构上更新为 2.1.1 白色块 + 黄昏光照版本：

- 44×44 地面、外围墙、门墙、栅栏房墙体、平台与角柱改用白色块网格材质；天空为 2.1.1 程序化黄昏云层。
- 出生点（0, 16.5）旁：技能箱（-4, 13.5）与补给站（4, 13.5）；两侧立式火把与门墙壁挂火把提供暖色光池。
- 前方 z=10 的测试墙，中间仅 0.28m 门缝（Q 纸片化通过）；门墙朝出生点一侧安装 2 个壁挂火把。
- 北侧栅栏房（x -8..8，z -14..-4），栅栏在第 4 物理层，3D 被阻挡、2D 可穿过；内有 2 个敌人和 1 个壁挂火把。
- 东侧二段轻功平台（高 2m）与钩索锚点；西侧钩索高台（高 4m）与锚点。
- 钢卷测试通道：3 个可破坏木箱掩体；机关测试区：旋转机关（R 定住）与立式火把。
- 白色块、金属/木道具、发光线条、点光源、描边 Label3D 指引、木桶等低模装饰；下载的皮革贴图与旧贴图仍保留在 `assets/textures/`。
- 2.1.0 原有的 5 技能、技能箱、背包、机关、掩体、锚点、敌人与测试布局全部保留。

## 运行与验证

引擎：Godot **4.6.2**。

```powershell
$godot = 'D:\Godot\Godot_v4.6.2-stable_win64_console.exe'

# 重新导入、刷新 class_name
& $godot --headless --path 'C:\Users\Administrator\Documents\beta-2.1.1' --import

# 语法解析检查（示例）
& $godot --headless --path 'C:\Users\Administrator\Documents\beta-2.1.1' --check-only --script res://player.gd

# 无头主场景冒烟
& $godot --headless --path 'C:\Users\Administrator\Documents\beta-2.1.1' --quit-after 30

# 逻辑与视觉配置测试：141 项检查
& $godot --headless --path 'C:\Users\Administrator\Documents\beta-2.1.1' --script res://tests/prototype_test.gd

# 窗口运行（视觉/输入/手感验证）
& $godot --path 'C:\Users\Administrator\Documents\beta-2.1.1'
```

`tests/prototype_test.gd` 覆盖：2.1.1 版本、输入映射、左上角形态移除、5 槽 HUD、技能箱与皮革背包、补给站交互、5 个技能资源、二向箔 3 秒/18 秒/穿栅栏/穿 0.28m 门缝/实心墙阻挡/AOE+30%/提前恢复、二段轻功、Ctrl/C 分离、普攻、格挡/招架、冲锋、断流打断敌人与定住机关、钢卷伤害/击退/破掩体/撞墙反弹/纸片吹飞、钩索拉拽与敌人打断、M 地图、V 义眼、Tab 背包、HUD 槽位拖放交换；以及 2.1.1 视觉配置（天空背景/Glow/雾、程序化天穹着色器、白色块地面与墙面、7 个火把、灯光/火焰/光晕、至少 4 个动态阴影火把、火把光强闪烁、世界标签描边与深度遮挡）。

## 2.1.1 目录变化（相对 2.1.0）

- 新增：`assets/shaders/dusk_sky.gdshader`、`assets/materials/sky_dusk_material.tres`、`assets/sky/dusk_sky.tres`、`assets/environment/dusk_environment.tres`、`mat_whitebox_floor/wall/platform.tres`、`assets/textures/whitebox/whitebox_grid.png`、`assets/textures/fx/torch_flame.png`、`assets/textures/fx/torch_glow.png`、`mat_torch_metal/flame/glow.tres`、`Torch.gd`、`Torch.tscn`、`WallTorch.tscn`。
- 改写：`test_map.tscn`（外置环境、白色块材质、门墙火把/霓虹位置、7 个火把、标签描边与深度测试）、`project.godot`（2.1.1）、`Hud.gd`/`UI.tscn`（2.1.1 版本与 HUD 描边）、`tests/prototype_test.gd`（2.1.1 视觉检查，141 项）。
- 旧 2.1.0 纹理仍在项目内；2.1.1 的主测试场地面/墙体改用白色块材质。

## 目录变化（2.1.0 基线，相对 2.0.0）

- 新增：5 技能资源/脚本（`skill_list.tres` 二向箔、`chongfeng.tres`、`duanliu.tres`、`steel_coil.tres`、`grapple.tres`）、`BillboardEffect.gd`、`LineEffect.gd`、`SteelCoil.gd/.tscn`、`Mechanism.gd/.tscn`、`GrappleAnchor.gd/.tscn`、`DestructibleCover.gd/.tscn`、`SkillChest.gd/.tscn`、`SupplyStation.tscn`、`MapOverlay.gd`、`cyber_eye.gdshader`、`assets/` 下贴图/图标/特效/材质、`CREDITS.md`。
- 改写：`player.gd`（状态机、技能、普攻/格挡、二段跳、地图/义眼/背包交互）、`player.tscn`（3D 背包、格挡护盾、纸片标记）、`UI.tscn`（5 槽、皮革背包、地图面板、义眼遮罩、消息条、删除左上形态指示器）、`Hud.gd`、`Slot.gd`（拖放）、`Backpack.gd`、`RebindUI.gd`、`Enemy.gd`/`enemy.tscn`（技能蓄力、断流、击退、钩索拉近）、`test_map.tscn`、`project.godot`、`tests/prototype_test.gd`。
- 素材来源与许可：[CREDITS.md](CREDITS.md)。

## 已知限制

- 联机/官方服务器未实现；当前为单机原型。
- 2.1.1 仍使用 Mobile 渲染器，因此没有 SSAO、SSIL、SSR、SDFGI、体积雾；天空反射、PBR 高光、Glow、动态点光阴影与指数雾是当前视觉方案。
- 火把火焰为加色 billboard 贴图 + 光晕 + 闪烁脚本，不是粒子流体/真实体积火；火把模型由基础网格组合，没有高模雕刻。
- 日落太阳位置由 `DirectionalLight3D` 的 `LIGHT0_DIRECTION` 驱动；该方向在 Godot 4.6.2 中已通过运行时对比确认，换引擎版本后需重新确认。
- 场景使用 4 个带立方阴影的 Omni 火把 + 1 个方向光阴影；低端设备可减少 `cast_shadows` 或降低 `msaa_3d`。
- 二向箔是“碰撞体缩窄 + 忽略栅栏层 + 模型压扁”的最小实现，不是真正的 2D 物理；在极窄空间提前恢复 3D 时没有“头顶/两侧空间不足则无法恢复”的检测。
- 钢卷沿地形滚动目前通过向下射线贴合平面/平台，未做复杂斜坡物理；反弹采用方向反转 + 2m 回滚。
- 敌人 AI 只有巡逻/追击/近战/一次范围蓄力技能，没有寻路、动画与受击硬直。
- 格挡/招架、断流标记、钩索瞄准辅助是原型数值/手感，仍需实机调参。
- 地图为测试地图，不是正式关卡；`node_3d*.tscn` 是旧版测试场景，仍可加载但不包含 2.1.1 新视觉内容。
- 无正式动画、音效、角色建模；角色/敌人仍以低模/占位几何为主。
> 祝大家圣诞快乐！！！
