# 内容与系统接口

## 编排指令

编辑 data/phase2/events.json。顶层键是可调用的事件 ID，值为指令数组。actor 使用角色配置键；坐标为舞台世界坐标 [x, y]，距离使用像素，时间使用秒。

| op | 字段 | 完成条件与效果 |
|---|---|---|
| Dialogue | actor, id, focus（默认 true） | 按对白 ID 播放，镜头可关注 actor。对白内容中的 portrait 和 speaker 决定头像与署名。该段结束后继续 |
| Move | actor, to, speed, mode（默认 story） | 角色抵达目标。剧情可选择 walk、run、magic 或 assist，受角色移动配置约束 |
| Face | actor, direction | 朝向指定非零方向 |
| PlayAnimation | actor, name, seconds | 播放指定动作并等待结束；测试表现沿用图集姿势 |
| Wait | seconds 或 flag，可选 equals | 到时或标记满足 |
| Camera | actor，或 to 与 seconds | 选择持续跟随对象，或插值至指定坐标 |
| Spawn / Despawn | actor 或 object；Spawn 需要 to | 设置角色在场状态，或添加／删除具名测试物件 |
| SetFlag | flag, value（默认 true） | 写入当前剧情状态 |
| Condition | flag, equals, then, else | 运行匹配分支，分支为指令数组 |
| SceneChange | id | 加载测试地图配置，清理上个场景的临时物件 |
| CharacterSwitch | actor, channel | channel 为 view、control 或 camera；战斗换人还需通过战斗许可 |
| BattleStart | actor, enemy, start, spawns, allow_switch | 以指定角色和位置开战，解锁实时输入。敌方模板见 enemies.json |
| BattleEnd | result, then | 结算或主动结束战斗，锁回剧情控制。then 是收尾事件 ID |
| PlayerControl | enabled | 改变剧情期间玩家的控制权 |
| Call / Parallel | id 或 branches | 调用子事件，或同时运行多条指令数组并等待会合 |
| Unlock / Recover | actor，Unlock 还需 id | 剧情授予所属技能，或恢复训练角色的 HP |
| Seat / Assist | Seat 使用 actor、enabled；Assist 使用 enabled，启用时需 rider、helper | 就座、邻近时组成轮椅移动组合、分离 |

以下片段可以作为一个事件数组的首条指令。focus 关闭后，镜头由同组的 Camera 控制。

```json
{"op":"Parallel","branches":[
  [{"op":"Move","actor":"livia","to":[590,365],"speed":105}],
  [{"op":"Dialogue","actor":"nerisya","id":"rehearsal_1","focus":false}],
  [{"op":"Camera","to":[610,370],"seconds":0.8}]
]}
```

完整战斗示例见 encounter → train_noa → debrief。BattleStart 返回后可以继续编排，等待自然结束使用 Wait 的 battle_finished 标记。战果存入 battle_result，取值为 victory、defeat 或显式终止时提供的结果。示例通过 Condition 选择收尾对白。

## 调用边界

| 调用 | 返回值或信号 |
|---|---|
| runner.start(id) | 空闲且事件存在时返回 true。完成、取消、失败通过 finished(id, outcome) 报告；失败细节在 error |
| runner.interrupt(true / false)、runner.cancel() | 原位暂停／继续，或退回事件入口 |
| party.select(channel, id) | 验证角色在场且存活后修改单个目标 |
| party.move(id, offset, mode) | 按实际位移支付体力，失败时返回 false |
| actor.spend(pool, amount)、actor.recover(pool, amount) | pool 为 hp、mp 或 sp；支付失败时不修改池 |
| actor.damage(amount, impulse) | 返回实际 HP 损失，发出 hit(amount)，首次死亡时发出 died |
| combat.skills.unlock(actor, id) | 验证归属，重复解锁保持幂等 |
| combat.cast(id, aim) | 战斗和控制许可生效时主动释放；aim 是世界坐标 |
| combat.skills.performed(actor, skill, effect) | 提供起点、终点、中心、方向和技能定义，供动画与特效消费 |
| session.save_progress()、session.load_progress(data) | 生成可 JSON 序列化的数据，或从检查点恢复；无效存档返回 false |

技能配置包含 owner、pool、cost、cooldown、reach、radius、damage、knockback、kind、animation、fx。kind 可取 Projectile、Line、Cone、Area、Melee、Dash。Cone 的 radius 以半角度数表示，其余类型使用像素。Area 以射程约束瞄准点，reach 为零时中心落在施法者位置。诺娅的 sprint 只移动，damage 为零。奈莉茜的 MP 消耗在每次施法时照常通过支付接口。

走廊区域配置接受 at、radius、event、once、label。进入圆形区域触发 event；事件完成时写入 once 指定的标记。重复进入与完成状态由地图运行时和剧情分别管理。
