# 更新记录

本文件记录 Server 酱 SDK 与相关仓库的版本变更。
各语言更细的改动见对应目录的说明（如 [`dart/serverchan-sdk/CHANGELOG.md`](dart/serverchan-sdk/CHANGELOG.md)）。

---

## [1.2.0] - 2026-12-03

本次发布带来 **Server酱 Max 支持**，并修复了一批既有问题与依赖漏洞。

### 新增：Server酱 Max

SendKey 形如 `scx-<uid>-<token>`，SDK 会**自动识别前缀并路由到对应入口**，调用方不需要改任何代码：

| SendKey 形态 | 平台 | 请求地址 |
|---|---|---|
| `scx-<uid>-<token>` | Server酱 Max | `https://<uid>.max.ft07.com/<sendkey>.send` |
| `sctp<uid>t<token>` | Server酱³ (SC3) | `https://<uid>.push.ft07.com/send/<sendkey>.send` |
| 其余（`SCT…`） | Server酱 Turbo | `https://sctapi.ftqq.com/<sendkey>.send` |

实现要点：

- 各语言统一抽出 `resolveUrl()` / `resolve_url()` / `ResolveURL()`，可**不发请求**直接看出某个 Key 会打到哪个地址，便于排障
- Max 走的是它的 **SCT 兼容入口**（`/<key>.send`）。选它而不是 `/send/<key>`，是因为 SC3 格式报错时响应里没有 `message` 字段，而 Dart 的 `ScSendResponse.message` 是非空 `String`，走 SC3 会在错误路径直接崩
- `uid` 从 Key 本身解析，不写死；正则 `^scx-([1-9][0-9]{0,19})-(.+)$` 不限定 Key 主体长度，避免 Max 以后调整长度时 SDK 失效
- **Max 的 Key 区分大小写**，SDK 不做任何大小写转换
- Key 以 `scx-` / `sctp` 开头但格式非法时**直接报错**，不再静默回落到 Turbo 入口（回落只会让用户看到一句莫名其妙的「错误的Key」）

### 修复：既有问题

这些问题与 Max 无关，是本次顺带发现并修掉的：

- **根 README 给 AI 的模板代码是错的**。它还在用 1.0.6 遗留的错误 URL 拼接（缺 `<uid>` 子域名、缺 `/<key>.send`），并且 `import` 了已移除的 `cross-fetch`。用户拿这段去生成其他语言的 SDK 会把 bug 复制走
- **`pip/README.md` 的推送地址说明同样有误**，已修正
- **C# 示例从来编译不过**：`url` 变量从未声明
- **C 示例读 `.env` 时把行尾换行带进了 Key**，拼出的 URL 非法；`response` 缓冲区未初始化导致输出乱码
- **Shell 示例用 `$PWD/../.env` 读配置**，依赖调用者所在目录；改为按脚本自身位置定位
- **Dart 示例读不到 `.env`**：原写法只调 `get()` 而不先调 `getDotEnv()`，`_env` 永远是空 Map；且 `?? ''` 之后再用 `if (key != null)` 判断，失败时不提示、会带空 Key 发请求
- **`nodejs/send.js` 打印了含 SendKey 的完整 URL**（`console.log("url", url)`）。SendKey 等同推送凭证，该行已删除
- **Dart 的 `real_call_test.dart` 让 `dart test` 常红**：占位 Key 写死且哨兵判断失效。改为默认跳过、由 `SERVERCHAN_REAL_SENDKEY` 开启的联调脚本

### 安全：依赖升级

| 语言 | 改动 | 结果 |
|---|---|---|
| Rust | `reqwest` 0.11 → 0.12（改用 `rustls-tls`，不再引入 openssl 链）、`tokio` 升级、`dotenv` → `dotenvy`、`regex` 升级 | **18 个 RUSTSEC 告警 → 0** |
| Node | 移除多余的 `https` 依赖（代码用的是 Node 内置模块，npm 上同名包无关）、`dotenv` 16 → 17 | `npm audit` 0 漏洞 |
| Dart | `http` 0.13 → 1.6（0.13 已停维护）、`pedantic` → `lints` | 最低 Dart 版本提升到 3 |
| C# | 目标框架 `net6.0` → `net8.0`（net6.0 已于 2024-11 结束支持） | 编译 0 警告 0 错误 |

`dotenv` 换 `dotenvy` 的原因：`dotenv` 有 RUSTSEC-2021-0141 且官方**无修复版本**，`dotenvy` 是 RustSec 推荐的社区维护分支，API 完全一致。

### 其他

- `.gitignore` 补充 `.env`、`.venv*`、构建产物；`pip` 的 `build/`、`dist/`、`*.egg-info/` 不再入库
- 单元测试全部改用**明显的假 Key**（如 `scx-1-abcdefghijklmnopqrstuvwx`）——只验证 URL 解析，不需要真实凭据
- 新增 npm 与 pip 的单元测试，覆盖三种前缀与非法 Key
- 新增 [PUBLISH-GUIDE.md](PUBLISH-GUIDE.md)（发版操作手册）与本 CHANGELOG

### 验证

**三平台 × 主 Key / APP Key 全量回归，16 个实现 × 5 把 Key 全部通过：**

| 实现 | SCT 主 | SCT APP | SC3 主 | SC3 APP | Max |
|---|---|---|---|---|---|
| npm / pip / dart / Go / PHP SDK | ✅ | ✅ | ✅ | ✅ | ✅ |
| Demo：Python / PHP / Node / Go / Java / Rust / Swift / Shell / C / C# / Dart | ✅ | ✅ | ✅ | ✅ | ✅ |
| skill `send.sh` | ✅ | ✅ | ✅ | ✅ | ✅ |

> Max **没有** APP Key 概念（服务端只有 `scx-`），所以是 5 把 Key 而非 6 把。

发布后还从各 registry **真实安装**了 npm / PyPI / pub.dev / Go / Packagist 的 1.2.0，用真实 Key 各推送一条，均返回 `code=0`。

---

## [1.0.7] - 2026-07-14

- 修复 Server酱³ 的 URL 拼接（1.0.6 遗留问题：`sctp` Key 的 `uid` 子域名缺失）
- 移除 `cross-fetch`，改用运行时内置全局 `fetch`（修复 workerd 下 `node-fetch` 不稳定）
- 删除未使用的 babel 依赖与 `.babelrc`
- 升级 `esbuild` → 0.25.12、`rollup-plugin-esbuild` → 6.2.1，清零依赖漏洞告警

## [1.0.6] - 2024-10-15

- 改为以安全模式调用 Server酱³ 的接口

## [1.0.0] - 2024-09-30

- 初始版本：支持 Server酱 Turbo（SCT）
