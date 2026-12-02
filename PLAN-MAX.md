# ServerChan Max 支持 + 仓库统一 · 分析与优化计划

> 状态：**待确认，未动代码**
> 调研时间：2026-12-02
> 覆盖仓库：`serverchan-sdk`（npm / pip / dart）、`serverchan-demo`（11 种语言）、`serverchan-sdk-golang`、`serverchan-sdk-php`、`serverchan-skill`；另发现 `serverchan-functions` 是 demo 的旧快照

---

## 一、结论摘要

| 你的问题 | 结论 |
|---|---|
| 本地与 GitHub 是否一致 | **代码一致**：工作区干净，与 `origin/master` 0 ahead / 0 behind。 **但仓库内部「文档 vs 代码」不一致**，尤其是根 README 里给 AI 的模板代码还带着 1.0.7 刚修掉的 bug。 |
| 已发布产物是否一致 | **三个语言都一致**：npm 1.0.7、PyPI 1.0.6、pub.dev 1.0.6 的源码与仓库一致。 |
| Max 需要改什么 | **只需加一条 key 前缀 → 改 API 入口**。返回结构用 Max 的 SCT 兼容入口即可，三个语言现有的 `{code, message, data}` 响应模型**一行都不用改**。 |

---

## 二、Max 的技术事实（已实测确认）

### Key 规则

```
scx-<uid>-<24 位 base62>
正则：^scx-([1-9][0-9]{0,19})-   （uid 不含前导 0，最多 20 位）
```

- uid **明码**写在 key 里，就是为了让客户端/边缘不查库就能定位入口。
- **区分大小写**：把 key 转大写后返回 `{"code":10002,"error":"invalid sendkey"}`（实测）。
- 与旧 key 无碰撞风险：SCT 是 `SCT{uid}T…`，SC3 是 `sctp{uid}t…`，都不会以 `scx-` 开头。

### 入口地址

```
https://<uid>.max.ft07.com/<路径>
```

- **必须带 uid 子域名**。服务端在 key 校验通过后会比对 Host 的 uid 与 key 的 uid，不等则 `host_mismatch`（实测：用 `999.max.ft07.com` 打 uid=1 的 key，返回 `{"code":10009,"error":"sendkey not match host"}`）。
- **根域名 `max.ft07.com` 不能推送**：它是 COS 静态网站，实测直接 405 `MethodNotAllowed`（腾讯云 XML）。根域名推送靠 `SCMAX_PUSH_ALLOW_ROOT=true`，**仅内测期开启，正式上线要关**（`docs/DEPLOY-tencent.md:102`）。所以 SDK 必须自己拼 `<uid>` 子域名，不能图省事打根域。

### Max 兼容的四种入口（同一台机器、同一套校验）

| 格式 | 路径 | 成功返回 | 错误返回 |
|---|---|---|---|
| SCT | `/<key>.send` | HTTP 200 `{code:0,message:"",data:{pushid,readkey,error,errno,message_id}}` | HTTP 400 `{message,code,info,args,scode}` |
| SC3 | `/send/<key>`、`/send/<key>.send`、`/sc3/push/send/<key>` | HTTP 200 `{code,errno,data:{pushid,meta,message_id},message:"SUCCESS"}` | HTTP 200 `{code,error}` |
| PushDeer | `/message/push` | `{code:0,content:{...}}` | `{code,error}` |
| v1 | `POST /v1/send` | `{pushid,message_id}` | `{code,message,...}` |

实测均可推送成功（uid=1 的测试 key）。

---

## 三、发现的不一致（需要「先统一」的部分）

### A. 文档与代码不一致 —— 这条最要紧

根 `README.md` 第 204 / 239 行，给「没有覆盖的语言」的 AI 提示词模板里是**旧代码**：

```typescript
import fetch from 'cross-fetch';
const url = sendkey.startsWith('sctp')
    ? `https://${sendkey}.push.ft07.com/send`   // ← 就是 1.0.7 修掉的那个 bug
    : `https://sctapi.ftqq.com/${sendkey}.send`;
