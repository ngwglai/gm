# GM — 奈莉茜世界观 2D 剧情探索 RPG

基于小说世界观开发的 2D、多主角、剧情驱动探索 RPG。当前仓库处于 **V0.1 基础框架原型** 阶段。

## 当前目标

先建立可持续扩展的 Godot 工程，并验证：

- 2D 场景与房间布局
- Q 版占位角色的八方向移动和碰撞
- 后续 NPC、环境交互与对话系统的工程基础
- 可重复的 Windows 客户端构建流程

当前原型包含一个卧室测试场景和可移动的占位角色。正式人物、美术资源、剧情对话、交互与存档系统会在后续里程碑逐步加入。

## 技术基线

- 引擎：Godot 4.7.2 Stable
- 脚本：GDScript（不使用 .NET）
- 渲染：GL Compatibility
- 画面基准：1280 × 720
- 首要平台：Windows 10/11 x86_64

## 运行项目

1. 安装 Godot 4.7.2 Standard（非 .NET 版本）。
2. 在 Godot Project Manager 中导入仓库根目录的 `project.godot`。
3. 打开项目并运行主场景。

## 当前原型操作

- 移动：WASD 或方向键
- 退出：Esc（由窗口系统处理）

## 自动构建

GitHub Actions 会在游戏工程相关文件发生变化时：

1. 安装固定版本的 Godot。
2. 无头模式导入并检查工程。
3. 运行短时启动冒烟测试。
4. 导出 Windows x86_64 客户端并上传构建产物。

构建产物可在仓库 Actions 对应运行记录的 Artifacts 中下载。

## 目录约定

```text
gm/
├── .github/workflows/  # CI 与自动构建
├── assets/             # 美术、音频等资源
├── docs/               # 设计与开发文档
├── scenes/             # Godot 场景
├── scripts/            # GDScript
├── data/               # 剧情、角色等数据（后续添加）
└── project.godot       # Godot 工程入口
```

## 设计边界

V0.1 暂不实现战斗、等级、科技生产和战争系统。优先完成地图、移动、交互、对话和存档基础能力，再制作奈莉茜生病卧床的短篇日常剧情。


## 项目文档

- [V0.1 原型范围](docs/V0.1-SCOPE.md)
- [开发工作流](docs/DEVELOPMENT.md)
