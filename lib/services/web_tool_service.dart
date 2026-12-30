import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../utils/constants.dart';
import 'storage_service.dart';

class WebToolException implements Exception {
  final String message;

  const WebToolException(this.message);

  @override
  String toString() => message;
}

/// DeepSeek 工具 API：网页搜索 + 网页抓取。
///
/// 只使用在「工具 → API配置 → 网页工具 API 配置」中单独填写的 API Key，
/// 不会复用聊天模型或 TTS 的配置。
class WebToolService {
  static const int defaultSearchCount = 5;
  static const int maxSearchCount = 10;

  /// 单次工具返回给 AI 的最大字符数，避免网页正文撑爆上下文。
  static const int maxOutputChars = 12000;
  static const int _maxSearchContentChars = 4000;
  static const Duration _requestTimeout = Duration(seconds: 45);

  static String _asString(dynamic value) =>
      value == null ? '' : value.toString().trim();

  static String _truncate(String value, int maxChars) {
    if (value.length <= maxChars) return value;
    if (maxChars <= 0) return '';
    return '${value.substring(0, maxChars)}…';
  }

  String _friendlyHttpError(int statusCode, String detail) {
    String prefix;
    if (statusCode == 400) {
      prefix = '请求参数不合法';
    } else if (statusCode == 401) {
      prefix = 'DeepSeek API Key 无效或已过期';
    } else if (statusCode == 402) {
      prefix = 'DeepSeek 账户余额不足';
    } else if (statusCode == 403) {
      prefix = '网页抓取被安全策略拒绝';
    } else if (statusCode == 404) {
      prefix = '未能获取到可用的网页内容（URL 不可用、被站点拦截或无正文）';
    } else if (statusCode == 408) {
      prefix = '请求超时，请稍后重试';
    } else if (statusCode == 413) {
      prefix = '请求内容过大';
    } else if (statusCode == 429) {
      prefix = '请求过于频繁，请稍后重试';
    } else if (statusCode >= 500) {
      prefix = 'DeepSeek 服务暂时不可用，请稍后重试';
    } else {
      prefix = '请求失败';
    }
    final extra = detail.trim();
    return 'HTTP $statusCode：$prefix${extra.isEmpty ? '' : '（$extra）'}';
  }

  static String? _extractErrorMessage(Map<String, dynamic>? data) {
    final error = data?['error'];
    if (error is Map) {
      final message = _asString(error['message']);
      if (message.isNotEmpty) return message;
    }
    return null;
  }

  Future<Map<String, dynamic>> _postJson(
    String url,
    Map<String, dynamic> body,
  ) async {
    final config = await IsarStorageService.getWebToolConfig();
    final apiKey = config?.apiKey.trim() ?? '';
    if (apiKey.isEmpty) {
      throw const WebToolException(
        '尚未配置 DeepSeek 网页工具 API Key，请前往 工具 → API配置 → 网页工具 API 配置 填写。',
      );
    }

    http.Response response;
    try {
      response = await http
          .post(
            Uri.parse(url),
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(_requestTimeout);
    } on TimeoutException {
      throw const WebToolException('DeepSeek 网页工具请求超时，请稍后重试。');
    } catch (e) {
      throw WebToolException('网络请求失败：$e');
    }

    Map<String, dynamic>? data;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map) data = decoded.cast<String, dynamic>();
    } catch (_) {
      // 非 JSON 错误页在下面统一处理。
    }