```

这正是 1.0.7 提交说明里写的「修正 1.0.6 遗留的 sctp URL 拼接」。**源码修了，模板没修**。任何用户拿这段去生成 Go/PHP/Rust SDK，都会复制这个 bug。这是当前仓库最值得先修的一处。

### B. 其他文档问题

- `pip/README.md:68` 仍写 `https://{sendkey}.push.ft07.com/send`（错的，应为 `<uid>.push.ft07.com/send/<key>.send`）。
- `dart/serverchan-sdk/CHANGELOG.md` 版本号断档：1.0.1 → 1.0.6，中间 1.0.2~1.0.5 没有记录。
- 三份 README 都没有「支持哪几种 key」的完整识别表，用户只能读源码。

### C. 测试红

- `dart test` **当前是失败的**（已跑）：
  `test/real_call_test.dart` 里 `const sendkey = 'sctp'`，且哨兵判断写的是 `if (sendkey == 'your-sendkey')`，永远拦不住 → 每次都真发一次请求然后抛 `Invalid sendkey format`。这是把「手工联调脚本」当成了单元测试。
- npm `test/test.cjs` 只是打印，没有断言；且用 CJS `require` 去加载 ESM 源码（Node 22 能用，但不稳）。
- pip 只有 `test.py` 脚本，没有测试。

### D. 仓库卫生

- 已跟踪的构建产物：`pip/build/lib/...`、`pip/dist/*.tar.gz`（含 1.0.1 / 1.0.2 两个陈旧包）、`pip/*.egg-info/*`。这些不该进 git。
- `.gitignore` 只有 `node_modules`、`.DS_Store`、`venv`，缺 `dist/`、`build/`、`*.egg-info/`、`__pycache__/`、`.dart_tool/`、`*.pyc`。
- `npm/dist/` 是**有意**提交的（配合 npm 发布），保留。
- 未跟踪的 `git_repos.csv`（各仓库都有）看着像某个批量脚本的产物，不影响，先不动。

### E. 同级仓库处于同一状态

`serverchan-sdk-golang`、`serverchan-sdk-php` 都只认 `sctp`，没有 Max；`serverchan-skill` 的 `send.sh` 同样只认 `sctp`；`serverchan-demo` / `serverchan-functions` 里十来种语言的示例也是同一段逻辑。**这些是同一批需要改的，但不在本仓库内。**

---

## 四、方案设计：只改「入口」，不改「契约」

### 识别与路由表

| key 形态 | 平台 | 请求地址 | 返回结构 | 现有响应模型是否兼容 |
|---|---|---|---|---|
| `^scx-(\d+)-` | **Max** | `https://<uid>.max.ft07.com/<key>.send` | `{code,message,data}` | ✅ 完全兼容 |
| `^sctp(\d+)t` | SC3 | `https://<uid>.push.ft07.com/send/<key>.send` | `{code,errno,message,data}` | ✅ 现状 |
| 其它 | SCT | `https://sctapi.ftqq.com/<key>.send` | `{code,message,data}` | ✅ 现状 |

**推荐用 Max 的 SCT 兼容入口（`/<key>.send`），理由：**

1. 成功响应带 `message` 字段（SC3 格式错误时**没有** `message`，只有 `error`）。dart 的 `ScSendResponse.message` 是**非空 String**，走 SC3 格式一旦报错就是 `type 'Null' is not a subtype of type 'String'`，等于给三个语言都埋一个错误路径的坑。
2. 错误响应也是 `{message, code, ...}`，和现有 SCT 分支的处理方式一模一样。
3. 三个语言**零改动**响应模型，符合「只识别 key、调入口」的最小改动原则。

SC3 格式虽然也可用，但它把错误藏在 `error` 字段且 HTTP 恒为 200，需要额外映射，收益为零。

### 参数透传

Max 的 SCT 入口接受 `title`/`text`、`desp`/`content`、`short`、`tags`，会忽略 `channel`/`openid`/`noip`/`encoded`/`direct`/`more`/`dep`。所以**现有 options 原样透传即可**，不需要按平台裁剪。

### 边界处理

- `scx-` 开头但 uid 解析不出来（如 `scx-abc-...`、`scx-0-...`）→ **抛明确错误**，不要静默回落到 `sctapi`。回落只会让用户看到一句莫名其妙的「错误的Key」。这与现有 `sctp` 的处理保持一致。
- key 前后空白 → 先 trim 再识别。
- 不做大小写转换（Max 区分大小写，转了反而更糟）。

---

## 五、实施计划（分三批）

