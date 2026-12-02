
## [1.0.0] - 2024-09-30

- 初始版本发布，支持通过 Server 酱发送消息。

## [1.0.1] - 2024-09-30

- 支持 可选的 httpclient 参数

## [1.0.2] ~ [1.0.5] - 2024-10

- 发布到 pub.dev 的中间版本，未在本文件单独记录。

## [1.0.6] - 2024-10-15

- 改为以安全模式调用Server酱³的接口

## [1.2.0] - 2026-12-02

- 升级依赖，消除安全与兼容风险：
  - `http` 0.13.x → 1.6.0（0.13 已停止维护；升级后公开 API 不变，调用方无需改动）
  - `pedantic`（2021 年后未再更新）→ `lints` 6.x
  - `test` → 1.26.x
- SDK 最低版本要求提升到 Dart 3（`>=3.0.0 <4.0.0`），与当前维护中的 Dart 版本对齐

## [1.1.0] - 2026-12-02

- 新增 Server酱 Max 支持：`scx-<uid>-<token>` 形式的 SendKey 会自动走
  `https://<uid>.max.ft07.com/<sendkey>.send`，无需改任何调用代码
- 新增 `resolveUrl()`，可不发请求直接解析出当前 SendKey 对应的推送入口
- `scx-` / `sctp` 开头但格式非法的 Key 会抛出 `ArgumentError`，不再静默回落到 Turbo 入口
- SendKey 前后空白会被自动忽略；Max 的 Key 区分大小写，不做大小写转换
- 测试：`real_call_test.dart` 改为默认跳过的手工联调脚本（需设置 `SERVERCHAN_REAL_SENDKEY`），
  `dart test` 不再因为占位 Key 而失败