    if (response.statusCode != 200) {
      final detail =
          _extractErrorMessage(data) ?? _truncate(response.body.trim(), 300);
      throw WebToolException(_friendlyHttpError(response.statusCode, detail));
    }
    if (data == null) {
      throw const WebToolException('DeepSeek 网页工具返回了无法解析的响应。');
    }
    return data;
  }

  /// 文本网页搜索。返回给 AI 的精简结构化文本（默认不附正文）。
  Future<String> search({
    required String query,
    int count = defaultSearchCount,
    bool needContent = false,
    String? oriQuestion,
  }) async {
    final q = query.trim();
    if (q.isEmpty) {
      throw const WebToolException('搜索失败：query 不能为空。');
    }
    if (q.length > 10000) {
      throw const WebToolException('搜索失败：query 不能超过 10000 个字符。');
    }
    final safeCount = count.clamp(1, maxSearchCount).toInt();
    final body = <String, dynamic>{
      'type': 'text',
      'query': q,
      'count': safeCount,
      'need_content': needContent,
    };
    final original = oriQuestion?.trim() ?? '';
    if (original.isNotEmpty) {
      body['ori_question'] = original.length > 10000
          ? original.substring(0, 10000)
          : original;
    }

    final data = await _postJson(ApiConstants.deepseekSearchUrl, body);
    final results = data['results'];
    if (results is! List || results.isEmpty) {
      return '未找到与“$q”相关的网页结果。';
    }

    final out = StringBuffer('【网页搜索结果】查询：$q\n');
    var included = 0;
    for (var index = 0; index < results.length; index++) {
      final raw = results[index];
      if (raw is! Map) continue;
      final result = raw.cast<String, dynamic>();
      final title = _asString(result['title']);
      final url = _asString(result['url']);
      final summary = _asString(result['summary']);
      final snippet = _asString(result['snippet']);
      final content = _asString(result['content']);
      final siteName = _asString(result['site_name']);
      final date = _asString(result['date']);
      final authority = _asString(result['authority']);
      final score = _asString(result['rerank_score']);

      final block = StringBuffer();
      block.writeln('${included + 1}. ${title.isEmpty ? '（无标题）' : title}');
      if (url.isNotEmpty) block.writeln('链接：$url');
      final meta = <String>[];
      if (siteName.isNotEmpty) meta.add('来源：$siteName');
      if (date.isNotEmpty) meta.add('时间：$date');
      if (authority.isNotEmpty) meta.add('权威性：$authority');
      if (score.isNotEmpty) meta.add('相关度：$score');
      if (meta.isNotEmpty) block.writeln(meta.join(' | '));
      final digest = summary.isNotEmpty ? summary : snippet;
      if (digest.isNotEmpty) block.writeln('摘要：$digest');
      if (needContent && content.isNotEmpty) {
        block.writeln('正文：${_truncate(content, _maxSearchContentChars)}');
      }
      final text = '${block.toString().trimRight()}\n';

      if (out.length + text.length > maxOutputChars) {
        final remaining = maxOutputChars - out.length;
        if (remaining > 300) {
          out.writeln(_truncate(text.trimRight(), remaining));
          included++;
        }
        out.writeln('（结果已达到输出长度上限，已省略剩余 ${results.length - included} 条）');
        break;
      }
      out.writeln(text);
      included++;
    }

    if (included == 0) {
      return '未找到与“$q”相关的网页结果。';
    }
    return out.toString().trimRight();
  }

  /// 抓取单个网页并返回 Markdown 正文（标题 + 正文）。
  Future<String> fetch(String url) async {
    final target = url.trim();
    final parsed = Uri.tryParse(target);
    if (parsed == null ||
        (parsed.scheme != 'http' && parsed.scheme != 'https') ||
        parsed.host.isEmpty) {
      throw const WebToolException('抓取失败：url 必须是有效的 HTTP/HTTPS 地址。');
    }
    if (parsed.userInfo.isNotEmpty) {
      throw const WebToolException('抓取失败：URL 不能携带用户名或密码。');
    }
    if (target.length > 8192) {
      throw const WebToolException('抓取失败：URL 不能超过 8192 个字符。');
    }

    final data = await _postJson(ApiConstants.deepseekFetchUrl, {
      'url': target,
    });
    final title = _asString(data['title']);
    final content = _asString(data['content']);
    if (content.isEmpty) {
      return '网页抓取成功，但没有可提取的正文：$target';
    }

    final out = StringBuffer('【网页内容】\n');
    if (title.isNotEmpty) out.writeln('标题：$title');
    out.writeln('URL：$target');
    out.writeln();
    out.write(_truncate(content, maxOutputChars));
    if (content.length > maxOutputChars) {
      out.writeln('\n（正文已截断，原文共 ${content.length} 个字符）');
    }
    return out.toString().trimRight();
  }
}
