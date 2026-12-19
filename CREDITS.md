# 素材来源与许可 / Credits

本项目的下载素材都允许商业使用。请注意：Game-icons.net 的图标采用 **CC BY 3.0**，需要保留署名；Poly Haven 与 Kenney 资源采用 **CC0 1.0**。

## Poly Haven — CC0 1.0

- 来源：<https://polyhaven.com/>  
- 许可：<https://creativecommons.org/publicdomain/zero/1.0/>  
- 本版下载了 1K JPG 的 Diffuse / normal (nor_gl) / Roughness 贴图：

| 用途 | Poly Haven 资产 | 页面 |
|---|---|---|
| 地面（2.1.0 基线；2.1.1 主地图改用白色块，文件保留） | `concrete_floor_02` | <https://polyhaven.com/a/concrete_floor_02> |
| 砖墙（2.1.0 基线；2.1.1 主地图改用白色块，文件保留） | `brick_wall_001` | <https://polyhaven.com/a/brick_wall_001> |
| 木平台 / 掩体 | `dark_wood` | <https://polyhaven.com/a/dark_wood> |
| 金属 / 栅栏 / 机关 | `metal_plate_02` | <https://polyhaven.com/a/metal_plate_02> |
| 背包皮革（UI + 3D 背包） | `brown_leather` | <https://polyhaven.com/a/brown_leather> |

- 文件位置：`assets/textures/map/`、`assets/textures/ui/`  
- 许可说明另存于：`assets/textures/LICENSE_POLYHAVEN_CC0.txt`

## Kenney — CC0 1.0

- 资源：**Particle Pack**（技能特效/尘土/命中火花贴图）
- 页面：<https://kenney.nl/assets/particle-pack>  
- 下载镜像：<https://opengameart.org/content/particle-pack-80-sprites>  
- 许可：CC0 1.0；随包 `License.txt` 已保留在  
  `assets/textures/effects/kenney/kenney_particle_pack_LICENSE.txt`
- 使用到的 PNG：`slash_02`、`magic_02`、`magic_03`、`smoke_05`、`smoke_08`、`dirt_01`、`spark_04`、`flare_01`；另保留 `slash_04` 备用。  
- 作者署名：Kenney Vleugels（Kenney.nl）；CC0 不强制署名，这里仍保留致谢。

## Game-icons.net — CC BY 3.0

- 来源仓库：<https://github.com/game-icons/icons>  
- 项目首页：<https://game-icons.net/>  
- 许可：**CC BY 3.0**，<https://creativecommons.org/licenses/by/3.0/>  
- 许可原文已保存：`assets/icons/game-icons/LICENSE.txt`

本版图标作者与文件：

| 项目内文件 | 图标 | 作者 |
|---|---|---|
| `erxiangbo.svg` | `papers` | Lorc |
| `chongfeng.svg` | `thrust` | Felbrigg |
| `duanliu.svg` | `pulse` | Sbed |
| `steel_coil.svg` | `coiling-curl` | Lorc |
| `grapple.svg` | `grapple` | Lorc |
| `chest.svg` | `chest` | Delapouite |
| `map.svg` | `treasure-map` | Lorc |
| `attack.svg` | `sword-slice` | Lorc |
| `block.svg` | `energy-shield` | Lorc |
| `scan.svg` | `eye-target` | Delapouite |
| `jump.svg` | `jump-across` | Delapouite |

- 来源路径示例：`https://github.com/game-icons/icons/blob/master/lorc/papers.svg`  
- 修改说明：去除了原 SVG 的黑色背景路径，以便作为透明 UI/技能图标；在 Godot 中通过 `modulate` 着色。图形本身未改变。  
- 署名文字：**Icons made by Lorc, Delapouite, Felbrigg, Sbed and contributors, licensed under CC BY 3.0.**

## 2.1.1 程序化生成素材（原创，无第三方版权）

- `assets/textures/whitebox/whitebox_grid.png`：2.1.1 白色块测试网格贴图，程序化生成。
- `assets/textures/fx/torch_flame.png`、`assets/textures/fx/torch_glow.png`：火把火焰与光晕贴图，程序化生成。
- `Torch.tscn` 与 `WallTorch.tscn` 的火把模型由 Godot 基础网格（CylinderMesh/TorusMesh/SphereMesh/BoxMesh）组合，未下载第三方模型。
- 2.1.1 天空着色器、环境资源、火炬脚本为本项目原创实现；实现参考了 Godot 官方文档（见 README 的“视觉实现参考”）。

## 其余素材

- 项目内旧的 2.0 版本图标（`icons/`）、GLB 模型、旧 UI 贴图来自原项目 `beta-1.2.9` / `beta-2.0.0`，本次未新增外部许可限制；本版新下载或新增的素材均已列在上方。
