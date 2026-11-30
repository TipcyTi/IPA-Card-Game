# 悠悠牌 · YOUYOU CARDS

极简黑白风的 iOS 卡牌自走棋，复刻《穿越火线：枪战王者》里的「悠悠牌」核心玩法；对手是 AI 指挥官，通过 **OpenAI 兼容协议**接入任意大模型，也可以离线用本地策略对战。

- 纯黑 / 白 / 灰单色界面，无彩色、无解释性提示文字
- 商店运营 → 三连合成 → 装备武装 → 阵营羁绊 → 自动战斗 → 血量结算
- 1v1 对战 AI；第 4、8 回合插入 PVE「怪物来袭」
- 原生 SwiftUI，无第三方依赖、无 WebView、无打包图片素材（图标除外）
- GitHub Actions 自动构建**未签名 IPA**，自签安装

| 备战 | 战斗 |
| --- | --- |
| ![备战](Design/preview-prep.png) | ![战斗](Design/preview-battle.png) |

| 首页 | 结算 | AI 设置 |
| --- | --- | --- |
| ![首页](Design/preview-home.png) | ![结算](Design/preview-result.png) | ![设置](Design/preview-settings.png) |

## 玩法

每回合在商店用金币买牌，把角色放到 3×2 的棋盘上，装备武器 / 道具 / 投掷物，然后点「开始」进入自动战斗。

| 系统 | 规则 |
| --- | --- |
| 经济 | 每回合基础 5 金币，每存 10 金币 +1 利息（上限 3），上回合获胜 +1，场上「理财」角色每个 +1（上限 3） |
| 商店 | 4 个卡位，刷新 2 金币；等级 2→6，等级决定可上阵人数与高稀有度概率 |
| 品质 | 绿 I < 蓝 II < 紫 III < 橙 IV < 金 V，价格 1 / 2 / 3 / 4 |
| 合成 | 三张同名同品质角色自动合成高一阶角色，属性大幅提升（金框） |
| 装备 | 每名角色 1 武器、2 道具、1 投掷物；武器分「快手 / 成长 / 遗言」三类 |
| 阵营 | 保卫者、潜伏者、幽灵、谍报、审判；2 人 / 4 人激活两档羁绊 |
| 战斗 | 双方从左到右、从前到后交替自动行动；全灭判负，存活卡牌按品质转化为对手血量伤害 |
| 怪物 | 第 4、8 回合为 PVE，怪物固定数值；获胜可得一张免费卡 |

### 卡牌池

- 22 名角色 + 1 个召唤单位「钢铁终结者」，覆盖 5 个阵营与 16 种特性（穿透、连射、护盾、医疗、反击、终结、隐匿、召唤、吸血、遗言、理财、成长、快手、溅射、燃烧、眩晕）
- 8 把武器、7 件道具、6 种投掷物、6 张消耗卡
- 所有数值集中在 `Sources/Core/Catalog.swift`，方便调平衡

### 特性与羁绊

- 保卫者：护甲加成，护盾破碎时获得攻击
- 潜伏者：阵亡时给全队加攻击
- 幽灵：幽灵全灭时召唤「钢铁终结者」
- 谍报：被攻击时全队永久加生命
- 审判：开战对敌方前排造成伤害

> 说明：这是对 CFM「悠悠牌」的**同规则精神复刻**，不是官方客户端；卡名、数值、羁绊效果为自研平衡版本，用于离线单机玩法。

## AI 对手

AI 每回合在商店阶段做决策：是否升级商店、是否刷新、买哪几张、偏好哪个阵营。决策请求走标准 OpenAI Chat Completions：

```
POST {BASE_URL}/chat/completions
Authorization: Bearer {API_KEY}
{"model": "...", "messages": [...], "temperature": 0.6, "max_tokens": 160}
```

模型只需返回一行 JSON：

```json
{"level_up": false, "reroll": false, "buy": [0, 2], "faction": "潜伏者"}
```

- 支持 OpenAI、DeepSeek、Moonshot、通义、OneAPI、Ollama、LM Studio 等任何 OpenAI 兼容端点
- 顶栏圆点：实心 = 在线模型已连接，空心 = 本地策略
- 网络失败、超时、返回非法 JSON 时自动回退到本地策略，不会卡住对局
- API Key 存 Keychain，失败时回退到 Application Support 的受限文件（未签名 / 重签名安装可用）
- 入口：首页右下角齿轮 → BASE URL / MODEL / API KEY

本地策略同样完整：评估卡牌性价比、补阵营养成、凑三连、优先升级、自动装备与前后排站位，离线也能正常打完一局。

## 构建

仓库自带 GitHub Actions（`macos-15` + XcodeGen），推送到 `main` 自动产出未签名 IPA：

```bash
xcodegen generate
xcodebuild archive \
  -project YouyouCards.xcodeproj \
  -scheme YouyouCards \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/YouyouCards.xcarchive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""

mkdir -p Payload
cp -R build/YouyouCards.xcarchive/Products/Applications/YouyouCards.app Payload/
zip -qry -X YouyouCards-1.0-unsigned.ipa Payload
```

CI 同时会：

- 在模拟器上跑 `-selftest`：40 局自动对战 + 9 项不变量校验（金币、上阵上限、手牌上限、属性、装备上限等）
- 截取首页 / 备战 / 战斗 / 结算 / 设置五张预览图

## 安装

完全未签名，不能上架 App Store：

- **TrollStore**：直接安装（推荐）
- **AltStore / Sideloadly / Esign**：由安装器自行签名后安装
- iOS 原生「文件」/ Safari 不能直接安装未签名 IPA

## 项目结构

```
Sources/
  App/
    App.swift            入口、-selftest
    HomeView.swift       首页 / 设置 / RootView
    GameScreen.swift     棋盘、商店、手牌、战斗动画、结算
    GameSession.swift    对局状态机、AI 调度、演示状态
    CardViews.swift      卡面、单位卡、血条
    Theme.swift          黑白灰调色板与控件
  Core/
    Model.swift          品质、阵营、特性、卡牌、玩家、对局
    Catalog.swift        全部卡牌数据、商店概率、羁绊文案
    Engine.swift         商店、经济、合成、上阵、装备、结算
    Battle.swift         自动战斗模拟（事件流，供 UI 回放）
    AIPlayer.swift       AI 商店决策与站位 / 装备策略
    AIProvider.swift     OpenAI 协议客户端、Keychain、提示词
    SelfTest.swift       无头自检
.github/workflows/build.yml
project.yml
Info.plist
Design/               图标生成脚本与预览图
```

## 设计约定

- 调色板只有黑 / 白 / 灰：`Ink` 里 7 个灰度角色，无任何彩色常量
- 品质用**边框亮度 + 线宽 + 罗马数字**区分，不用颜色
- 界面不写解释性文案：按钮用 SF Symbols，状态用数字 / 圆点 / 进度条
- 唯一保留文字的地方是卡名、设置项标签（功能必需）

## License

仅供学习与个人使用。CFM、穿越火线及相关角色名归腾讯 / Smilegate 所有。
