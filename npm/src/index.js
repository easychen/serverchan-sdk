// 使用运行时内置的全局 fetch（Node 18+ / Cloudflare Workers / Deno / Bun / 浏览器均已内置）

// 支持的 SendKey 前缀 → 推送入口：
//   scx-<uid>-<24位>       Server酱 Max：  https://<uid>.max.ft07.com/<sendkey>.send
//   sctp<uid>t<token>      Server酱³(SC3)：https://<uid>.push.ft07.com/send/<sendkey>.send
//   其余（SCT…）           Server酱Turbo： https://sctapi.ftqq.com/<sendkey>.send
//
// 注意：Max 的 Key 区分大小写，不要做任何大小写转换。
function resolveUrl(sendkey) {
    const key = String(sendkey).trim();

    if (key.startsWith('scx-')) {
        // uid 必须为正整数（无前导 0），且后面要跟着非空的 Key 主体。
        // 这里不把主体长度写死，避免 Max 以后调整 Key 长度时 SDK 跟着失效。
        const match = key.match(/^scx-([1-9][0-9]{0,19})-(.+)$/);
        if (!match) {
            throw new Error('Invalid sendkey format for "scx-" (expected scx-<uid>-<token>).');
        }
        // Max 服务端会校验子域名 uid 与 Key 的 uid 是否一致，必须用 <uid> 子域名，且不能打根域名。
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
export async function scSend(sendkey, title, desp = '', options = {}) {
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

    const result = await response.json();
    return result;
}

export { resolveUrl };
