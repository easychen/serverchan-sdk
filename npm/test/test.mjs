import { test } from 'node:test';
import assert from 'node:assert/strict';
import { resolveUrl, scSend } from '../src/index.js';

const MAX_KEY = 'scx-1-abcdefghijklmnopqrstuvwx';
const SC3_KEY = 'sctp1234tABCDEFGHIJKLMNOPQRSTUVWX';
const SCT_KEY = 'SCT1234Tabcdefghijklmnopqrstuvwx';

test('scx- key 走 Max 入口，且使用 <uid> 子域名', () => {
    assert.equal(resolveUrl(MAX_KEY), `https://1.max.ft07.com/${MAX_KEY}.send`);
});

test('scx- key 的 uid 取自 Key 本身，不写死', () => {
    const key = 'scx-98765-abcdefghijklmnopqrstuvwx';
    assert.equal(resolveUrl(key), `https://98765.max.ft07.com/${key}.send`);
});

test('sctp key 走 SC3 入口', () => {
    assert.equal(
        resolveUrl(SC3_KEY),
        `https://1234.push.ft07.com/send/${SC3_KEY}.send`
    );
});

test('其它 key 走 SCT 入口', () => {
    assert.equal(resolveUrl(SCT_KEY), `https://sctapi.ftqq.com/${SCT_KEY}.send`);
});

test('key 前后空白会被忽略', () => {
    assert.equal(resolveUrl(`  ${MAX_KEY}  `), `https://1.max.ft07.com/${MAX_KEY}.send`);
});

test('非法 scx- key 抛错，不能静默回落到 SCT', () => {
    for (const bad of ['scx-abc-xxxxxxxxxxxxxxxxxxxxxxxx', 'scx-0-xxxxxxxxxxxxxxxxxxxxxxxx', 'scx-', 'scx-1-']) {
        assert.throws(() => resolveUrl(bad), /Invalid sendkey format/, `应抛错: ${bad}`);
    }
});

test('非法 sctp key 抛错', () => {
    assert.throws(() => resolveUrl('sctp-not-a-real-key'), /Invalid sendkey format/);
});

test('scSend 用正确 URL 和参数发出请求（替换全局 fetch）', async () => {
    const original = globalThis.fetch;
    let captured;
    globalThis.fetch = async (url, init) => {
        captured = { url, init };
        return {
            json: async () => ({ code: 0, message: '', data: { pushid: '1' } }),
        };
    };
    try {
        const ret = await scSend(MAX_KEY, '标题', '正文', { tags: '运维|告警' });
        assert.equal(ret.code, 0);
        assert.equal(captured.url, `https://1.max.ft07.com/${MAX_KEY}.send`);
        assert.equal(captured.init.method, 'POST');
        assert.deepEqual(JSON.parse(captured.init.body), {
            title: '标题',
            desp: '正文',
            tags: '运维|告警',
        });
    } finally {
        globalThis.fetch = original;
    }
});
