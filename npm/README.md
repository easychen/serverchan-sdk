# serverchan-sdk

Server酱官方SDK，支持 ESM/CMD ，兼容 Nodejs/Web。使用示例：

```js
import { scSend } from 'serverchan-sdk';
const ret = await scSend('sendkey', 'title', 'description can be markdown', {tags:'服务器报警|图片'})
console.log(ret);
```

SendKey 前缀决定推送入口，无需区分版本：

| SendKey 形态 | 平台 | 实际请求地址 |
|---|---|---|
| `scx-<uid>-<token>` | Server酱 Max | `https://<uid>.max.ft07.com/<sendkey>.send` |
| `sctp<uid>t<token>` | Server酱³ (SC3) | `https://<uid>.push.ft07.com/send/<sendkey>.send` |
| 其余（`SCT…`） | Server酱 Turbo | `https://sctapi.ftqq.com/<sendkey>.send` |

> Max 的 Key **区分大小写**，SDK 不做大小写转换。`scx-` 开头但格式非法时会抛错，不会静默回落到 Turbo 入口。

想在不发请求的情况下确认某个 Key 会打到哪个地址，可以用 `resolveUrl`：

```js
import { resolveUrl } from 'serverchan-sdk';
resolveUrl('scx-1-xxxxxxxxxxxxxxxxxxxxxxxx'); // https://1.max.ft07.com/scx-1-xxxxxxxxxxxxxxxxxxxxxxxx.send
```

options:

```jsonc
{
    /** SC3 与 Max：标签列表，多个标签使用竖线分隔 */
    tags?: string;
    /** SC3 / SCT / Max：消息卡片的简短描述 */
    short?: string;
    /** SCT：是否隐藏调用IP，1为隐藏（SC3 与 Max 忽略） */
    noip?: 1;
    /** SCT：推送使用的消息通道，多个通道值用竖线隔开（SC3 与 Max 忽略） */
    channel?: string;
    /** SCT：消息抄送的 openid，多个 openid 用逗号或竖线分隔（SC3 与 Max 忽略） */
    openid?: string;
}
```