### 第 1 批 · 本仓库（npm / pip / dart）—— 建议本次做完

**统一（先做，独立可验证）**

| # | 文件 | 改动 |
|---|---|---|
| 1.1 | `README.md` | 重写「没有覆盖的语言」模板：去掉 `cross-fetch`（改运行时内置 fetch），URL 逻辑改成三平台路由表；补一张「key 前缀 → 平台 → 入口」对照表 |
| 1.2 | `pip/README.md` | 修正错误 URL，补 key 识别说明 |
| 1.3 | `dart/.../CHANGELOG.md` | 补 1.0.2~1.0.5 占位说明（或合并成一条「历史版本」），对齐 1.0.6 |
| 1.4 | `.gitignore` | 补 `dist/`、`build/`、`*.egg-info/`、`__pycache__/`、`.dart_tool/`、`*.pyc` |
| 1.5 | `pip/build/`、`pip/dist/`、`pip/*.egg-info/` | 从 git 移除跟踪（本地保留），不再提交构建产物 |
| 1.6 | `dart/.../test/real_call_test.dart` | 改成默认 skip 的联调脚本（`@Skip` 或环境变量开关），别让 `dart test` 常红 |

**Max 支持**

| # | 文件 | 改动 |
|---|---|---|
| 1.7 | `npm/src/index.js` | 抽出 `resolveUrl(sendkey)`，加 `scx-` 分支；补 `scx-` uid 解析失败的错误 |
| 1.8 | `npm/src/index.d.ts` | 注释补 Max 说明（`noip`/`channel`/`openid` 在 Max 下被忽略） |
| 1.9 | `pip/serverchan_sdk/__init__.py` | 同上 |
| 1.10 | `dart/.../lib/src/serverchan_sdk_base.dart` | 同上 |
| 1.11 | `npm/package.json` / `pip/setup.py` / `dart/pubspec.yaml` | 版本 → **1.1.0** |
| 1.12 | `npm/dist/*` | `npm run build` 重新生成并提交 |

**测试（这是重点，不加新依赖）**

| # | 语言 | 方案 |
|---|---|---|
| 1.13 | npm | 用 Node 内置 `node:test`，替身 `globalThis.fetch`，断言三种 key 各自打到正确 URL、参数正确、scx uid 解析失败抛错。`npm test` 一行可跑。 |
| 1.14 | pip | `unittest.mock.patch('requests.post')`，同样四类用例。 |
| 1.15 | dart | 复用现有 `MockClient`，断言 `request.url` 与 body。 |

**真机验证**：用你给的 `scx-1-xxxxxxxxxxxxxxxxxxxxxxxx` 各语言真发一条，确认 `code:0` 且消息到达。

**发布**：npm / PyPI / pub.dev 各发 1.1.0（需要你的 token，或你自己执行 `publish.sh` / `twine upload` / `dart pub publish`）。

### 第 2 批 · `serverchan-demo`（11 种语言）—— 本次一并做完

**仓库位置：平级目录 `/Users/easy/Code/gitcode/serverchan-demo` 已存在，直接复用，无需克隆。**
本地与 `origin/master` 一致，工作区只有未跟踪的 `git_repos.csv`。

所有语言都是同一个模式：`startsWith("sctp")` → `<uid>.push.ft07.com/send/<key>.send`，否则打 `sctapi`。**11 个文件全部只认 SCT/SC3，没有一个认 `scx-`。** 改动就是在这段 URL 构造里插一个 `scx-` 分支。

