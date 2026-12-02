import 'dart:convert';
import 'package:http/http.dart' as http;

class ScSendOptions {
  String? tags;
  String? shortDesc;
  int? noip;
  String? channel;
  String? openid;

  ScSendOptions(
      {this.tags, this.shortDesc, this.noip, this.channel, this.openid});

  Map<String, dynamic> toJson() {
    return {
      if (tags != null) 'tags': tags,
      if (shortDesc != null) 'short': shortDesc,
      if (noip != null) 'noip': noip,
      if (channel != null) 'channel': channel,
      if (openid != null) 'openid': openid,
    };
  }
}

class ScSendResponse {
  int code;
  String message;
  dynamic data;

  ScSendResponse({required this.code, required this.message, this.data});

  factory ScSendResponse.fromJson(Map<String, dynamic> json) {
    return ScSendResponse(
      code: json['code'],
      message: json['message'],
      data: json['data'],
    );
  }
}

/// 根据 SendKey 前缀解析出推送入口 URL（不做网络请求）。
///
/// 支持的 SendKey 前缀：
/// - `scx-<uid>-<token>`  → Server酱 Max：`https://<uid>.max.ft07.com/<sendkey>.send`
/// - `sctp<uid>t<token>`  → Server酱³(SC3)：`https://<uid>.push.ft07.com/send/<sendkey>.send`
/// - 其余（`SCT…`）       → Server酱Turbo：`https://sctapi.ftqq.com/<sendkey>.send`
///
/// Key 以 `scx-` 或 `sctp` 开头但格式非法时抛出 [ArgumentError]。
/// 注意：Max 的 Key 区分大小写，不做任何大小写转换。
String resolveUrl(String sendkey) {
  final key = sendkey.trim();

  if (key.startsWith('scx-')) {
    // uid 必须为正整数（无前导 0），后面跟非空的 Key 主体。
    // 不把主体长度写死，避免 Max 以后调整 Key 长度时 SDK 跟着失效。
    final match = RegExp(r'^scx-([1-9][0-9]{0,19})-(.+)$').firstMatch(key);
    if (match == null) {
      throw ArgumentError(
          'Invalid sendkey format for "scx-" (expected scx-<uid>-<token>).');
    }
    // Max 服务端会校验子域名 uid 与 Key 的 uid 是否一致，必须用 <uid> 子域名，且不能打根域名。
    return 'https://${match.group(1)}.max.ft07.com/$key.send';
  }

  if (key.startsWith('sctp')) {
    final match = RegExp(r'^sctp(\d+)t').firstMatch(key);
    if (match == null) {
      throw ArgumentError('Invalid sendkey format for "sctp".');
    }
    return 'https://${match.group(1)}.push.ft07.com/send/$key.send';
  }

  return 'https://sctapi.ftqq.com/$key.send';
}

Future<ScSendResponse> scSend(
  String sendkey,
  String title, {
  String desp = '',
  ScSendOptions? options,
  http.Client? client, // 新增参数
}) async {
  // 使用传入的 client 或默认的 http.Client()
  client ??= http.Client();

  final url = resolveUrl(sendkey);

  Map<String, dynamic> params = {
    'title': title,
    'desp': desp,
    if (options != null) ...options.toJson(),
  };

  final response = await client.post(
    Uri.parse(url),
    headers: {'Content-Type': 'application/json;charset=utf-8'},
    body: jsonEncode(params),
  );

  final result = jsonDecode(response.body);
  return ScSendResponse.fromJson(result);
}
