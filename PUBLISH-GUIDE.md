# Server酱 Max 发布操作手册

> 版本对应：**SDK 1.2.0**（npm / PyPI / pub.dev），Go、PHP 各自按 git tag 发布。
> 生成时间：2026-12-02　｜　所有链接已验证可访问

---

## ✅ 全部已发布（2026-12-03 01:57 更新）

五个渠道**均已上线并验证**，这份文档现在留作**操作记录与后续发版参考**：

| 语言 | 线上下载 | 验证方式 |
|---|---|---|
| JavaScript | **npm 1.2.0** | 从 registry 装下来，三平台推送 code=0 |
| Python | **PyPI 1.2.0** | 从 registry 装下来，三平台推送 code=0 |
| Dart | **pub.dev 1.2.0** | 从 registry 装下来，三平台推送 code=0 |
| Go | **v1.2.0** | `go get @v1.2.0` 后，三平台推送 code=0 |
| PHP | **Packagist v1.2.0** | `composer require ^1.2` 后，三平台推送 code=0 |

每个渠道都用**真实 Key**（SCT 主 Key / SC3 主 Key / Max Key）实发了消息，不只是看版本号。

**发布过程中确认的两件事**：
- Packagist 是**自动同步**的，推 tag 后约 15 秒就收录了 v1.2.0，无需点 Update
- pub.dev 由你手动发布，发布前已登录（`easychen@gmail.com`）

---

这份文档讲「**怎么发**」：登录哪个网站、点哪里、跑哪条命令、怎么验证成功。以后发新版本照做即可。

---

## 零、先看这张总表

