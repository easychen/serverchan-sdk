# -*- coding: utf-8 -*-
"""serverchan-sdk 的单元测试：只验证 URL 解析与参数组装，不发真实请求。

运行：python3 -m unittest discover -s test -v   （在 pip/ 目录下）
"""
import unittest
from unittest.mock import patch

from serverchan_sdk import resolve_url, sc_send

MAX_KEY = 'scx-1-abcdefghijklmnopqrstuvwx'
SC3_KEY = 'sctp1234tABCDEFGHIJKLMNOPQRSTUVWX'
SCT_KEY = 'SCT1234Tabcdefghijklmnopqrstuvwx'


class TestResolveUrl(unittest.TestCase):
    def test_max_key_uses_uid_subdomain(self):
        self.assertEqual(resolve_url(MAX_KEY), f'https://1.max.ft07.com/{MAX_KEY}.send')

    def test_max_uid_comes_from_key(self):
        key = 'scx-98765-abcdefghijklmnopqrstuvwx'
        self.assertEqual(resolve_url(key), f'https://98765.max.ft07.com/{key}.send')

    def test_sc3_key(self):
        self.assertEqual(
            resolve_url(SC3_KEY),
            f'https://1234.push.ft07.com/send/{SC3_KEY}.send',
        )

    def test_sct_key(self):
        self.assertEqual(resolve_url(SCT_KEY), f'https://sctapi.ftqq.com/{SCT_KEY}.send')

    def test_whitespace_is_trimmed(self):
        self.assertEqual(resolve_url(f'  {MAX_KEY}  '), f'https://1.max.ft07.com/{MAX_KEY}.send')

    def test_invalid_scx_raises_and_does_not_fall_back_to_sct(self):
        for bad in (
            'scx-abc-xxxxxxxxxxxxxxxxxxxxxxxx',
            'scx-0-xxxxxxxxxxxxxxxxxxxxxxxx',
            'scx-',
            'scx-1-',
        ):
            with self.subTest(key=bad):
                with self.assertRaises(ValueError):
                    resolve_url(bad)

    def test_invalid_sctp_raises(self):
        with self.assertRaises(ValueError):
            resolve_url('sctp-not-a-real-key')


class TestScSend(unittest.TestCase):
    @patch('serverchan_sdk.requests.post')
    def test_posts_to_max_url_with_params(self, mock_post):
        mock_post.return_value.json.return_value = {'code': 0, 'message': '', 'data': {}}

        ret = sc_send(MAX_KEY, '标题', '正文', {'tags': '运维|告警'})

        self.assertEqual(ret['code'], 0)
        url = mock_post.call_args[0][0]
        self.assertEqual(url, f'https://1.max.ft07.com/{MAX_KEY}.send')
        self.assertEqual(
            mock_post.call_args[1]['json'],
            {'title': '标题', 'desp': '正文', 'tags': '运维|告警'},
        )


if __name__ == '__main__':
    unittest.main()
