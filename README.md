# serverchan-sdk

Server酱SDK

这个sdk很简单，只有一个函数。同时支持 Server酱Turbo（sct.ftqq.com）、Server酱³（sc3.ft07.com）和 Server酱 Max，也就是说，用它你就无需关心用户用的是哪个版本，它会从 key 中自动适配。

### Key 前缀 → 推送入口

| SendKey 形态 | 平台 | 实际请求地址 |
|---|---|---|
| `scx-<uid>-<token>` | Server酱 Max | `https://<uid>.max.ft07.com/<sendkey>.send` |
| `sctp<uid>t<token>` | Server酱³ (SC3) | `https://<uid>.push.ft07.com/send/<sendkey>.send` |
| 其余（`SCT…`） | Server酱 Turbo | `https://sctapi.ftqq.com/<sendkey>.send` |

> Max 的 Key **区分大小写**，SDK 不做任何大小写转换。`scx-` 开头但格式非法时会直接报错，不会静默回落到 Turbo 入口。

### 当前版本

**1.2.0**（npm / PyPI / pub.dev 均已发布；Go 与 PHP 按 git tag 发布）。

| 语言 | 安装 | 线上版本 |
|---|---|---|
| JavaScript | `npm i serverchan-sdk` | [1.2.0](https://www.npmjs.com/package/serverchan-sdk) |
| Python | `pip install serverchan-sdk` | [1.2.0](https://pypi.org/project/serverchan-sdk/) |
| Dart / Flutter | `dart pub add serverchan_sdk` | [1.2.0](https://pub.dev/packages/serverchan_sdk) |
| Go | `go get github.com/easychen/serverchan-sdk-golang@v1.2.0` | [v1.2.0](https://pkg.go.dev/github.com/easychen/serverchan-sdk-golang) |
| PHP | `composer require easychen/serverchan-sdk:^1.2` | [v1.2.0](https://packagist.org/packages/easychen/serverchan-sdk) |

- 各语言改动明细见 [CHANGELOG.md](CHANGELOG.md)
- 发版流程（要登录哪些网站、跑哪些命令）见 [PUBLISH-GUIDE.md](PUBLISH-GUIDE.md)

所有语言的参数均为：

1. sendkey
2. title
3. desp - 消息内容，支持markdown，可以外链图片（请使用https）。
4. options - 其他更多选项

更多选项包括以下：

```jsonc
{
    tags?: string; // SC3 与 Max：标签列表，多个标签使用竖线分隔
    short?: string; // SC3 / SCT / Max：消息卡片的内容，特别适用desp为markdown时，
    noip?: 1; // SCT专用：是否隐藏调用IP，1为隐藏（SC3 与 Max 忽略此字段）
    channel?: string; // SCT专用：推送使用的消息通道，多个通道值用竖线隔开（SC3 与 Max 忽略）
    openid?: string; // SCT专用：消息抄送的 openid，仅用于企业微信应用消息和测试号通道（SC3 与 Max 忽略）
}
```

返回格式定义：

```jsonc
{
    code: number; // 返回的状态码, 0 为正确 
    message: string;  // 返回的信息，和状态码对应
    data?: any;  // 可选的返回数据，SCT / SC3 / Max 这部分格式不同
}
```
以下是各个语言的SDK及其用法，点击查看详细

<details>
<summary>JavaScript SDK ( Both web & nodejs )</summary>

### SDK 地址
- npm : <https://www.npmjs.com/package/serverchan-sdk>


### 安装

```bash
npm install serverchan-sdk
```

### 调用实例

```js
import {scSend} from 'serverchan-sdk'; 

const sendkey = '...'; // 替换成真实的 Server 酱 sendkey
const title = 'Test Notification';
const desp = 'This is a test message';

const response = await scSend(sendkey, title, desp, { tags: '服务器报警|报告' });
console.log('Response:', response);
```
</details>


<details>
<summary>PHP SDK</summary>

### SDK 地址
- compose package : <https://packagist.org/packages/easychen/serverchan-sdk>


### 安装

```bash
composer require easychen/serverchan-sdk
```

### 调用实例

```php
$ret = scSend('sendkey', 'title', 'desp', ['tags'=>'服务器报警|图片']);
print_r($ret);
```
</details>

<details>
<summary>Python SDK</summary>

### SDK 地址
- pip package : <https://pypi.org/project/serverchan-sdk/>


### 安装

```bash
pip install serverchan-sdk
```

### 调用实例

```python
from serverchan_sdk import sc_send

# 发送消息
sendkey = "..."
title = "测试标题"
desp = "这是消息内容"
options = {"tags": "服务器报警|图片"}  # 可选参数

response = sc_send(sendkey, title, desp, options)
```
</details>

<details>
<summary>Golang SDK</summary>

### SDK 地址
- <https://github.com/easychen/serverchan-sdk-golang>


### 安装

```bash
go get github.com/easychen/serverchan-sdk-golang
```

### 调用实例

```go
package main

import (
    "fmt"
    "github.com/easychen/serverchan-sdk-golang"
)

func main() {
    sendkey := "your-sendkey"
    title := "Test Message"
    desp := "This is a test message"
    
    resp, err := serverchan_sdk.ScSend(sendkey, title, desp, nil)
    if err != nil {
        fmt.Println("Error:", err)
    } else {
        fmt.Println("Response:", resp)
    }
}
```
</details>

<details>
<summary>Dart/Flutter SDK</summary>

### SDK 地址
Pub Package - <https://pub.dev/packages/serverchan_sdk>

> 此 package 依赖 http 包

### 安装

在 `pubspec.yaml` 添加依赖 

```
dependencies:
    serverchan_sdk:
```
然后运行

```bash
dart pub get 
# 或者
flutter pub get
```

### 调用实例

```dart
import 'package:serverchan_sdk/serverchan_sdk.dart';

void main() async {
  const sendkey = 'your-sendkey';
  const title = '测试标题';
  const desp = '这是消息的详细内容';

  try {
    ScSendResponse response = await scSend(sendkey, title, desp: desp);
    print('Response Code: ${response.code}');
    print('Response Message: ${response.message}');
  } catch (e) {
    print('Error: $e');
  }
}
```
</details>

## 没有覆盖的语言

如果您使用的语言没有SDK，您可以把以下提示词粘贴到 ChatGPT/Claude/DeepSeek/Kimi，让AI立马帮你写一个。

```
请参考以下TypeScript代码，编写<xxx语言>对应的实现：

\`\`\`typescript
// 使用运行时内置的 fetch（Node 18+ / Deno / Bun / 浏览器均已内置），无需额外依赖

// ScSendOptions 定义了推送函数的可选参数
export interface ScSendOptions {
    /** SC3 与 Max：标签列表，多个标签使用竖线分隔 */
    tags?: string;
    /** SC3 / SCT / Max：消息卡片的简短描述 */
    short?: string;
    /** SCT 专用：是否隐藏调用IP，1为隐藏（SC3 与 Max 忽略） */
    noip?: 1;
    /** SCT 专用：推送使用的消息通道，多个通道值用竖线隔开（SC3 与 Max 忽略） */
    channel?: string;
    /** SCT 专用：消息抄送的 openid，多个 openid 用逗号或竖线分隔（SC3 与 Max 忽略） */
    openid?: string;
}

// ScSendResponse 定义了推送函数返回的响应结果
export interface ScSendResponse {
    /** 返回的状态码 */
    code: number;
    /** 返回的消息 */
    message: string;
    /** 可选的返回数据 */
    data?: any;
}

// 根据 SendKey 前缀解析推送入口：
//   scx-<uid>-<token>  → Server酱 Max：  https://<uid>.max.ft07.com/<sendkey>.send
//   sctp<uid>t<token>  → Server酱³(SC3)：https://<uid>.push.ft07.com/send/<sendkey>.send
//   其余（SCT…）        → Server酱Turbo： https://sctapi.ftqq.com/<sendkey>.send
// 注意：Max 的 Key 区分大小写，不要做任何大小写转换。
export function resolveUrl(sendkey: string): string {
    const key = String(sendkey).trim();

    if (key.startsWith('scx-')) {
        // uid 为正整数（无前导 0），后面跟非空的 Key 主体
        const match = key.match(/^scx-([1-9][0-9]{0,19})-(.+)$/);
        if (!match) {
            throw new Error('Invalid sendkey format for "scx-".');
        }
        return `https://${match[1]}.max.ft07.com/${key}.send`;
    }

    if (key.startsWith('sctp')) {
        const match = key.match(/^sctp(\d+)t/);
        if (!match) {
            throw new Error('Invalid sendkey format for "sctp".');
        }
        return `https://${match[1]}.push.ft07.com/send/${key}.send`;
    }

    return `https://sctapi.ftqq.com/${key}.send`;
}

// 调用 Server 酱的推送函数
export async function scSend(
    sendkey: string,
    title: string,
    desp: string = '',
    options: ScSendOptions = {}
): Promise<ScSendResponse> {
    const url = resolveUrl(sendkey);

    const params = {
        title,
        desp,
        ...options,
    };

    const response = await fetch(url, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json;charset=utf-8',
        },
        body: JSON.stringify(params),
    });

    const result = await response.json() as ScSendResponse;
    return result;
}
\`\`\`
```



