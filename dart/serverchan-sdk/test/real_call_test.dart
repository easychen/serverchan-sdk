// 手工联调脚本：会真实发出请求，默认跳过，不参与 `dart test` 的常规断言。
//
// 想跑真机验证时，设置环境变量后再执行：
//   SERVERCHAN_REAL_SENDKEY='scx-1-xxxxxxxx' dart test test/real_call_test.dart --run-skipped
import 'dart:io';

import 'package:serverchan_sdk/serverchan_sdk.dart';
import 'package:test/test.dart';

void main() {
  final sendkey = Platform.environment['SERVERCHAN_REAL_SENDKEY'];

  group('Real API Call', () {
    test(
      'scSend 真实推送一条消息并返回 code 0',
      () async {
        expect(sendkey, isNotNull,
            reason: '需要设置环境变量 SERVERCHAN_REAL_SENDKEY');

        final response = await scSend(
          sendkey!,
          'Test from Dart SDK',
          desp: 'This is a test message sent from a Dart test.',
        );

        expect(response.code, 0);
        print('Response: ${response.code} / ${response.message}');
      },
      skip: sendkey == null
          ? '未设置 SERVERCHAN_REAL_SENDKEY，跳过真实推送'
          : false,
    );
  });
}