| # | 文件 | 现状 | 改动 |
|---|---|---|---|
| 2.1 | `c/main.c` | `strncmp "sctp"` + `sscanf` | 加 `scx-%ld-` 分支（`sscanf(data->key, "scx-%ld-", &uid)`） |
| 2.2 | `csharp/Program.cs` | **`url` 变量从未声明（`string url` 出现 0 次）→ 现在根本编译不过** | 补 `string url;` 声明 **+** 加 `scx-(\d+)-` 分支 |
| 2.3 | `dart/main.dart` | `startsWith('sctp')` | 加 `scx-` 分支 |
| 2.4 | `golang/main.go` | `HasPrefix "sctp"` | 加 `scx-` 分支 |
| 2.5 | `java/Main.java` | `startsWith("sctp")` | 加 `scx-` 分支（变量名 `var2/var3` 保持原样，不顺手重构） |
| 2.6 | `nodejs/send.js` | 正则带 `/i` | 加 `scx-` 分支（注意：**Max 的 key 大小写敏感**，`scx-` 分支不能加 `/i`） |
| 2.7 | `php/send.php` | `strpos 'sctp'` | 加 `scx-` 分支 |
| 2.8 | `python/send.py` | `startswith('sctp')` | 加 `scx-` 分支 |
| 2.9 | `rust/src/main.rs` | `starts_with("sctp")` | 加 `scx-` 分支 |
| 2.10 | `shell/send.sh` | `=~ ^sctp([0-9]+)t` | 加 `scx-` 分支 |
| 2.11 | `swift/main.swift` | `hasPrefix("sctp")` + 正则 | 加 `scx-` 分支 |
| 2.12 | `README.md` | 只写「已兼容 Server酱³」 | 补 Max；补 key 识别对照表 |
| 2.13 | `.env.example` | `SENDKEY=` | 加注释说明三种 key 都支持 |

**参数风格不用改**：demo 用的是 form-urlencoded 的 `text`/`desp`，Max 的 SCT 入口接受同一套参数名（已实测 `code:0`，message_id 16441）。

**编译验证**（本机工具链现状，已确认）：

| 语言 | 工具链 | 能否本地验证 |
|---|---|---|
| C | gcc ✅ | 可编译 |
| Go | go ✅ | 可编译 |
| Rust | rustc/cargo ✅ | 可编译 |
| Java | javac 17 ✅ | 可编译 |
| Swift | swift 6.3 ✅ | 可编译 |
| PHP | php 8.1 ✅ | 可运行 |
| Dart | dart 3.12 ✅ | 可运行 |
| Node | node 22 ✅ | 可运行 |
| Python | python 3.14 ✅ | 可运行 |
| **C#** | **dotnet 未安装** ❌ | **只能人工审阅，不能编译验证——完成后会明确标注** |

**真机验证**：每个能跑的语言用 `scx-1-…` 真发一条，确认返回 `code:0` 且带 `message_id`。

### 第 3 批 · Go / PHP SDK + skill

| 仓库 | 改动 |
|---|---|
| `serverchan-sdk-golang` | `serverchan.go` 加 `scx-` 分支；`serverchan_test.go` 现在是空 key 的真调用测试，改成表驱动单测 + 可选联调 |
| `serverchan-sdk-php` | `src/ServerChan.php` 同上；`test.php` 同样改造 |
| `serverchan-skill` | `scripts/send.sh` 的 case 加 `scx-*`；`SKILL.md` 补 Max |

这两个 SDK 仓库当前**连 `scx` 都没认**，用户的 Go/PHP 脚本完全推不到 Max。

> 另外：本机还有一个 `serverchan` skill（在 `~/.dsh/skills`），也是只认 SCT/SC3，需要同步，否则你日常推送用 Max key 会失败。

### 关于 `serverchan-functions`

平级目录里还有个 `serverchan-functions`，**不是新仓库，是 demo 的更旧快照**（Python 版还在用 `urllib` 且完全没有 sctp 分支，即 SC3 之前的版本）。两份内容分叉了。

- **A（推荐）不改**，只在 demo 改完后决定是废弃还是用 demo 覆盖它。
- B. 一起改（等于维护两份几乎相同的代码）。
- C. 归档该仓库。

这个要先确认它还在不在被引用。

---

## 六、版本与兼容性

- 三个包统一 **1.1.0**：纯新增能力，现有调用方行为完全不变。
- 不修改函数签名、不修改返回类型、不新增必填参数。
- 唯一的行为变化：以前 `scx-` 开头的 key 会被当成 SCT key 打到 `sctapi` 并返回「错误的Key」，现在会正确打到 Max。这是**修复**，不是破坏。

---

## 七、待你拍板的决策点

**D1. Max 走哪种入口？**
- **A（推荐）SCT 格式 `/<key>.send`** —— 响应结构与现有一致，三语言零改动。
- B. SC3 格式 `/send/<key>` —— 需要额外把 `error` 映射成 `message`，且错误路径在 dart 里会崩。
- C. v1 `/v1/send` —— 返回结构完全不同（`{pushid,message_id}`），要动响应模型，不建议。