| 语言 | 包管理器官网 | 你的包页面 | 发版前 | 现在 | 发布方式 |
|---|---|---|---|---|---|
| JavaScript | [npmjs.com](https://www.npmjs.com) | [serverchan-sdk](https://www.npmjs.com/package/serverchan-sdk) | 1.0.7 | **1.2.0** ✅ | `npm publish` |
| Python | [pypi.org](https://pypi.org) | [serverchan-sdk](https://pypi.org/project/serverchan-sdk/) | 1.0.6 | **1.2.0** ✅ | `twine upload` |
| Dart/Flutter | [pub.dev](https://pub.dev) | [serverchan_sdk](https://pub.dev/packages/serverchan_sdk) | 1.0.6 | **1.2.0** ✅ | `dart pub publish` |
| Go | [pkg.go.dev](https://pkg.go.dev) | [serverchan-sdk-golang](https://pkg.go.dev/github.com/easychen/serverchan-sdk-golang) | v1.0.0 | **v1.2.0** ✅ | 推 git tag 即生效 |
| PHP | [packagist.org](https://packagist.org) | [easychen/serverchan-sdk](https://packagist.org/packages/easychen/serverchan-sdk) | v1.0.6 | **v1.2.0** ✅ | 推 git tag 后自动同步 |

> **一个值得记住的教训**：Go 发版前，远端只有 `v1.0.0`（2024-09）。本地那个 `v1.0.6` tag 从没推送过，而且它指向的提交本身也不含 Max 支持——**打新 tag 才是对的，补推旧的反而误导**。见 [第四章](#四go特例最多第4步要特别注意)。

---

## 一、准备：检查登录状态

在开始前，先确认登录状态。**逐条复制执行**：

```bash
# npm
npm whoami

# PyPI —— 本机已有 ~/.pypirc 配置
cat ~/.pypirc | grep -E '^\[|username' | sed 's/password.*/password=***/'

# pub.dev —— 注意凭据文件可能不在默认位置，用下面的命令判断更准
dart pub login
```

2026-12-02 首次发布时的实测结果（**当时**的状态）：

- **npm**：`npm whoami` 返回 401，token 过期 → 已重新登录并发布
- **PyPI**：`~/.pypirc` 有 `[pypi]` + `__token__` 配置，可直接上传 → 发布成功
- **pub.dev**：`~/.config/dart/pub-credentials.json` 不存在，但 `dart pub login` 显示
  **已登录为 easychen@gmail.com**（凭据存在别的路径）。判断登录状态请以
  `dart pub login` 的输出为准，不要只看那个文件是否存在
- **Packagist**：无需登录也无需 API token，推 tag 后**自动同步**（实测约 15 秒）
- **Go**：无需登录，推 tag 即可

---

## 二、npm 发布（JavaScript）

### 2.1 登录

打开 [npmjs.com](https://www.npmjs.com) 确认能登录后，回到终端：

```bash
cd /Users/easy/Code/gitcode/serverchan-sdk/npm
npm login
```

浏览器会弹出授权页，点 **Authorize** 即可。完成后验证：

```bash
npm whoami
# 应输出你的 npm 用户名，不再是 401
```

> 如果 `npm login` 打不开浏览器，用 `npm login --auth-type=web`，或去
> [Access Tokens 页面](https://www.npmjs.com/settings/~/tokens) 生成一个 **Automation** token，
> 然后 `npm config set //registry.npmjs.org/:_authToken=你的token`。

### 2.2 确认版本与内容

```bash
cd /Users/easy/Code/gitcode/serverchan-sdk/npm

# 版本应为 1.2.0
grep '"version"' package.json

# 预览将被打包的文件（应为 9 个，含 dist/，不含 test/）
npm pack --dry-run
```

### 2.3 发布

```bash
npm publish
```

### 2.4 验证

打开 <https://www.npmjs.com/package/serverchan-sdk>，应显示 **1.2.0**。

或命令行验证：

```bash
npm view serverchan-sdk version
# 输出 1.2.0

cd /tmp && rm -rf t && mkdir t && cd t
npm init -y >/dev/null && npm i serverchan-sdk
node -e "console.log(Object.keys(require('serverchan-sdk')))"
# 应含 resolveUrl 和 scSend
```

---

## 三、PyPI 发布（Python）

### 3.1 登录

打开 [pypi.org](https://pypi.org) 确认能登录。

因为本机 `~/.pypirc` 已有配置，先确认 token 是否还有效。**如果 2.3 步上传时报 403，就按下面重新生成**：

1. 打开 <https://pypi.org/manage/account/token/>
2. 点 **Add API token**
3. Token name 随便填（如 `serverchan-sdk-publish`），Scope 选 **Entire account** 或指定项目
4. 复制 `pypi-` 开头的 token，更新本地文件：

```bash
cat > ~/.pypirc <<'EOF'
[pypi]
  username = __token__
  password = pypi-这里粘贴你的token

[testpypi]
  username = __token__
  password = pypi-测试环境的token
EOF
chmod 600 ~/.pypirc
```

### 3.2 你的 Python 环境有个坑，必须用虚拟环境

这台机器上有 **三个 Python**，`python3` 和 `pip3` 指向的不是同一个：

```bash
which -a python3    # 依次是 pyenv / homebrew / 系统
python3 -V          # 我这里是 3.14.3
pip3 -V             # 但 pip3 属于 3.11！
```

直接 `pip3 install build twine` 会把包装进 3.11，而 `python3 -m build` 用的是 3.14，
于是报 `No module named build`。另外新版 pip 还有 PEP 668 保护，直接装会拒绝。

**正确做法：开一个虚拟环境。**

```bash
cd /Users/easy/Code/gitcode/serverchan-sdk/pip
python3 -m venv .venv-publish
.venv-publish/bin/pip install --upgrade build twine

# 验证
.venv-publish/bin/python -c "import build, twine; print('ok')"
```

> `.gitignore` 里已加了 `.venv*` 规则，这个目录不会被误提交。用完可以直接删掉。

### 3.3 清理旧产物并打包

`pip/dist/` 里还有 1.0.1、1.0.2、1.0.6 的旧包，**先清掉**，否则会被一起上传到 PyPI：

```bash
cd /Users/easy/Code/gitcode/serverchan-sdk/pip
rm -rf dist build *.egg-info

.venv-publish/bin/python -m build

ls dist/
# 应只有这两个：
#   serverchan_sdk-1.2.0-py3-none-any.whl
#   serverchan_sdk-1.2.0.tar.gz
```

> 这一步我实测过：产物正确，安装后 `scx-` / `sctp` / `SCT` 三种 Key 的解析都正常。

### 3.4 可选：先发测试环境

```bash
.venv-publish/bin/twine upload --repository testpypi dist/*
# 然后验证
python3 -m pip install --index-url https://test.pypi.org/simple/ serverchan-sdk==1.2.0
```

### 3.5 正式发布

```bash
.venv-publish/bin/twine upload dist/*
```

### 3.6 验证

打开 <https://pypi.org/project/serverchan-sdk/>，应显示 **1.2.0**。

```bash
pip3 index versions serverchan-sdk
# 或
cd /tmp && rm -rf pyt && mkdir pyt && cd pyt
pip3 install --no-cache-dir serverchan-sdk==1.2.0 -q
python3 -c "from serverchan_sdk import resolve_url, sc_send; print('ok', resolve_url('scx-1-abc'))"
```

---

## 四、Go 特例：最多第 4 步要特别注意

### 4.1 为什么 Go 特殊

Go 没有中心化的「发布」动作。**推一个 `vX.Y.Z` 格式的 git tag，`pkg.go.dev` 和 `proxy.golang.org` 就会自动收录**。

### 4.2 现在的问题

```bash
cd /Users/easy/Code/gitcode/serverchan-sdk-golang
git tag -l        # 本地有 v1.0.0 和 v1.0.6
```

但远端只有 `v1.0.0`。证据是 Go 官方 proxy 返回的 latest 还是 2024-09 的版本：

```bash
curl -s "https://proxy.golang.org/github.com/easychen/serverchan-sdk-golang/@latest"
# {"Version":"v1.0.0","Time":"2024-09-30T08:33:26Z",...}
```

**这意味着现在 `go get` 到的是没有 Max 支持的旧代码。**

### 4.3 发布步骤

```bash
cd /Users/easy/Code/gitcode/serverchan-sdk-golang

# 1. 确认代码已是最新（含 Max 支持）
git log --oneline -1
git status --short          # 应为空

# 2. 打 tag
#    这台机器没配全局 git 身份，`git tag -a` 会报 "Committer identity unknown"。
#    用 -c 临时指定，五个仓库的历史作者都是 Easy <easychen@qq.com>。
git -c user.name="Easy" -c user.email="easychen@qq.com" \
    tag -a v1.2.0 -m "支持 Server酱 Max"

# 3. 推送 tag（这一步是关键，之前漏了）
git push origin v1.2.0

# 注意：本地的旧 tag v1.0.6 不要推
# 它指向的是「添加测试代码」那次提交，本身并不包含 Max 支持，
# 推上去只会让 Go 用户以为 v1.0.6 可用、实际仍用不了 Max。
```

### 4.4 验证（要等 1~2 分钟让 proxy 收录）

```bash
curl -s "https://proxy.golang.org/github.com/easychen/serverchan-sdk-golang/@latest"
# Version 应变成 v1.2.0

# 或者直接用
cd /tmp && rm -rf got && mkdir got && cd got
go mod init t >/dev/null
go get github.com/easychen/serverchan-sdk-golang@v1.2.0
grep serverchan go.mod
```

打开 <https://pkg.go.dev/github.com/easychen/serverchan-sdk-golang> 可看到文档与版本。

> **本次实际执行结果（2026-12-03）**：`git push origin v1.2.0` 之后立即访问
> `@v/v1.2.0.info` 就返回了收录信息，`@latest` 同步指向 v1.2.0。随后在干净目录里
> `go get github.com/easychen/serverchan-sdk-golang@v1.2.0` → 三种 Key 推送全部 `code=0`。

> **如果 proxy 一直不更新**：可能是缓存。强制刷新指定版本：
> ```bash
> curl -s "https://proxy.golang.org/github.com/easychen/serverchan-sdk-golang/@v/v1.2.0.info"
> ```
> 首次访问该 URL 会触发 proxy 去抓取。
>
> 另外确认 tag 名必须是**纯 `v1.2.0`**，带 `v` 前缀，不能是 `1.2.0`。

---

## 五、pub.dev 发布（Dart / Flutter）

### 5.1 登录

```bash
cd /Users/easy/Code/gitcode/serverchan-sdk/dart/serverchan-sdk
dart pub publish --dry-run   # 先跑这个，会提示让你登录
```

如果提示未登录：

```bash
dart pub login
```

会给出一个 URL，在浏览器打开并用 **Google 账号**授权（pub.dev 用 Google 登录）。完成后会提示已保存凭据。

> 也可以直接访问 <https://pub.dev/packages/serverchan_sdk/admin> 管理该包。

### 5.2 试运行检查

```bash
cd /Users/easy/Code/gitcode/serverchan-sdk/dart/serverchan-sdk
dart pub publish --dry-run
```

我这边的实测结果：**0 warnings，1 hint**，hint 内容是「上一个版本是 1.0.6，你在发 1.2.0，确认是 minor 更新」——这是正常的，因为 1.1.0 没发过，直接跳到 1.2.0。

### 5.3 发布

```bash
dart pub publish
```

会列出所有将上传的文件并要求确认，输入 `y`。

### 5.4 验证

打开 <https://pub.dev/packages/serverchan_sdk>，应显示 **1.2.0**。

```bash
curl -s https://pub.dev/api/packages/serverchan_sdk | python3 -c "import json,sys;print(json.load(sys.stdin)['latest']['version'])"
```

> pub.dev 发布后要经过几分钟的静态分析，才会显示「verified publisher」等徽章。

---

## 六、PHP 发布（Packagist）

### 6.1 机制说明

Packagist **不需要手动上传**。它监听 GitHub 仓库，**你对仓库打 tag 并推送后，它会自动抓取**。

### 6.2 发布步骤

```bash
cd /Users/easy/Code/gitcode/serverchan-sdk-php

git log --oneline -1
git status --short          # 应为空

git tag v1.2.0
git push origin v1.2.0
```

### 6.3 如果没自动更新

打开 <https://packagist.org/packages/easychen/serverchan-sdk>，页面上有一个
**"Update"** 按钮（或页脚「Force update」），点一下即可。

如果连包都找不到，说明这个包还没被 Packagist 收录，去
<https://packagist.org/packages/submit> 填入 `https://github.com/easychen/serverchan-sdk-php` 提交。

### 6.4 验证

```bash
curl -s https://repo.packagist.org/p2/easychen/serverchan-sdk.json | python3 -c "
import json,sys
print([v['version'] for v in json.load(sys.stdin)['packages']['easychen/serverchan-sdk']])"
# 应包含 v1.2.0

# 或
composer require easychen/serverchan-sdk:^1.2
```

> **注意**：`composer.json` 里**不要**写 `"version"` 字段。Packagist 以 git tag 为准，
> 写了反而容易冲突。

> **本次实际执行结果（2026-12-03）**：`git push origin v1.2.0` 后等约 15 秒，
> `repo.packagist.org` 就返回了 `['v1.2.0', 'v1.0.6']`，**不需要点 Update 按钮**。
> 随后 `composer require easychen/serverchan-sdk:^1.2` 装上 v1.2.0，三种 Key 推送全部 `code=0`。

---

## 七、关于 Java、C#、Rust 等其他语言

你问「其他语言没有包吗」，这里如实说明现状：

### 7.1 Java —— 没有官方包

**Maven Central 上 `easychen` 名下 0 个工件。** 搜到的两个同名包是**第三方**作者的，与你无关：

| 坐标 | 作者 | 说明 |
|---|---|---|
| `com.github.wzc789376152:serverchan` 2.1.0 | 第三方 | 非官方 |
| `com.lnold:serverchan-spring-boot-starter` 1.0.0 | 第三方 | 非官方，2019 年 |

目前 Java 用户只能参考 [`serverchan-demo/java/Main.java`](https://github.com/easychen/serverchan-demo/blob/master/java/Main.java) 自行复制。

**要发官方 Java 包，需要做的事**（工作量不小，建议单独规划）：

1. 注册 [Sonatype JIRA](https://issues.sonatype.org) 账号，提交 **New Project** 申请
   `com.github.easychen` 这个 groupId 的所有权（Sonatype 会要求你在 GitHub 建一个
   `com.github.easychen` 仓库来验证）
2. 审核通过后，用 Gradle 的 `maven-publish` 插件签名并上传
3. 发布到 Maven Central（经 Sonatype OSSRH → Central Portal）

整个流程通常要 **1~3 个工作日**审核。

### 7.2 C# / .NET —— 没有官方包

NuGet 上也没有。C# 用户参考
[`serverchan-demo/csharp/Program.cs`](https://github.com/easychen/serverchan-demo/blob/master/csharp/Program.cs)（本轮已修好，之前该示例根本无法编译）。

要发 NuGet 包：注册 <https://www.nuget.org> → 创建 API Key → `dotnet pack` + `dotnet nuget push`。

### 7.3 Rust —— 没有官方 crate

crates.io 上没有。Rust 用户参考
[`serverchan-demo/rust/src/main.rs`](https://github.com/easychen/serverchan-demo/blob/master/rust/src/main.rs)。

要发 crate：注册 <https://crates.io> → 获取 token → `cargo publish`。

### 7.4 其他（C、Shell、Swift、Node 示例）

这些语言**本来就不需要包管理**，直接参考 demo 仓库对应目录即可。

> **我的建议**：这一轮先把已有包发出去（npm / PyPI / pub.dev / Go / PHP），
> Java、C#、Rust 的正式包作为**后续独立任务**。理由：它们都需要新注册平台账号
> 且审核周期长，不应该阻塞这次修复的交付。

---

## 八、完整操作顺序（复制即用）

按依赖关系排序，建议按这个顺序做：

```bash
# ---------- 第 1 步：npm ----------
cd /Users/easy/Code/gitcode/serverchan-sdk/npm
npm login                    # 浏览器授权
npm whoami                   # 确认不再是 401
npm publish

# ---------- 第 2 步：PyPI ----------
cd /Users/easy/Code/gitcode/serverchan-sdk/pip
python3 -m venv .venv-publish
.venv-publish/bin/pip install --upgrade build twine
rm -rf dist build *.egg-info
.venv-publish/bin/python -m build
.venv-publish/bin/twine upload dist/*

# ---------- 第 3 步：pub.dev ----------
cd /Users/easy/Code/gitcode/serverchan-sdk/dart/serverchan-sdk
dart pub login               # 若未登录
dart pub publish --dry-run   # 先看检查结果
dart pub publish

# ---------- 第 4 步：Go ----------
cd /Users/easy/Code/gitcode/serverchan-sdk-golang
git -c user.name="Easy" -c user.email="easychen@qq.com" \
    tag -a v1.2.0 -m "支持 Server酱 Max"
git push origin v1.2.0
# 不要推本地的 v1.0.6 —— 它不含 Max 支持，推上去反而误导

# ---------- 第 5 步：PHP ----------
cd /Users/easy/Code/gitcode/serverchan-sdk-php
git -c user.name="Easy" -c user.email="easychen@qq.com" \
    tag -a v1.2.0 -m "支持 Server酱 Max"
git push origin v1.2.0
# Packagist 会自动同步，等约 15 秒即可；
# 万一没同步，再去 https://packagist.org/packages/easychen/serverchan-sdk 点 Update
```

---

## 九、发布后统一验证

一条命令检查所有平台：

```bash
echo "npm:       $(npm view serverchan-sdk version 2>/dev/null)"
echo "PyPI:      $(curl -s https://pypi.org/pypi/serverchan-sdk/json | python3 -c 'import json,sys;print(json.load(sys.stdin)["info"]["version"])' 2>/dev/null)"
echo "pub.dev:   $(curl -s https://pub.dev/api/packages/serverchan_sdk | python3 -c 'import json,sys;print(json.load(sys.stdin)["latest"]["version"])' 2>/dev/null)"
echo "Go:        $(curl -s https://proxy.golang.org/github.com/easychen/serverchan-sdk-golang/@latest | python3 -c 'import json,sys;print(json.load(sys.stdin)["Version"])' 2>/dev/null)"
echo "Packagist: $(curl -s https://repo.packagist.org/p2/easychen/serverchan-sdk.json | python3 -c 'import json,sys;print(json.load(sys.stdin)["packages"]["easychen/serverchan-sdk"][0]["version"])' 2>/dev/null)"
```

期望输出：

```
npm:       1.2.0
PyPI:      1.2.0
pub.dev:   1.2.0
Go:        v1.2.0
Packagist: v1.2.0
```

---

## 十、发布后必做：用真实 Key 各验一条

发布出去不等于能用。建议每个平台装一次真实调用：

```bash
# 从 .env 读取 Max Key（不打印）
set -a && . /Users/easy/Code/gitcode/serverchan-sdk/.env && set +a

# Node
cd /tmp && node -e "
const { scSend } = require('/Users/easy/Code/gitcode/serverchan-sdk/npm/dist/index.cjs');
scSend(process.env.SCX_SENDKEY, 'npm 1.2.0 发布验证', 'ok').then(r => console.log(r.code));
"

# Python
python3 -c "
import sys; sys.path.insert(0, '/Users/easy/Code/gitcode/serverchan-sdk/pip')
from serverchan_sdk import sc_send
import os
print(sc_send(os.environ['SCX_SENDKEY'], 'PyPI 1.2.0 发布验证', 'ok')['code'])
"
```

> ⚠️ 注意：上面刻意**不打印 URL**——URL 路径里含 SendKey，只打印返回的 `code`。

---

## 十一、常见问题

| 现象 | 原因 | 解决 |
|---|---|---|
| `npm publish` 报 401 | token 过期 | 重新 `npm login`，或换 Automation token |
| `npm publish` 报 403 | 该版本号已存在 | 版本号必须递增，不能重发同一版本 |
| `twine upload` 报 403 | PyPI token 无效/无权限 | 重新生成 token，见 [3.1](#31-登录) |
| `twine upload` 报 `File already exists` | 同一版本已上传过 | PyPI **不允许覆盖**，必须升版本号 |
| `dart pub publish` 提示未登录 | 无凭据 | `dart pub login`，用 Google 账号 |
| `dart pub publish` 报版本冲突 | 该版本已发布 | 升版本号；pub.dev 不允许覆盖 |
| `go get` 拿不到新版本 | tag 没推 / 不是 `v` 前缀 / 代理缓存 | 见 [4.4](#44-验证要等-12-分钟让-proxy-收录) |
| Packagist 版本没更新 | 未自动抓取 | 页面上点 **Update** |
| Packagist 版本号不对 | `composer.json` 里写了 `version` | 删掉该字段，以 git tag 为准 |

---

## 十二、版本号为什么是 1.2.0

| 版本 | 内容 |
|---|---|
| 1.0.7 | 上一个已发布版本（仅 npm） |
| 1.1.0 | Max 支持。**未发布**（代码已提交，但没发到任何平台） |
| **1.2.0** | 依赖升级（Dart 的 `http` 从 0.13 升到 1.6，属 breaking） |

Dart 违反语义化版本规则：直接使用 `http` 1.x 是 **breaking change**，按严格语义化版本应使用
**2.0.0**。如果你希望严格遵循语义化版本，把
[`pubspec.yaml`](https://github.com/easychen/serverchan-sdk/blob/master/dart/serverchan-sdk/pubspec.yaml)
的 `version` 改成 `2.0.0` 再发即可。

**npm 和 PyPI 是 1.2.0 就够了**（API 完全向后兼容）。

---

## 十三、文档里没覆盖但你可能会问的

**Q：要不要给 demo 仓库打 tag？**
可以打，但 demo 是示例集合不是包，打 tag 主要是留个里程碑。本轮已提交（`ecde8ae`），不打 tag 也不影响任何东西。

**Q：skills 仓库要发版吗？**
不用。它是通过 GitHub 直接安装的（`npx skills add easychen/skills`），没有版本号概念。本轮已推送（`bbd0816`）。

**Q：`article-wechat.md` 那个未跟踪文件呢？**
还在 `skills` 仓库里保持未跟踪状态，是 9 月的旧文章，与本轮无关，我没动。你决定是否提交。

**Q：测试里的假 Key 会不会被当成真实 Key？**
都是明显假值，如 `scx-1-abcdefghijklmnopqrstuvwx`。发布前我已扫过全部 5 个仓库，真实 Key 0 处。
