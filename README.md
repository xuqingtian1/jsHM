# 带没带 · 出门决策 Agent（HarmonyOS NEXT）

> 鸿蒙 Agentic 开发课程 · 期末综合大作业  
> 一句话：出门前问一句「去实验楼要带啥」，它自己看位置、看天气、看行程，把该改的清单改好。

## 这个应用是干什么的

「带没带」不是聊天框，也不是又一本备忘录。它是装在手机里的出门前最后一道检查：

- 你输入一句人话，比如「下午去实验楼」「晚上回宿舍」「下雨去食堂」。
- Agent 先识别你的意图（DeepSeek 意图识别），再调用 4 个本地工具：行程、位置、常备物品、设备状态。
- 它把模板清单按场景合并、增删，告诉你「加了什么、去掉了什么、为什么」。
- 你点「我出门了」，它把清单定格成行程提醒；当定位发现你离开宿舍区域，会发通知提醒你还有几件没带。
- 界面是一张「出发牌 × 行李核对单」：深松绿票头压时钟、场景印章与巨大的剩余数字，奶油纸清单用打孔线与票头相接，信号橙只给主操作与「新补」。没有聊天框、卡片墙和通用 AI 模板。

## 工程结构

```
DaiMeiDai/
├── AppScope/                         应用级配置与图标
├── entry/src/main/
│   ├── module.json5                  能力声明、权限（模糊定位、网络）
│   ├── ets/
│   │   ├── model/                    数据与状态（V2 状态管理）
│   │   │   ├── DataTypes.ets         类型定义
│   │   │   ├── Templates.ets         地点模板、本地意图兜底解析
│   │   │   └── ChecklistStore.ets    AppState 全局状态与清单操作
│   │   ├── agent/                    Agentic 链路
│   │   │   ├── LlmClient.ets         DeepSeek 请求、缓存、单飞锁
│   │   │   ├── IntentParser.ets      意图识别与本地兜底
│   │   │   ├── ToolKit.ets           四个本地工具
│   │   │   └── AgentOrchestrator.ets 工具结果与模板合并
│   │   ├── system/                   系统能力
│   │   │   ├── LocationService.ets   定位、地理围栏判断
│   │   │   └── NotificationService.ets 通知开关与发送
│   │   ├── components/               DesignTokens、PaperSurface、CheckItem
│   │   ├── pages/                    Index（出门页）、SettingsPage（设置页）
│   │   └── entryability/             EntryAbility
│   └── resources/
│       ├── base/                     图标、颜色、文案、页面路由
│       └── rawfile/
│           └── agent-config.example.json   DeepSeek 配置模板（真 key 不入库）
├── docs/                             技术实现说明、测试与验证、发布准备、运行截图
├── 课程文档/                         选题论证、需求文档、UI 设计规范、UI 原型
└── README.md
```

## 运行方式

1. 用 DevEco Studio（API 26 / HarmonyOS 26.0.1）打开 `DaiMeiDai` 目录，等待 Sync 完成。
2. 把 `entry/src/main/resources/rawfile/agent-config.example.json` 复制为同目录下的 `agent-config.local.json`，填入自己的 DeepSeek API Key。
3. 启动模拟器（如 Mate 90 Pro）或连接真机，点击运行即可。

> 不填 key 也能用：意图识别会自动退回到本地关键词规则，其余功能完整。

## 文档索引

| 文档 | 内容 |
| --- | --- |
| [选题论证](课程文档/选题论证.md) | 为什么选「带没带」，为什么不是天气/记事本 Demo |
| [需求文档](课程文档/需求文档.md) | 用户、场景、功能清单、Agent 链路、验收标准 |
| [UI 设计规范](课程文档/UI设计规范.md) | 配色、字体、动效、组件规格、文案表 |
| [UI 原型](课程文档/UI原型.html) | 浏览器直接打开可交互的高保真原型 |
| [技术实现说明](docs/技术实现说明.md) | 架构、V2 状态管理、Agent 链路、系统能力 |
| [测试与验证](docs/测试与验证.md) | 6 个测试用例与真机截图 |
| [发布准备](docs/发布准备.md) | 签名、打包与上架说明 |

## 安全说明

- 真实 API Key 只保存在本地 `agent-config.local.json`，已在 `.gitignore` 中排除，不会进入仓库。
- 网络请求仅在用户主动查询时发起，单次意图最多调用一次模型，并带内存缓存与并发锁。

## 开发说明

- 语言与框架：ArkTS / ArkUI，状态管理全部使用 V2（`@ComponentV2`、`@ObservedV2`、`@Trace`、`@Local`、`@Param`、`@Event`）。
- 工程版本：`compatibleSdkVersion` / `targetSdkVersion` 为 `26.0.1`，`modelVersion` 为 `5.0.0`。
- 仓库提交记录保留了从搭架子、UI、Agent 链路、系统能力到修复编译错误的全过程。
