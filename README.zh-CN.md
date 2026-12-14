# 自由运河 · CanalSpan

[![Steam 创意工坊当前订阅人数及公开评分](https://raw.githubusercontent.com/civs6-mods/.github/main/assets/workshop/CanalSpan.zh-CN.svg)](https://steamcommunity.com/sharedfiles/filedetails/?id=3853899614) [![最新版本](https://img.shields.io/github/v/release/civs6-mods/CanalSpan?include_prereleases&sort=date&label=%E6%9C%80%E6%96%B0%E7%89%88%E6%9C%AC&color=2563a1)](https://github.com/civs6-mods/CanalSpan/releases) [![GitHub 下载量](https://img.shields.io/github/downloads-pre/civs6-mods/CanalSpan/total?label=GitHub%20%E4%B8%8B%E8%BD%BD%E9%87%8F&color=08765f)](https://github.com/civs6-mods/CanalSpan/releases)

[English](README.md) · **简体中文** · [Steam 创意工坊](https://steamcommunity.com/sharedfiles/filedetails/?id=3853899614) · [下载 0.6.2](https://github.com/civs6-mods/CanalSpan/releases/download/v0.6.2-preview/CanalSpan-0.6.2-preview.zip) · [问题反馈](https://github.com/civs6-mods/CanalSpan/issues)

**在《文明 VI》中修建跨越两格、三格陆地的运河。** 选好直线路线，交给城市生产，把整条运河作为一个工程建造和修复。

- 从独立的「长运河」入口建造 **两格、三格运河**。
- 保留原版 **单格运河**，玩家和 AI 都可以继续使用。
- 每格都有施工模型；完工后任意一格被劫掠，全条一起受损，完成一个修复项目即可恢复全条。

**0.6.2 · 单人测试版 · 需要《风云变幻》。** 纯 Lua/SQL/UI Mod，无 DLL 改动，无外部运行程序。游戏内支持简体中文和英文。

> 如果你喜欢规划更长的水道，欢迎点一个 **⭐ Star** 支持这个开源项目，谢谢！

[0.6.2 更新说明](docs/release-notes-0.6.2.md)

## 实机效果

使用独立区域的三格长运河：受损存档重载后，完成一个修复项目，三格一起恢复。截图来自游戏内测试地图。

![统一修复后，三格独立运河模型完整](docs/images/independent-three-repaired.png)

[更多截图与 0.6.0 测试范围](docs/testing-0.6.0.md)

## 安装与使用

可在 [Steam 创意工坊](https://steamcommunity.com/sharedfiles/filedetails/?id=3853899614&l=schinese)订阅，也可按下方步骤手动安装。见 [0.6.0 验证记录](docs/testing-0.6.0.md)。

1. 下载 [CanalSpan-0.6.2-preview.zip](https://github.com/civs6-mods/CanalSpan/releases/download/v0.6.2-preview/CanalSpan-0.6.2-preview.zip)，退出游戏。
2. 将包内 `CanalSpan` 文件夹放到 `Documents/My Games/Sid Meier's Civilization VI/Mods`，确认存在 `Mods/CanalSpan/CanalSpan.modinfo`。
3. 在「额外内容 → 模组」中启用游戏内名称「运河扩展 / Canal Extensions」，开单人新局。
4. 解锁运河后，在城市生产里选择「长运河」，点击高亮地块并确认路线。单格仍选择原版「运河」。

更新时替换旧的本地副本，不要同时保留相同 ID 的两份安装。包含长运河的存档需保持本 Mod 启用。安装和游玩不需要 Python 或 Node.js。

## 可以建在哪里

施工地块须是**同一城市已拥有、三环范围内的连续直线平地**。两端可以连接水域、己方市中心或已完工且未受损的普通运河或长运河。引水渠不能充当出口。

**0.6.2 预览版**会按格列出将移除的森林等地貌、可见加成资源和改良设施。选择「确认移除并开工」后一次清除，不获得砍伐或收获收益。返回选址会保留原地块。清除地貌需要相应科技，战略资源、奢侈资源、已有区域和奇观不能覆盖。使用 0.6.0 或 0.6.1 时仍需事先清空地块。

整条路线只有一个生产任务，两格、三格的基础造价分别为普通运河的 **2 倍、3 倍**。界面预估按当前普通运河报价计算，最终以实际生产队列为准。暂不支持转弯、分叉、跨城统一施工、丘陵和四格以上路线。

## 兼容范围

| 环境 | 当前范围 |
| --- | --- |
| 《风云变幻》单人 | 建造、修复、存读档及代表路线的原生通航检查通过 |
| HD v2.2 + 自由造桥 v53 | 三格开工、暂停/续建、完工和整条修复通过 |
| CQUI v3.2 + 自由造桥 v53 | 同上；续建遵循该界面的排队设置 |
| Concise UI Reloaded v1.8.2 + 自由造桥 v53 | 新布局通过；同局另建桥梁成功 |
| AI | 继续建造原版单格，不新建长运河 |
| 联机 / 热座 | 已禁用 |
| 杨广及指定原版运河的加成 | 长运河不自动继承这些能力；原有建造能力仍使用普通运河 |

表中界面组合为 0.5.1 的实测记录，0.6.2 尚未逐项重跑这些组合。以上是已测的代表组合，不代表所有 Mod 组合。自然灾害、AI 主动安排修复和所有模型邻接关系尚未验收。新建长运河的各格使用独立类型 `DISTRICT_CS_LONG_CANAL_SEGMENT`，不替换原版 `DISTRICT_CANAL`。通用区域统计仍可能按格数计数；升级前已完工的旧工程保留原生类型。

<details>
<summary>修复费用、旧存档和实现限制</summary>

测试版修复基础价为 **普通运河数据库基础 Cost × 格数 × 40%，向上取整**，再应用游戏速度等规则，不是当前时代完整建造价的 40%。每座城市有 36 个不复用的修复身份。0.3.3 及更早已完工的多格路线仍按独立运河维护，0.4.x 已记录的工程身份继续保留。

模型连接由游戏决定。已测主线路模型完整，但侧面运河没有三通模型。详见 [详细行为说明](docs/behavior.zh-CN.md) 和 [测试范围](docs/testing.md)。

</details>

## 开发与反馈

`src/CanalSpan/` 是可安装源码，`tests/` 是离线回归，`tools/` 是生成和打包工具。详见 [开发说明](docs/development.md)。

```sh
npm ci --ignore-scripts
python tests/verify.py
python tools/package.py
```

反馈问题时请提供游戏版本、启用模组、复现步骤、截图和相关日志；问题发生前的存档也有帮助。欢迎贡献翻译、测试和 Lua/UI 改进。

原创代码采用 [MIT](LICENSE)。游戏资产与截图权利归各自权利人；这是独立玩家项目，与 Firaxis、2K 官方无隶属关系。
