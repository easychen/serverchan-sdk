import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:serverchan_sdk/serverchan_sdk.dart';
import 'package:test/test.dart';

const maxKey = 'scx-1-abcdefghijklmnopqrstuvwx';
const sc3Key = 'sctp1234tABCDEFGHIJKLMNOPQRSTUVWX';
const sctKey = 'SCT1234Tabcdefghijklmnopqrstuvwx';

void main() {
  group('ScSendOptions', () {
    test('toJson should return correct JSON map', () {
      ScSendOptions options = ScSendOptions(
        tags: 'test,tag',
        shortDesc: 'This is a short description',
        noip: 1,
        channel: 'email',
        openid: 'open123',
      );

      expect(options.toJson(), {
        'tags': 'test,tag',
        'short': 'This is a short description',
        'noip': 1,
        'channel': 'email',
        'openid': 'open123',
      });
    });
  });

  group('ScSendResponse', () {
    test('fromJson should parse JSON correctly', () {
      Map<String, dynamic> jsonResponse = {
        'code': 0,
        'message': 'success',
        'data': null,
      };

      ScSendResponse response = ScSendResponse.fromJson(jsonResponse);

      expect(response.code, 0);
      expect(response.message, 'success');
      expect(response.data, null);
    });
  });

  group('resolveUrl', () {
    test('scx- key 走 Max 入口，且使用 <uid> 子域名', () {
      expect(resolveUrl(maxKey), 'https://1.max.ft07.com/$maxKey.send');
    });

    test('scx- key 的 uid 取自 Key 本身，不写死', () {
      const key = 'scx-98765-abcdefghijklmnopqrstuvwx';
      expect(resolveUrl(key), 'https://98765.max.ft07.com/$key.send');
    });

    test('sctp key 走 SC3 入口', () {
      expect(
        resolveUrl(sc3Key),
        'https://1234.push.ft07.com/send/$sc3Key.send',
      );
    });

    test('其它 key 走 SCT 入口', () {
      expect(resolveUrl(sctKey), 'https://sctapi.ftqq.com/$sctKey.send');
    });

    test('key 前后空白会被忽略', () {
      expect(resolveUrl('  $maxKey  '), 'https://1.max.ft07.com/$maxKey.send');
    });

    test('非法 scx- key 抛错，不能静默回落到 SCT', () {
      for (final bad in [
        'scx-abc-xxxxxxxxxxxxxxxxxxxxxxxx',
        'scx-0-xxxxxxxxxxxxxxxxxxxxxxxx',
        'scx-',
        'scx-1-',
      ]) {
        expect(() => resolveUrl(bad), throwsArgumentError, reason: '应抛错: $bad');
      }
    });

    test('非法 sctp key 抛错', () {
      expect(() => resolveUrl('sctp-not-a-real-key'), throwsArgumentError);
    });
  });

  group('scSend API function', () {
    test('scSend should make a POST request and return ScSendResponse',
        () async {
      late http.Request captured;
      final mockClient = MockClient((http.Request request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'code': 0,
            'message': 'success',
            'data': null,
          }),
          200,
          headers: {'Content-Type': 'application/json'},
        );
      });

      const title = 'Test Title';
      const desp = 'This is a test message.';

      ScSendOptions options = ScSendOptions(
        tags: 'test',
        shortDesc: 'Test short desc',
        noip: 1,
      );

      final response = await scSend(maxKey, title,
          desp: desp, options: options, client: mockClient);

      expect(response.code, 0);
      expect(response.message, 'success');
      // 请求必须打到 Max 的 uid 子域名
      expect(captured.url.toString(), 'https://1.max.ft07.com/$maxKey.send');
      expect(jsonDecode(captured.body), {
        'title': title,
        'desp': desp,
        'tags': 'test',
        'short': 'Test short desc',
        'noip': 1,
      });
    });
  });
}
