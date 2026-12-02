import re

import requests

# 支持的 SendKey 前缀 → 推送入口：
#   scx-<uid>-<token>       Server酱 Max：  https://<uid>.max.ft07.com/<sendkey>.send
#   sctp<uid>t<token>       Server酱³(SC3)：https://<uid>.push.ft07.com/send/<sendkey>.send
#   其余（SCT…）            Server酱Turbo： https://sctapi.ftqq.com/<sendkey>.send
#
# 注意：Max 的 Key 区分大小写，不要做任何大小写转换。

_SCX_RE = re.compile(r'^scx-([1-9][0-9]{0,19})-(.+)$')
_SCTP_RE = re.compile(r'^sctp(\d+)t')


def resolve_url(sendkey):
    """根据 SendKey 前缀解析出推送入口 URL（不做网络请求）。

    Key 以 scx- 或 sctp 开头但格式非法时抛出 ValueError。
    """
    key = str(sendkey).strip()

    if key.startswith('scx-'):
        # uid 必须为正整数（无前导 0），后面跟非空的 Key 主体。
        # 不把主体长度写死，避免 Max 以后调整 Key 长度时 SDK 跟着失效。
        match = _SCX_RE.match(key)
        if not match:
            raise ValueError('Invalid sendkey format for "scx-" (expected scx-<uid>-<token>).')
        # Max 服务端会校验子域名 uid 与 Key 的 uid 是否一致，必须用 <uid> 子域名，且不能打根域名。
        return f'https://{match.group(1)}.max.ft07.com/{key}.send'

    if key.startswith('sctp'):
        match = _SCTP_RE.match(key)
        if not match:
            raise ValueError('Invalid sendkey format for "sctp".')
        return f'https://{match.group(1)}.push.ft07.com/send/{key}.send'

    return f'https://sctapi.ftqq.com/{key}.send'


def sc_send(sendkey, title, desp='', options=None):
    if options is None:
        options = {}

    url = resolve_url(sendkey)

    params = {
        'title': title,
        'desp': desp,
        **options
    }
    headers = {
        'Content-Type': 'application/json;charset=utf-8'
    }
    response = requests.post(url, json=params, headers=headers)
    result = response.json()
    return result
