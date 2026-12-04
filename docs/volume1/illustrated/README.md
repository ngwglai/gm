# 第一卷美术与实机验收

[Windows x64 便携版](../GM-Volume1-Windows-x64.zip) · [章节与操作](../README.md)

下表的两列均由 Godot 4.7.2 运行游戏并从视口截取，仓库中保存为 JPEG。左列基于主分支 b860c1c，右列基于本次重构。点击图片可查看原尺寸。

| 场景 | 主分支 | 本次重构 |
| --- | --- | --- |
| 标题 | [![标题](before/01-title.jpg)](before/01-title.jpg) | [![标题](final/01-title.jpg)](final/01-title.jpg) |
| 生日宴与艾琳 | [![生日宴与艾琳](before/B1.jpg)](before/B1.jpg) | [![生日宴与艾琳](final/B1.jpg)](final/B1.jpg) |
| 朝会 | [![朝会](before/C2.jpg)](before/C2.jpg) | [![朝会](final/C2.jpg)](final/C2.jpg) |
| 骑士团长决斗 | [![骑士团长决斗](before/D1.jpg)](before/D1.jpg) | [![骑士团长决斗](final/D1.jpg)](final/D1.jpg) |
| 村口水渠 | [![村口水渠](before/D2.jpg)](before/D2.jpg) | [![村口水渠](final/D2.jpg)](final/D2.jpg) |
| 宰相调查 | [![宰相调查](before/E1.jpg)](before/E1.jpg) | [![宰相调查](final/E1.jpg)](final/E1.jpg) |
| 王都 | [![王都](before/city.jpg)](before/city.jpg) | [![王都](final/city.jpg)](final/city.jpg) |
| 街口战斗 | [![街口战斗](before/battle.jpg)](before/battle.jpg) | [![街口战斗](final/battle.jpg)](final/battle.jpg) |
| 卧室剧情选项 | [![卧室剧情选项](before/dialogue-choices.jpg)](before/dialogue-choices.jpg) | [![卧室剧情选项](final/dialogue-choices.jpg)](final/dialogue-choices.jpg) |
| 存读档 | [![存读档](before/save-slots.jpg)](before/save-slots.jpg) | [![存读档](final/save-slots.jpg)](final/save-slots.jpg) |

三位主角在王都均由真实方向输入驱动并经 Tab 切换。查看 [奈莉茜向后行走](final/walk-nerisya-up.jpg)、[丽薇雅向左行走](final/walk-livia-left.jpg)、[诺娅向右行走](final/walk-noa-right.jpg)。完整截图目录另有 12 个角色与方向组合、立绘差分、孤儿院、宅邸、王都任务手帐和城图。[改造前](before/) · [改造后](final/)

## 资源取舍与接入

- **保留**。E2 宫苑与街口已有绘制底图，树干、树枝、街口摊位及越墙落点与事件坐标对应。城图导览继续按既有地图标注位置。
- **调整**。王都与四处建筑的场景文件继续持有碰撞和交互点。新建筑、植被和家具的运行时贴图适配原有画布与落脚点。第一卷的开场场景独立绘制背景，活动人物、桌椅、仪仗和目标按脚底纵坐标绘制。
- **替换**。以新生成的三位主角透明立绘、头像和行走图集替换旧的 32×36 角色帧。普通居民使用书记、照料员和信使形象。罗兰、马尔科、加雷斯、艾琳各有独立立绘、头像和地图素材。主界面、剧情对话及按键焦点沿用 Godot 控件。
- **补制**。七岁生日、丧讯、休会、重新上朝分别使用日常衣装、情绪差分或礼服。校场、旱村、办事书房、女仆住处与宅邸内室使用各自底图。风筝、礼盒、交易终端、攻击姿态和星矢贴图由对应剧情状态或技能驱动。

## 增补资源

原始 Image PNG 保存在 [art_sources/volume1](../../../art_sources/volume1/)；父目录的 .gdignore 使源图不进入 Godot 导入流程。处理脚本需要 Python、Pillow、NumPy 与 SciPy。在仓库根目录运行：

```sh
python tools/prepare_illustrations.py
godot --headless --editor --import
python tests/run.py
```

脚本按透明通道寻找图集间隙，分割人物与独立物件，裁掉透明余量，缩放为 WebP。角色图集有四行，每行依次为站立、左脚迈步、右脚迈步；行从上至下为正面、左侧、右侧、背面。单格为 192×224，脚底距单格下边缘 4 像素。给新角色增加造型时，将角色 ID、独立立绘、头像及行走资源登记在 scripts/characters/character_art.gd。剧情表情通过 volume1/chapter.gd 的 expression_for 选择，叙述行隐藏立绘。新增场景需同时对照事件目标、交互坐标和实际镜头。

以下命令在有图形显示的环境下从 Godot 视口重新采集截图。目录需要预先创建。opening 覆盖卷首至 E1，visual_client 覆盖三人移动、原型地图、存档和对话选项。world_map、daily、volume1、departure 和 aftermath 也支持 captures 参数。

```sh
mkdir -p /tmp/gm-shots
godot --fixed-fps 120 res://tests/opening.tscn -- --captures=/tmp/gm-shots
godot --fixed-fps 120 res://tests/visual_client.tscn -- --captures=/tmp/gm-shots
```

## 验证范围

本地完整回归包含项目导入、启动、卷首至 E5 的流程和检查点恢复、战斗、地图与日常系统。图形运行另行采集，地图检查到达 61 处室内区域。截图流程可跳至剧情交互点；常规回归另外执行步行和存档恢复。可复用的源图和派生头像多于当前剧情实际调用的数量。

职业 NPC 使用静态地图姿势，三位主角有四向步态。表情按现有对白制作。截图覆盖列出的关键交互，未逐帧记录所有台词、装备组合或所有窗口尺寸。Windows 包的启动检查见 PR 的 GitHub Actions，带画面的验收使用 Linux 上的 Godot。