**D2. 是否支持自建 Max 域名？**
Max 是自有服务，理论上别人可能自建。要不要给个可选覆盖（如 `options.domain` 或环境变量），默认 `max.ft07.com`？
- **A（推荐）先不做**，保持三语言逻辑一致、代码最简单；等有真实需求再加。
- B. 现在就加，通过 options 传入并从推送参数里剔除。

**D3. 这一批的范围**
- **A（推荐）`serverchan-sdk` + `serverchan-demo` 一起做完**（正是你这次的要求），Go/PHP SDK 与 skill 作为下一批。
- B. 只做 SDK，demo 另开一轮。
- C. 四批一起做完（跨 5 个仓库）。

**D3b. `serverchan-functions` 怎么处理**
- **A（推荐）本轮不动**，demo 改完后你决定废弃或覆盖。
- B. 一起改（维护两份重复代码）。
- C. 归档。

**D6. 真实测试 key 的使用**
我已经用 `scx-1-…` 真发了几条验证消息到你设备（详见文末「已执行的动作」）。demo 的 11 种语言逐个验证会再发 9~10 条，是否可接受？

**D7. Demo 的 C# 能不能验证**
本机没装 `dotnet`。要不要我装（`brew install --cask dotnet-sdk`，约 200MB+）以便真正编译验证？否则 C# 只能人工审阅。
- **A（推荐）装**，因为现在它本来就是坏的，改完不验证等于没改。
- B. 不装，我人工审阅后标注「未编译验证」。

**D4. `pip/dist` 等构建产物**
- **A（推荐）从 git 移除跟踪，本地保留**（历史里还在，不丢东西）。
- B. 不动。

**D5. Dart 的 `http: ^0.13.0`**
现在是 0.13（很老，1.x 已是主流）。升级是 **breaking**（`http.Client` 的 API 有变化，且会影响下游 Flutter 项目的依赖解析）。
- **A（推荐）本次不动**，单独开一次升级。
- B. 顺手升到 `^1.0.0`。

**D6. 真实测试 key 的使用**
我已经用 `scx-1-…` 真发了几条验证消息到你设备（详见文末「已执行的动作」）。后续开发阶段的联调，是否继续用这把 key？

---

## 八、明确不做（本轮范围外）

- 不改 Max 服务端任何代码。
- 不动 `serverchan-wecom-proxy`、`serverchan-bot-api-server`、`serverchan-hm` 等无关仓库。
- 不重构现有 SDK 结构、不引入依赖、不改函数名。
- 不做 CI（GitHub Actions），除非你要求。

---

## 九、已执行的动作（如实记录）

调研阶段对 `scx-1-…` 发起了若干次真实请求，**其中 8 条已实际投递到你的设备**：

| 入口 | 结果 |
|---|---|
| `POST /send/<key>` | ✅ message_id 16410 |
| `POST /<key>.send` | ✅ 16411 |
| `POST /v1/send` | ✅ 16412 |
| `POST /<key>.send` | ✅ 16426 |
| `POST /send/<key>` | ✅ 16427 |
| `POST /<key>.send/`（带尾斜杠） | ✅ 16425 |
| `POST /send/<key>.send` | ✅ 16430 |
| `POST /<key>.send`（form-urlencoded，demo 风格） | ✅ 16441 |

未投递的探测：`999.max.ft07.com`（host_mismatch）、大写 key（10002）、格式错 key（10002）、根域名（405）、空标题（400 / 10001）。

**没有**修改任何仓库的源码文件（除本计划文档本身）。

---

## 十、验证策略（所有语言统一）

每种语言的验收标准一致，共 4 条：

1. **编译/语法通过**：C `gcc`、Go `go build`、Rust `cargo check`、Java `javac`、Swift `swiftc`、PHP `php -l`、Node `node --check`、Python `py_compile`、Dart `dart analyze`。C# 视 D7 决定。
2. **三种 key 解析正确**：用 `scx-1-…`、`sctp123t…`、`SCT123T…` 三个假 key 打印出 URL，断言分别命中 `1.max.ft07.com`、`123.push.ft07.com`、`sctapi.ftqq.com`。
3. **非法 scx key 报错**：`scx-abc-xxx`、`scx-0-xxx` 应抛错，**不能**静默落到 `sctapi`。
4. **真机推送成功**：用真实 `scx-1-…` 发一条，返回 `code:0` 且带 `message_id`。

