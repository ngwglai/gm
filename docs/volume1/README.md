# 第一卷 E2 · 挂在树上的风筝

**GM-VS-001 验收包** · Windows x64 · 简体中文 · 单人剧情探索

[下载战斗版 Windows x64 便携包](https://github.com/ngwglai/gm/actions/runs/47026893944/artifacts/15681936110) · [旧版演示录屏（不含街口战斗）](E2-playthrough.mp4) · [查看实机截图](screens)

解压后运行 `GM-E2.exe`，选择“从卷首开始”并进入宫苑。方向键或 WASD 移动，E 调查、交谈或使用当前提示的动作。攀树和翻墙时按住画面提示的方向键，松开可以停下。街口战斗时，1 为近身打击、2 为突进、3 为回旋击，技能自动瞄准最近的袭击者；战斗中也可以用 WASD 走位。F5 保存，Esc 打开旅途手记；战斗中保存或暂停会回到本次遭遇的安全起点。再次启动时选择“继续上次旅程”。

完成后可以重访宫苑、返回标题或显式重玩本章。标题中的“进入既有王都世界”通往原有正式世界。

| 验收材料 | 内容 |
|---|---|
| [测试报告](TEST-REPORT.md) | 两条输入路线、街口战斗与失败重试、跨进程恢复、旧系统回归、Windows 验证及人工验收边界 |
| [架构与数据接口](ARCHITECTURE.md) | 设计取舍、复用关系、事件和交互表、地图、存档、后续章节扩展 |
| [本次战斗整合 PR](https://github.com/ngwglai/gm/pull/3) | 战斗系统接入、回归测试与 Windows 交付 |
| [Windows 原生构建](https://github.com/ngwglai/gm/actions/runs/47026893944) | E2 战斗回归、Windows 导出、便携 ZIP 解压与启动验证 |

![奈莉茜和诺娅在廊下交谈](screens/dialogue-return.png)
