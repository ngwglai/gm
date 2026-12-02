# 第三阶段验收记录

基线为 feature/world-map-v1 的 c9ce1a7c6361aadbf5179459bd1286c927b06171。开发与交付使用 feature/world-daily-v3。测试使用 Godot 4.7.2.stable.official.ed1daf0bf。

## 执行结果

| 验证 | 实际结果 |
|---|---|
| 完整回归命令 `python tests/run.py` | 导入、默认场景启动、P0 核心、第二阶段、世界地图、正式日常、旧客户端输入全部通过 |
| 第二阶段 | 72 项通过，覆盖战斗、技能、事件取消与存读 |
| 世界地图 | 76 项通过，遍历 61 个室内区域和四组双向门 |
| 正式世界专项及日常 | 无头运行 63 项通过；OpenGL 图形运行加 5 张截图，68 项通过 |
| Windows x64 导出 | Windows Desktop Release，单个 PE32+ x86-64 GUI 可执行文件，内嵌 PCK |
| 导出包独立启动 | 从工程目录外运行 Godot `--headless --main-pack GM.exe --quit-after 30` 成功 |

专项测试实际执行了时间跳转、暂停、倍率与回滚，带时间/区域/角色/任务/标记的复合触发，旧档迁移和损坏阶段拒绝，信使跨地图迁移及日程覆盖的读写，以及委托前置检查、取消、重新接受、阶段推进和完成。

Windows 托管运行器也独立检出游戏提交 b964f28，执行全部工作流步骤，包括原生 Windows 客户端启动与构建产物上传，结果为 success。[查看 Windows 运行记录及产物](https://github.com/ngwglai/gm/actions/runs/46889005698)

## 客户端剧情实跑

图形运行加载正式世界场景，从配置的四合院卧室出生。测试通过地图寻路和 Party.move 步行到目标，向视口发送 E、J、C、Tab、1 等按键，使用真实的门过渡、交互、对话和技能命中。自动化加速了步行及等待；截图来自 Godot 渲染视口。行程结束时同时检查委托已完成、完成标记和第 2 天 07:00。

| 场景 | 截图 |
|---|---|
| 奈莉茜起床，丽薇雅在卧室等候 | [查看卧室](screenshots/01-waking.png) |
| 早餐后到行政宫殿，与书记交谈并查看委托 | [查看手帐](screenshots/02-commission.png) |
| 骑士团中央训练场切换诺娅，训练守卫在场 | [查看训练](screenshots/03-training.png) |
| 孤儿院照料员接收记录 | [查看交付对白](screenshots/04-delivery.png) |
| 返回四合院睡觉，进入次日 | [查看次日清晨](screenshots/05-next-day.png) |

## 复现与下载

在仓库根目录执行以下命令。截图命令使用有图形显示的环境，最后一条需要安装相同版本的 Windows 导出模板。

```sh
python tests/run.py
godot res://tests/daily.tscn -- --captures=/absolute/path/to/existing/directory
godot --headless --export-release "Windows Desktop" build/GM.exe
```

[下载本次 Windows x64 预发布客户端](https://raw.githubusercontent.com/ngwglai/gm/e78c34508e03762f93d77366f26dde33f472ca2c/GM-Windows-x64.zip)。下载分支 dist/world-daily-v3 存放独立 ZIP。已从该链接重新下载并逐字节核对，ZIP 的 SHA-256 为 `b20891d24aa4ce74aafa3be9ab8156b60eb66f7c0a8aecf2ed3b9854453abb4d`。解压运行 GM.exe。此文件 SHA-256 为 `dd16a40d3a7190616a2f865c25ad8028aaf177b54c673d9f40eaff9cc713f08b`。
