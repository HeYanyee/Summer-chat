import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// 语音消息本地缓存。
///
/// 语音以 TOS 预签名链接发送（默认 1 小时过期）。为保证气泡可反复重播，
/// 发送时就把刚录制的文件拷入本地缓存；未命中时首次点击会从链接下载缓存。
/// 文件名取自链接 path 末段（发送端生成时即带唯一名 voice_<时间戳>.m4a），
/// 因此发送端与播放端命中同一缓存文件。
class VoiceAudioCache {
  VoiceAudioCache._();

  static const String _dirName = 'audio_cache';

  static String fileNameForUrl(String url) {
    try {
      final segs = Uri.parse(url)
          .pathSegments
          .where((s) => s.isNotEmpty)
          .toList();
      if (segs.isNotEmpty && segs.last.contains('.')) return segs.last;
    } catch (_) {}
    return 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
  }

  static Future<Directory> _dir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}$_dirName');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// 确保链接对应的语音已在本地：命中缓存直接返回路径；
  /// 否则下载到缓存；下载失败返回 null（调用方可回退到 UrlSource）。
  static Future<String?> ensureLocal(String url) async {
    final dir = await _dir();
    final file =
        File('${dir.path}${Platform.pathSeparator}${fileNameForUrl(url)}');
    try {
      if (await file.exists() && (await file.length()) > 0) {
        return file.path;
      }
      final resp = await http.get(Uri.parse(url));
      if (resp.statusCode != 200) {
        debugPrint('语音下载失败: HTTP ${resp.statusCode}');
        return null;
      }
      await file.writeAsBytes(resp.bodyBytes, flush: true);
      return file.path;
    } catch (e) {
      debugPrint('语音缓存失败: $e');
      return null;
    }
  }

  /// 发送语音时把已录制的本地文件拷入缓存（失败静默，不影响发送）。
  static Future<void> store(String url, String fromPath) async {
    try {
      final f = File(fromPath);
      if (!await f.exists()) return;
      final dir = await _dir();
      final target =
          File('${dir.path}${Platform.pathSeparator}${fileNameForUrl(url)}');
      if (await target.exists()) return;
      await f.copy(target.path);
    } catch (e) {
      debugPrint('语音缓存写入失败: $e');
    }
  }
}
