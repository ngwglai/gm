# 配置与接口

配置入口为 `world/daily.json`，对白正文位于 `data/dialogues/dialogues.json`。所有坐标以地图像素计，时间以游戏分钟计，日期从第 1 天开始。下列片段可作为新增内容的模板。

| 配置项 | 语义 |
|---|---|
| clock.start / rate | 从第 1 天零时起算的起始分钟、每真实秒推进的游戏分钟 |
| spawn.map / party | 新游戏地图及成员 ID 到坐标的映射 |
| npcs | 稳定 ID 对应 name、skin（现有角色图集 ID）、speed（像素/秒）、event（默认对白事件）、schedule |
| quests | 稳定 ID 对应 name、requires（接受条件）、stages（依次显示的目标） |
| fixtures / activities | 家具标题到行为 ID 的映射、行为参数。未映射家具沿用原调查文字 |
| events | 事件 ID 到 Runner 命令序列 |
| triggers | 按顺序匹配，首个命中项启动一个事件 |
| hints | 空闲目标提示；进行中的任务当前阶段优先 |

## 时间、日程与行为

```json
{"op":"Clock","minutes":30,"rate":0.5,"paused":false}
```

minutes 为向前跳转的分钟数。next_day 为次日零时后的分钟 (0–1439)。rate 与 paused 可独立修改。每个居民的 schedule 按 minute 升序，按日循环，跨午夜沿用前一日最后一项。每项如 `{"minute":480,"map":"orphanage_interior","at":[860,1230]}`。活动点和门须连接到可行走地面。

```json
[
  {"op":"Schedule","id":"courier","map":"palace_interior","to":[1200,1450]},
  {"op":"Wait","flag":"meeting_over"},
  {"op":"Schedule","id":"courier"}
]
```

带 map/to 的命令临时覆盖目的地，省略两者恢复日程。覆盖在清除或事件回滚前生效，存读档保留。独立居民发起交谈使用其 event。对白命令可省略 actor，此时配置 focus 为 false，使队伍相机保持原目标。

行为支持 label、minutes、next_day、recover（资源池到回复量）及 posture（sitting）。例如新增“喝茶”时，添加 tea 行为、将家具映射至 tea，再添加 use_tea 事件 `[{"op":"Activity","id":"tea"}]`。需要演出时可在事件中组合对话、动画、切场或战斗。时长、回复及姿态在同一事件事务内应用。

## 触发与委托

```json
{"on":"talk","id":"keeper","when":{"map":"orphanage_interior","quest":"delivery","stage":1},"event":"deliver"}
```

on 为 talk（人物 ID）、use（行为 ID）或 observe（空闲观察，不填 id）。when 条件取交集，支持 map、area（房间名）、circle（at、radius）、actor（受控角色）、near（64 像素内独立居民 ID）、day、hours（两个分钟值，左闭右开，支持跨夜）、flags、quest、status、stage。缺失标记视为 false。observe 事件通常在结尾 SetFlag，并在 when 中要求该标记为 false，以限制执行次数。

```json
[
  {"op":"Quest","id":"delivery","mode":"accept"},
  {"op":"Quest","id":"delivery","mode":"advance"}
]
```

accept 检查 requires，创建第 0 阶段。advance 将目标推进一项，超过末项时完成。advance_if 附带 stage，非活动或阶段不匹配时跳过。cancel 保留记录，允许再次接受并从头开始。手帐显示当前、完成和取消的记录。UI 可调用 DailySession.update_quest、objective、stamp，或由 dispatch(kind,id) 请求匹配事件。BattleStart 可选 switch_flag，将正式世界战斗中的成功换人记录到指定标记。

扩展人员、委托和行为时请使用稳定 ID。修改已发布委托的阶段含义或删除居民时，需要在 DailySession 的版本迁移中映射旧记录。新增室内地图按 world_data.json 提供双向门锚点，并在建筑目录中提供 interior.tscn。
