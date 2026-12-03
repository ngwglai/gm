# GM — 奈莉茜世界观 2D 剧情探索 RPG

基于小说世界观开发的 2D、多主角、剧情驱动探索 RPG。正式世界、第二阶段排练厅和 P0 原型均可游玩。

## 第一卷 · 艾琳出走

默认主场景从 E2《风筝与袭击》开始。在 E2 结算页选择「下一章 · 艾琳出走」，或从标题继续已有通关档。E3 结束后可自由探索王宫，经街口重访马尔科宅邸。

[卷一玩法](docs/volume1/README.md) · [E3 测试报告](docs/volume1/TEST-REPORT.md#e3-艾琳出走) · [实机截图](docs/volume1/screens/e3)

## 第三阶段 · 正式世界日常

从卷一标题选择「进入既有王都世界」，进入正式世界日常。靠近丽薇雅按 E，沿左上角目标完成早餐、接单、骑士团换人训练、孤儿院交付和次日休息。J 打开任务手帐，F1 进入原测试环境。

[下载 Windows x64 客户端](https://raw.githubusercontent.com/ngwglai/gm/e78c34508e03762f93d77366f26dde33f472ca2c/GM-Windows-x64.zip) · [玩法与架构](docs/world-daily-v3/README.md) · [数据接口](docs/world-daily-v3/API.md) · [验收报告与运行截图](docs/world-daily-v3/ACCEPTANCE.md)

## 正式世界地图 V1

从王都宫前广场出发，西路通奈莉茜的家，东路绕至骑士团南门，从南市向西南出城可到孤儿院。M 查看城图与当前位置，方向键或 WASD 移动，E 进门、调查或交谈，Tab 切换操作角色，R 在奈莉茜和丽薇雅靠近时启停轮椅协助，F5/F9 保存或恢复正式世界进度。

[城市与建筑图纸、技术文档](docs/world-map-v1/README.md) · [运行截图](docs/world-map-v1/screens)

## 第二阶段测试客户端

从正式世界按 **F1** 打开第二阶段排练厅。按 **E** 开始完整多人剧情，按 **F1** 选择五张测试地图、角色训练、轮椅事件或原 P0 路线。战斗时用 WASD 移动、鼠标瞄准、数字键 1–4 主动释放。P 暂停或继续演出，Esc 取消。F5/F9 保存和恢复测试进度；进行中的事件从根事件入口重演。

从仓库根目录执行 `python tests/run.py` 运行导入、启动、P0、第二阶段、世界地图、正式日常与客户端输入回归。可使用 `--godot` 指定引擎可执行文件。

[架构设计](docs/PHASE2-ARCHITECTURE.md) · [内容与接口](docs/PHASE2-API.md) · [验收报告](docs/PHASE2-TEST.md)

## P0 原型可玩内容

- 奈莉茜卧室、王宫走廊、王宫收藏廊三个相连区域。
- 三名角色使用 Image2.6 生成的 Q 版四视图图集；第二阶段舞台和卧室测试场景均使用该素材。
- E 键调查家具、物品、NPC 和门。
- 与丽薇雅、奈莉茜对话，支持简单分支和剧情标记。
- 完成递水照顾事件，触发角色后续对话变化。
- 三个手动存档槽、自动存档、自动存档读取。

角色已按人设进行初步适配；旧原型通过测试菜单继续开放。

## 技术基线

- 引擎：Godot 4.7.2 Stable Standard
- 脚本：GDScript（不使用 .NET）
- 渲染：GL Compatibility
- 画面基准：1280 × 720
- 首要平台：Windows 10/11 x86_64

## 运行项目

1. 安装 Godot 4.7.2 Standard（非 .NET 版本）。
2. 在 Godot Project Manager 中导入仓库根目录的 `project.godot`。
3. 打开项目并运行主场景。

## P0 操作方式

- 移动：WASD 或方向键
- 交互 / 推进对话：E、Enter 或 Space
- 对话选项：数字键 1–3，也可点击按钮
- 游戏菜单：Esc
- 快速保存：F5（存档槽 1）
- 快速读取：F9（存档槽 1）

## 自动构建与测试

GitHub Actions 会在游戏工程相关文件发生变化时：

1. 安装固定版本的 Godot。
2. 无头模式导入工程并检查脚本错误。
3. 运行主场景启动冒烟测试。
4. 运行存档与对话分支核心测试。
5. 导出 Windows x86_64 客户端并上传构建产物。

构建产物可在仓库 Actions 对应运行记录的 Artifacts 中下载。

## 目录约定

```text
gm/
├── .github/workflows/  # CI 与自动构建
├── assets/             # SVG 原型资源与 Image2.6 WebP 角色/头像图集
├── data/               # JSON 剧情数据
├── docs/               # 设计与开发文档
├── scenes/             # Godot 场景
├── scripts/            # GDScript
├── tests/              # 核心系统回归测试
└── project.godot       # Godot 工程入口
```

## V0.1 P0 设计边界

V0.1 暂不实现战斗、等级、装备养成、科技生产、自动化工厂和战争系统。下一阶段重点是正式人物美术、更多连通王宫区域和更丰富的剧情事件。

## 项目文档

- [V0.1 原型范围](docs/V0.1-SCOPE.md)
- [开发工作流](docs/DEVELOPMENT.md)
