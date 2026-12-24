# 带没带 · 出门决策 Agent（HarmonyOS NEXT）

> 鸿蒙 Agentic 开发课程 · 期末综合大作业  
> 一句话：出门前问一句「去实验楼要带啥」，它自己看位置、看天气、看行程，把该改的清单改好。

## 这个应用是干什么的

「带没带」不是聊天框，也不是又一本备忘录。它是装在手机里的出门前最后一道检查：

- 你输入一句人话，比如「下午去实验楼」「学英语」「今天不下雨」。带否定的天气、非地点目的（学英语/带电脑）都能处理；没听懂时会直说「清单没动」，不糊弄。
- Agent 先识别你的意图（DeepSeek 意图识别，失败自动降级本地规则），再调用 4 个本地工具：行程、位置、地点模板、设备状态；依据折叠在「为什么这么建议」里，点开才会滚出来。
- 它把模板清单按场景合并、增删，只给真正新增的物品盖「新补」章；已有物品只改理由或换分组。
- 你点「我出门了」，它把清单定格成行程提醒；定位发现你离开宿舍围栏时也会自动发通知，提示还剩几件。清单全部勾完就不再打扰你。
- 设置页可以改常备物品（加一条 / 删 / 恢复默认），也能看每个地点模板会「补什么、去掉什么」，并查看或重新申请定位与通知状态。勾选、清单、场景、行程会自动保存，重启应用不丢。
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
│   │   │   ├── LocationService.ets   定位、地理围栏判断（区分已授权/定位可用）
│   │   │   ├── NotificationService.ets 通知开关、发布与取消
│   │   │   ├── ReminderFlow.ets      出门/回宿舍统一提醒流程与反馈文案
│   │   │   └── Persistence.ets       preferences 持久化（清单/场景/行程/天气）
│   │   ├── components/               DesignTokens、PaperSurface、CheckItem
│   │   ├── pages/                    Index（出门页）、SettingsPage（设置页）
│   │   └── entryability/             EntryAbility（初始化模型配置与持久化恢复）
│   └── resources/
│       ├── base/                     图标、颜色、文案、页面路由
│       └── rawfile/
│           └── agent-config.example.json   DeepSeek 配置模板（真 key 不入库）
├── docs/                             技术实现说明、测试与验证、体验测试与优化报告、发布准备、运行截图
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
| [技术实现说明](docs/技术实现说明.md) | 架构、V2 状态管理、Agent 链路、系统能力、持久化 |
| [测试与验证](docs/测试与验证.md) | 13 个功能测试用例、边界处理与离线验证 |
| [体验测试与优化报告](docs/体验测试与优化报告.md) | 17 项问题的复现步骤、影响范围、修复方案与回归验证 |
| [发布准备](docs/发布准备.md) | 签名、打包与上架说明 |

## 安全说明

- 真实 API Key 只保存在本地 `agent-config.local.json`，已在 `.gitignore` 中排除，不会进入仓库。
- 网络请求仅在用户主动查询时发起，单次意图最多调用一次模型，并带内存缓存与并发锁。

## 开发说明

- 语言与框架：ArkTS / ArkUI，状态管理全部使用 V2（`@ComponentV2`、`@ObservedV2`、`@Trace`、`@Local`、`@Param`、`@Event`）。
- 工程版本：`compatibleSdkVersion` / `targetSdkVersion` 为 `26.0.1`，`modelVersion` 为 `5.0.0`。
- 仓库提交记录保留了从搭架子、UI、Agent 链路、系统能力到修复编译错误的全过程。