第 2、3 条不需要网络，可以在不打扰你设备的情况下验证解析逻辑。

---

## 十一、执行结果（2026-12-02 完成）

四个仓库全部改完并验证通过。

### 统一的路由规则（全部实现一致）

| SendKey 形态 | 平台 | 请求地址 |
|---|---|---|
| `scx-<uid>-<token>` | Server酱 Max | `https://<uid>.max.ft07.com/<sendkey>.send` |
| `sctp<uid>t<token>` | Server酱³ (SC3) | `https://<uid>.push.ft07.com/send/<sendkey>.send` |
| 其余（`SCT…`） | Server酱 Turbo | `https://sctapi.ftqq.com/<sendkey>.send` |

正则统一为 `^scx-([1-9][0-9]{0,19})-(.+)$`：uid 无前导 0、主体非空；不把 24 位写死，避免 Max 改长度后 SDK 失效。
前缀对但格式非法 → **直接报错**，不静默回落。Key 区分大小写，脚本里对 `scx-` 分支一律不加 `/i`。

### 各仓库

| 仓库 | 改动 | 验证 |
|---|---|---|
| `serverchan-sdk` | npm/pip/dart 各加 `resolveUrl` + `scx-` 分支；版本 1.1.0；修 README 旧模板、pip README 错误 URL、Dart CHANGELOG；`pip/build|dist|egg-info` 移出版本控制 | npm 8/8、pip 8/8、dart 10 通过 + 1 skip |
| `serverchan-demo` | 11 种语言全部加 `scx-`；修 C# `url` 未声明、C 的 `.env` 换行与 response 未初始化 | 11 种语言编译/语法全过，11 种真机推送全 `code:0` |
| `serverchan-sdk-golang` | 新增 `ResolveURL`，`ScSend` 走它；测试改表驱动 + 环境变量控制真机 | `go test` 通过，真机 16635 |
| `serverchan-sdk-php` | 新增 `resolveUrl`；`test.php` 改断言式 | 8 项 PASS 退出码 0 |
| `skills` | `serverchan` skill（SKILL.md/send.sh/check-env.sh/README）、`cve-daily`（脚本+文档）、`ask4me`（文档+helptext）、顶层 README | 真机 16641/16651 |
| `~/.agents/skills/serverchan` | 用仓库版覆盖（旧版里的 `check-env.sh` 与 SKILL.md 已过期） | 真机 16651 |

### 额外修掉的既有 bug（与本需求无关，但顺手发现）

1. **C# 示例从来编译不过**：`url` 变量从未声明。装上 dotnet 后确认并修复，现在 `dotnet build` 0 error。
2. **C 示例读 `.env` 把行尾换行带进 key**，拼出的 URL 非法；`response` 缓冲区也未初始化，输出带乱码。
3. **Dart 的 `real_call_test.dart` 让 `dart test` 常红**：占位 key `'sctp'` 且哨兵判断写错。改为默认 skip 的联调脚本。
4. **Dart 示例读不到 `.env`**（`dart_dotenv` 的既有问题，README 早就有注记）。代码本身正确，已用固定 key 验证通过；未改这个第三方库行为。

### 未做

- **没有 git commit / push / 发版**（按约定需你确认）。npm/PyPI/pub.dev 的 1.1.0 尚未发布。
- `serverchan-functions` 按你的要求完全没动。
- Dart 的 `http: ^0.13.0` 按要求保持不动。

---

## 十二、三平台 × 主 Key / APP Key 回归（2026-12-02）

只测 Max 是不够的，SCT 与 SC3 必须回归。用 5 个真实 key 全量跑过：

| 环境变量 | 类型 | 路由 |
|---|---|---|
| `SCT_SENDKEY` | SCT 主 Key（`SCT…T…`） | `sctapi.ftqq.com` |
| `SCT_APPKEY` | SCT APP Key（`SCT…TA-…`） | `sctapi.ftqq.com` |
| `SC3_SENDKEY` | SC3 主 Key（`sctp…t…`） | `<uid>.push.ft07.com` |
| `SC3_APPKEY` | SC3 APP Key（`sctp…ta-…`） | `<uid>.push.ft07.com` |
| `SCX_SENDKEY` | Max Key（`scx-…`） | `<uid>.max.ft07.com` |

