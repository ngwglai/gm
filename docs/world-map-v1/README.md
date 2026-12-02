# 世界地图 V1 · 设计审查
基线为 main 的 d795220。图纸使用统一的方格尺寸；北在上，室外原点为城市图左上，室内各自以建筑占地左上为原点。地图逻辑单位和 Godot 2D 像素一比一。一格 32 px。城市为 8640 × 5760 px，约 6.75 × 8 个基准画面。室内按占地原尺寸展开。

[城市总平面](city.svg) · [四合院](courtyard.svg) · [行政宫殿](palace.svg) · [骑士团](knights.svg) · [孤儿院](orphanage.svg)

## 路网与建筑
宫殿南门正对广场。广场西路通住宅，东路绕过骑士团西墙到达南侧集合入口。南市以西的郊道绕过孤儿院东侧，抵达南门。城墙在道路交点设门；场地边缘用林带、围墙与田埂收口。主干道宽 6 格，支路宽 4 格。宫门至孤儿院按图沿道路中心线约 7100 px，步行约 46 秒。

|建筑 / 唯一门 ID|室外占地 (x,y,w,h)，格|室外返回点，px|室内场景 ID|室内落点，px|
|---|---|---|---|---|
|courtyard / courtyard.south|30,39,54,42|1824,2640|courtyard_interior|864,1296|
|palace / palace.south|101,20,76,52|4448,2352|palace_interior|1216,1616|
|knights / knights.south|188,82,68,52|7104,4336|knights_interior|1088,1616|
|orphanage / orphanage.south|14,125,56,44|1344,5456|orphanage_interior|896,1360|

四门均位于南墙中点，门内外各退 48 px，进入朝北 (0,-1)，离开朝南 (0,1)。返回点表使用角色锚点。入口通过主动交互触发；从门内退出后可再次按键进入。门前预留 4 × 4 格净空给转身和随行人员。

## 通行与布置
- 四合院从南门穿过前院进入环廊。会客厅位于门侧，北房卧室的床靠外墙，床前预留 6 × 5 格演出区。洗衣房以西廊连通晾晒区与后院。
- 宫殿前殿两侧留出纵廊。朝会大厅设两列站班位与 4 格中轴，通正殿，也可从侧廊进入内廷横廊。文书、档案及财务走西廊，饮食和住宿走东廊。
- 骑士团的中央训练场含集合区，器械与武器维护集中在西翼，宿舍与洗浴在东翼。床铺纵向成组，保留 3 格中央通道。
- 孤儿院教室和活动室开向内院，宿舍置于北翼。院门与活动场之间设低围栏和错位入口，南翼厨房从内侧服务廊收货。家具碰撞仅覆盖落地部分；花园、菜园和晾晒区域可从廊道进入。

## 运行尺度与接口约定
- 1280 × 720，GL Compatibility，正交俯视，Camera2D.zoom=(1,1)。地图切换期间用短淡出入遮蔽摄像机重新定位。探索相机以当前控制角色为目标，事件期间尊重 Session 的 camera_target 和 Camera 命令，按半视口限制中心。
- 复用 CharacterArt 的 32 × 36 源帧及 62 × 72 绘制框。沿用第二阶段行走 155、跑步 235 px/s；同一移动逻辑处理室内外。参考 P0 的脚部胶囊半径 9、高 30、中心偏移 (0,8)，交互半径 64。普通门洞净宽 3 格，主廊至少 3 格。
- Party 当前把移动限制在测试台 Rect2(80,145,1120,440)，推行者与乘员相隔 22 px。正式地图需注入当前地图边界和碰撞查询，按实际位移计算消耗，对推行者与乘员同时检查扫掠体积；剧情 Move 也使用当前地图边界。
- WorldManager 负责解析门、预加载目的地、验证落点、冻结输入、切换场景与恢复队形。切换失败时保留原场景和 Party。地砖、墙体、屋顶、家具、植被与遮挡前景分别制作；家具调查和门共用交互入口。绘制按脚点排序。
- 同一 Session 持有 Party、角色、Event Runner 与旗标。正式地图加入 Session 地图索引。存读沿用 save_progress/load_progress 和事件检查点机制，保留场景 ID、角色坐标与朝向、相机目标、推行关系。旧地图 ID 与旧存档走现有恢复路径。
- 实施验收从实际步行、门口落点、墙角与家具碰撞开始，再覆盖轮椅双人通行、剧情镜头、室内外读档、五张 Test 地图与 P0 入口。Windows 构建和启动沿用仓库工作流。

## 工程与扩展

正式启动场景为 `world/world.tscn`。独立场景保存在 `world/outdoor` 与 `world/buildings/<建筑>/interior.tscn`，可在 Godot 编辑器中逐件调整。地面用可重复纹理，建筑和家具用独立 Sprite2D；脚点参与同一套 Y 排序。房间范围通过节点的 room 与 area 元数据登记。地图像素尺寸由根节点 extent 定义。

给家具附上 `world/components/fixture.gd`，配置 local_footprint 和 local_interaction。两者随节点平移、缩放。action 取 inspect 时 detail 给出调查内容，取 door 时 detail 引用唯一门 ID。新建筑在 `world/world_data.json` 登记出口与室内落点；WorldManager 用建筑 ID 解析独立场景路径。切换前在目标场景校核队形的脚部净空，失败则保留原图。

正式世界沿用 Party.move，传入地图的扫掠碰撞解析器。室内外统一使用包围原胶囊的 18 × 30 px 脚部矩形，双人推行的扫掠高度为 52 px。Session 的地图准备回调用于普通进门、剧情 SceneChange 与检查点回滚。正式世界存档写入 exploration.json，测试台使用原 phase2.json，P0 继续使用原有槽位。

## 分阶段记录

|阶段|交付|提交 / CI|
|---|---|---|
|0|城市、四座建筑图纸与比例，经确认后进入实施|[cf7cfc1](https://github.com/ngwglai/gm/actions/runs/46829854813)|
|1|连续室外、四处外观、入口、碰撞和镜头|[caa11b4](https://github.com/ngwglai/gm/actions/runs/46831518393)|
|2|四合院与生活设施|[b882a61](https://github.com/ngwglai/gm/actions/runs/46831734706)|
|3|宫殿朝堂、行政西廊、生活东廊|[92baf55](https://github.com/ngwglai/gm/actions/runs/46831796540)|
|4|骑士团训练场、装备区与生活翼|[84c3c70](https://github.com/ngwglai/gm/actions/runs/46831803789)|
|5|孤儿院生活教育区与活动庭院|[d94da1d](https://github.com/ngwglai/gm/actions/runs/46831811469)|
|6|四门联调、房间连通搜索、存档、演出回滚、实机截图与客户端构建|[验收报告](TEST.md) · [分支 CI](https://github.com/ngwglai/gm/actions/workflows/windows-build.yml?query=branch%3Afeature%2Fworld-map-v1)|