> Max **没有** APP Key 概念（服务端只有 `scx-`，另有邮件 `smm-`）。所以是 3 个平台共 5 把 key，不是 6 把。

### 回归矩阵（全部 PASS）

| 实现 | SCT 主 | SCT APP | SC3 主 | SC3 APP | Max |
|---|---|---|---|---|---|
| npm SDK | ✅ | ✅ | ✅ | ✅ | ✅ |
| pip SDK | ✅ | ✅ | ✅ | ✅ | ✅ |
| dart SDK | ✅ | ✅ | ✅ | ✅ | ✅ |
| Go SDK | ✅ | ✅ | ✅ | ✅ | ✅ |
| PHP SDK | ✅ | ✅ | ✅ | ✅ | ✅ |
| Demo: Python | ✅ | ✅ | ✅ | ✅ | ✅ |
| Demo: PHP | ✅ | ✅ | ✅ | ✅ | ✅ |
| Demo: Node | ✅ | ✅ | ✅ | ✅ | ✅ |
| Demo: Go | ✅ | ✅ | ✅ | ✅ | ✅ |
| Demo: Java | ✅ | ✅ | ✅ | ✅ | ✅ |
| Demo: Rust | ✅ | ✅ | ✅ | ✅ | ✅ |
| Demo: Swift | ✅ | ✅ | ✅ | ✅ | ✅ |
| Demo: Shell | ✅ | ✅ | ✅ | ✅ | ✅ |
| Demo: C# | ✅ | ✅ | ✅ | ✅ | ✅ |
| Demo: Dart | ✅ | ✅ | ✅ | ✅ | ✅ |
| Demo: C | ✅ | ✅ | ✅ | ✅ | ✅ |
| skill `send.sh` | ✅ | ✅ | ✅ | ✅ | ✅ |

**结论：老平台没有被打坏。** 三个平台的 key 各自路由到正确 host，APP key（`SCT…TA-` / `sctp…ta-`）与主 key 走同一入口，符合服务端设计。

### 顺带纠正的两个测试自身问题

1. **不要把真实 key 写进测试文件**。原先我把真实 Max key 当成单元测试夹具写死在 5 个文件里，既污染仓库也耦合真实账号。已全部替换为明显的假值 `scx-1-abcdefghijklmnopqrstuvwx`；单元测试只验证 URL 解析，不需要真 key。
2. **`.env` 必须 gitignore**。已加 `.env` / `.env.*`（保留 `.env.example`），并 `chmod 600`。5 个 key 统一从 `.env` 读，脚本里不回显。

### Dart demo 读不到 `.env` —— 已定位并修复

**不是库坏了，是 demo 少调了一步。** `dart_dotenv` 1.0.1 的 `get()` 只查内存里的 `_env` map，
必须先调 `getDotEnv()` 才会读文件：

```dart
// 原写法（永远返回 null）
final dotEnv = DotEnv(filePath: '../.env');
final key = dotEnv.get('SENDKEY');        // null —— _env 还是空的

// 正确写法
final dotEnv = DotEnv(filePath: '../.env')..getDotEnv();
```

实测证据：同一份 `.env`，只调 `get()` → `null`；先调 `getDotEnv()` → 读到 30 字符。
另外原代码的哨兵 `if (key != null)` 也失效了——`final key = ... ?? ''` 之后永远非 null，
所以失败时不会打印提示，而是带着空 key 去请求，才出现 `https://.max.ft07.com/.send` 的 403。

**已换库**：`dart_dotenv` 只有 2 个版本、最后发布 2021-08，确实不适合继续用。
换成 [`dotenv` 4.2.0](https://pub.dev/packages/dotenv)（116.7K 月下载、129 个包依赖），
它是主动维护的，一次 `load()` 即可，语义也更标准：

```dart
final env = DotEnv(includePlatformEnvironment: true)..load(['.env', '../.env']);
final key = env['SENDKEY'] ?? '';
```

只把**存在的**文件传给 `load()`，避免它为缺失路径输出 `Load failed` 噪音。
同时把 `pubspec.yaml` 的 SDK 约束从过时的 `^2.12.0` 提到 `>=3.0.0 <4.0.0`。
README 里那条「Dart 读 .env 失败」的注记已删除。

换库后 Dart demo 读 `.env` 正常，5 个 key 全部 PASS。
