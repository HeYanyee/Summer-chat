import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../../services/voice_service.dart';
import '../../services/voice_audio_cache.dart';
import '../../services/tos_service.dart';
import '../../services/timer_service.dart';
import '../../services/proactive_message_service.dart';
import '../../services/storage_service.dart';
import '../../utils/constants.dart';
import 'voice_call_page.dart';
import 'c_chat_controller.dart';
import '../../widgets/chat_menu.dart';
import '../../widgets/input_area.dart';
import 'character_details_page.dart';
import '../../widgets/chat_bubble.dart';
import 'package:intl/intl.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';

class CharacterChatPage extends StatefulWidget {
  final int characterCardId;

  const CharacterChatPage({super.key, required this.characterCardId});

  @override
  State<CharacterChatPage> createState() => _CharacterChatPageState();
}

class _CharacterChatPageState extends State<CharacterChatPage> {
  late final CharacterChatController _characterChatController;
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _showMenu = false;
  bool _isFocused = false;
  bool _showEmojiPicker = false;
  String? _selectedImagePath;

  /// 定时器触发事件订阅（AI 设置的定时器到期后刷新对话）
  StreamSubscription<int>? _timerSub;
  StreamSubscription<int>? _proactiveMessageSub;

  // ---- 语音输入（录音）----
  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  Timer? _recordTimer;
  Stopwatch? _recordWatch;
  String? _recordingPath; // 录音临时文件路径
  final ValueNotifier<int> _recordSeconds = ValueNotifier<int>(0);
  static const int _maxRecordSec = 60; // 单条最长 60 秒，到时自动结束
  bool _callOpen = false; // 语音通话进行中

  @override
  void initState() {
    super.initState();
    // 移到这里初始化
    _characterChatController = CharacterChatController(
      characterCardId: widget.characterCardId,
    );

    _characterChatController.addListener(() => setState(() {}));
    _characterChatController.initialize();
    VoiceService().initialize();

    // 监听定时器触发：AI 主动发送消息后刷新本会话对话记录
    _timerSub = TimerService().onTimerFired.listen(_onTimerFired);
    _proactiveMessageSub = ProactiveMessageService().onMessageSent.listen(
      _onTimerFired,
    );

    _focusNode.addListener(() {
      setState(() {
        _isFocused = _focusNode.hasFocus;
        if (_isFocused) {
          // 获得焦点时关闭菜单和表情选择器
          _showMenu = false;
          _showEmojiPicker = false;
        }
      });
    });
  }

  /// 定时器触发回调：仅当触发会话为本会话时刷新
  void _onTimerFired(int sessionId) {
    final card = _characterChatController.characterCard;
    if (card != null && card.session == sessionId) {
      _characterChatController.reloadFromDatabase();
    }
  }

  @override
  void dispose() {
    _timerSub?.cancel();
    _proactiveMessageSub?.cancel();
    _recordTimer?.cancel();
    // 页面销毁时若仍在录音，先取消再释放
    unawaited(() async {
      try {
        if (_isRecording) {
          await _recorder.cancel();
        }
      } catch (_) {}
      try {
        await _recorder.dispose();
      } catch (_) {}
    }());
    _recordSeconds.dispose();
    if (_recordingPath != null) _deleteFileAsync(_recordingPath!);
    _characterChatController.dispose();
    _focusNode.dispose();
    _textController.dispose();
    super.dispose();
  }

  // ============= 语音输入 =============

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  /// 时长毫秒 → mm:ss
  String _fmtDuration(int ms) {
    final s = ms ~/ 1000;
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }

  void _deleteFileAsync(String path) {
    try {
      final f = File(path);
      unawaited(() async {
        try {
          if (await f.exists()) {
            await f.delete();
          }
        } catch (e) {
          debugPrint('删除临时文件失败: $e');
        }
      }());
    } catch (_) {}
  }

  /// 1. 点击「录音」→ 请求权限并开始录音
  Future<void> _startVoiceRecording() async {
    if (_isRecording) return;
    if (_characterChatController.isGenerating) {
      _snack('请等 AI 回复完成后再录音');
      return;
    }
    _focusNode.unfocus();
    setState(() {
      _showMenu = false;
      _showEmojiPicker = false;
    });

    final allowed = await _recorder.hasPermission();
    if (!allowed) {
      _snack('未获得麦克风权限，请在系统设置中允许后重试');
      return;
    }
    if (!mounted) return;

    // 用唯一文件名，避免 TOS 上互相覆盖
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}${Platform.pathSeparator}'
        'voice_${DateTime.now().microsecondsSinceEpoch}.m4a';
    try {
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 64000,
          sampleRate: 44100,
          numChannels: 1,
        ),
        path: path,
      );
    } catch (e) {
      debugPrint('开始录音失败: $e');
      _snack('无法开始录音: $e');
      return;
    }

    _recordingPath = path;
    _recordWatch = Stopwatch()..start();
    _recordSeconds.value = 0;
    setState(() => _isRecording = true);

    _recordTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted) return;
      final ms = _recordWatch?.elapsedMilliseconds ?? 0;
      _recordSeconds.value = ms ~/ 1000;
      // 达到最长时长自动结束，进入确认弹窗
      if (_recordSeconds.value >= _maxRecordSec) {
        _recordTimer?.cancel();
        _recordTimer = null;
        _stopVoiceRecording();
      }
    });
  }

  /// 2. 点击「结束」→ 停止录音 → 弹出确认框（可试听/备注）→ 发送或取消
  Future<void> _stopVoiceRecording() async {
    if (!_isRecording) return;
    _recordTimer?.cancel();
    _recordTimer = null;
    final watch = _recordWatch;
    _recordWatch = null;
    final path = _recordingPath;
    _recordingPath = null;

    String? recordedPath;
    try {
      recordedPath = await _recorder.stop();
    } catch (e) {
      debugPrint('停止录音失败: $e');
    }
    if (!mounted) {
      if (recordedPath != null && recordedPath.isNotEmpty) {
        _deleteFileAsync(recordedPath);
      }
      return;
    }
    setState(() => _isRecording = false);

    final ms = watch?.elapsedMilliseconds ?? 0;
    if (recordedPath == null || recordedPath.isEmpty) {
      if (path != null) _deleteFileAsync(path);
      _snack('录音失败，请重试');
      return;
    }
    if (ms < 400) {
      _deleteFileAsync(recordedPath);
      _snack('录音太短，请至少说一句话');
      return;
    }

    // 确认框：试听 + 备注 + 发送/取消
    final descController = TextEditingController();
    final player = AudioPlayer();
    var previewing = false;
    var confirmed = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          void togglePreview() async {
            if (previewing) {
              await player.stop();
            } else {
              try {
                await player.play(DeviceFileSource(recordedPath!));
              } catch (e) {
                debugPrint('试听失败: $e');
                _snack('试听失败: $e');
              }
            }
            setDialogState(() => previewing = !previewing);
          }

          return AlertDialog(
            title: const Text('发送语音'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '时长 ${_fmtDuration(ms)}（点击可试听）',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: togglePreview,
                  icon: Icon(previewing ? Icons.stop_circle : Icons.play_arrow),
                  label: Text(previewing ? '停止试听' : '试听'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: '语音说明（可选，如：这段说的事情）',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  minLines: 1,
                  maxLines: 2,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('取消'),
              ),
              ElevatedButton(
                onPressed: () {
                  confirmed = true;
                  Navigator.pop(dialogContext);
                },
                child: const Text('发送'),
              ),
            ],
          );
        },
      ),
    );
    if (previewing) {
      try {
        await player.stop();
      } catch (_) {}
    }
    await player.dispose();
    descController.dispose();

    if (!confirmed) {
      _deleteFileAsync(recordedPath);
      _snack('已取消发送');
      return;
    }
    await _sendVoiceFile(recordedPath, ms, descController.text.trim());
  }

  /// 3. 取消录音（丢弃文件）
  Future<void> _cancelVoiceRecording() async {
    if (!_isRecording) return;
    _recordTimer?.cancel();
    _recordTimer = null;
    _recordWatch = null;
    try {
      await _recorder.cancel();
    } catch (e) {
      debugPrint('取消录音失败: $e');
    }
    final path = _recordingPath;
    _recordingPath = null;
    if (path != null) _deleteFileAsync(path);
    if (mounted) {
      setState(() => _isRecording = false);
      _snack('已取消录音');
    }
  }

  /// 4. 上传 TOS → 以 input_audio 形式发送给 AI（豆包 API 支持格式）
  Future<void> _sendVoiceFile(String path, int durationMs, String desc) async {
    _characterChatController.setGenerating(true);
    String url = '';
    try {
      url = await TosService.uploadFileAndGetUrl(path);
      if (url.isNotEmpty) {
        // 上传成功即把录音拷入本地缓存：预签名链接 1 小时后过期，
        // 缓存可保证历史气泡始终能重播（失败静默，不影响发送）。
        await VoiceAudioCache.store(url, path);
      }
    } catch (e) {
      debugPrint('语音上传失败: $e');
      if (mounted) _snack('语音上传失败: $e');
      return;
    } finally {
      _characterChatController.setGenerating(false);
      _deleteFileAsync(path);
    }
    if (url.isEmpty) {
      if (mounted) _snack('语音上传失败：未返回地址');
      return;
    }
    // 构造与图片一致的多媒体消息：input_audio + 可选 text 说明
    final List<Map<String, dynamic>> contentList = [
      {
        'type': 'input_audio',
        'input_audio': {'url': url, 'format': 'm4a'},
      },
    ];
    if (desc.isNotEmpty) {
      contentList.add({'type': 'text', 'text': desc});
    }
    _characterChatController.sendImageMessage(contentList);
  }

  /// 录音中的操作栏：计时 + 取消 + 结束
  Widget _buildRecordingBar() {
    return Container(
      color: const Color(0xFFFFF3E0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.mic, color: Colors.redAccent, size: 20),
          const SizedBox(width: 8),
          const Text(
            '录音中',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 6),
          ValueListenableBuilder<int>(
            valueListenable: _recordSeconds,
            builder: (context, seconds, _) {
              return Text(
                '已录 ${_fmtDuration(seconds * 1000)}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              );
            },
          ),
          const Spacer(),
          TextButton(onPressed: _cancelVoiceRecording, child: const Text('取消')),
          const SizedBox(width: 4),
          FilledButton.icon(
            onPressed: _stopVoiceRecording,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.redAccent,
              visualDensity: VisualDensity.compact,
            ),
            icon: const Icon(Icons.stop, size: 18),
            label: const Text('结束'),
          ),
        ],
      ),
    );
  }

  // ============= AI 语音通话 =============

  Future<void> _startVoiceCall() async {
    if (_callOpen) return;
    final card = _characterChatController.characterCard;
    if (card == null) return;
    if (_characterChatController.isGenerating) {
      _snack('请等 AI 回复完成后开始通话');
      return;
    }
    // 只有语音白名单模型支持通话（注意：存储的 modelName 是显示名，
    // 需经 provider 映射成真实 API 模型 id 再比对）
    String providerId = '';
    String displayModel = '';
    try {
      final session = await IsarStorageService.getSession(card.session);
      if (session != null) {
        final cfg = await IsarStorageService.getApiConfig(session.apiSource);
        providerId = cfg?.provider ?? '';
        displayModel = cfg?.modelName ?? '';
      }
    } catch (e) {
      debugPrint('获取模型失败: $e');
    }
    if (!mounted) return;
    if (!kVoiceInputModels.contains(providerId)) {
      _snack('该模型不支持语音通话');
      return;
    }
    setState(() {
      _showMenu = false;
      _callOpen = true;
    });
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VoiceCallPage(
          controller: _characterChatController,
          characterName: card.name,
          modelName: displayModel.isEmpty ? providerId : displayModel,
        ),
      ),
    );
    if (mounted) setState(() => _callOpen = false);
  }

  // 新增：切换表情选择器
  void _toggleEmojiPicker() {
    setState(() {
      _showEmojiPicker = !_showEmojiPicker;
      if (_showEmojiPicker) {
        // 显示表情时关闭键盘和菜单
        _focusNode.unfocus();
        _showMenu = false;
      }
    });
  }

  void showMenuPicker() {
    setState(() {
      _showMenu = !_showMenu;
      if (_showMenu) {
        // 打开菜单时移除输入框焦点
        _focusNode.unfocus();
        _showEmojiPicker = false; // 关闭表情选择器
      }
    });
  }

  // 新增：插入表情到输入框
  void _insertEmoji(String emoji) {
    final text = _textController.text;
    final selection = _textController.selection;
    if (selection.start == -1) {
      // 如果没有选中任何文本，则在光标位置插入表情
      _textController.text += emoji;
      _textController.selection = TextSelection.fromPosition(
        TextPosition(offset: text.length + emoji.length),
      );
      return;
    }
    final newText = text.replaceRange(selection.start, selection.end, emoji);

    _textController.text = newText;
    _textController.selection = selection.copyWith(
      baseOffset: selection.start + emoji.length,
      extentOffset: selection.start + emoji.length,
    );
  }

  // 图片上传窗口
  void _showImageUploadDialog() async {
    // 1. 选择图片
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return;
    if (!mounted) return;

    setState(() {
      _selectedImagePath = result.files.single.path;
    });

    // 2. 弹窗输入说明
    showDialog(
      context: context,
      builder: (context) {
        final descController = TextEditingController();
        return AlertDialog(
          title: const Text('发送图片'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _selectedImagePath ?? '',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                decoration: const InputDecoration(
                  labelText: '图片说明（可选）',
                  border: OutlineInputBorder(),
                ),
                minLines: 1,
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  _selectedImagePath = null;
                });
              },
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () async {
                final desc = descController.text.trim();
                Navigator.pop(context);

                if (_selectedImagePath == null) return;

                // 3. 上传图片到TOS，获取URL
                _characterChatController.setGenerating(true);
                String url = '';
                try {
                  url = await TosService.uploadFileAndGetUrl(
                    _selectedImagePath!,
                  );
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('图片上传失败: $e')));
                  return;
                }
                _characterChatController.setGenerating(false);
                // 4. 构造消息内容
                final List<Map<String, dynamic>> contentList = [
                  {
                    "type": "image_url",
                    "image_url": {"url": url},
                  },
                ];
                if (desc.isNotEmpty) {
                  contentList.add({"type": "text", "text": desc});
                }
                // 5. 发送消息
                _characterChatController.sendImageMessage(contentList);

                setState(() {
                  _selectedImagePath = null;
                });
              },
              child: const Text('发送'),
            ),
          ],
        );
      },
    );
  }

  void _navigateToSettings(BuildContext context) {
    if (_characterChatController.characterCard == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CharacterDetailsPage(
          card: _characterChatController.characterCard!,
          onSettingsSaved: (card) {
            _characterChatController.updateCharacterCard(card);
            setState(() {
              // _characterChatController.characterCard=card;
            });
          },
        ),
      ),
    ).then((_) {
      // 从详情页返回后强制重新加载：
      // 云端导入并覆盖角色卡会生成新的 session，需刷新对话记录
      _characterChatController.reloadFromDatabase();
    });
  }

  String _formatTime(DateTime timestamp) {
    if (!_characterChatController.dateFormatInitialized) return '';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    if (timestamp.isAfter(today)) {
      return DateFormat('HH:mm').format(timestamp);
    } else if (timestamp.isAfter(yesterday)) {
      return '昨天 ${DateFormat('HH:mm').format(timestamp)}';
    } else {
      return '${DateFormat('MM/dd').format(timestamp)} ${DateFormat('HH:mm').format(timestamp)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_characterChatController.isLoading ||
        !_characterChatController.dateFormatInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_characterChatController.characterCard?.name ?? ''),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => _navigateToSettings(context),
          ),
        ],
      ),
      body: Stack(
        children: [
          if (_showMenu)
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => setState(() => _showMenu = false),
            ),
          Container(
            color: Theme.of(context).colorScheme.secondary,
            child: Column(
              children: [
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final visible = _characterChatController.messages;
                      return ListView.builder(
                        reverse: true,
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 8,
                        ),
                        itemCount: visible.length,
                        itemBuilder: (context, index) {
                          final msg = visible[visible.length - 1 - index];
                          final isLastMessage = index == 0;

                          int? verIdx;
                          int? verTotal;
                          VoidCallback? prevCb;
                          VoidCallback? nextCb;
                          if (msg.versionGroup != null) {
                            final siblings = _characterChatController
                                .getVersionsForGroup(msg.versionGroup!);
                            verTotal = siblings.length;
                            final idx = siblings.indexWhere(
                              (m) => m.id == msg.id,
                            );
                            verIdx = idx == -1 ? null : idx + 1;
                            if (verIdx != null) {
                              if (verIdx > 1) {
                                prevCb = () async {
                                  await _characterChatController.chooseVersion(
                                    siblings[verIdx! - 2],
                                  );
                                };
                              }
                              if (verIdx < verTotal) {
                                nextCb = () async {
                                  await _characterChatController.chooseVersion(
                                    siblings[verIdx!],
                                  );
                                };
                              }
                            }
                          }

                          return ChatBubble(
                            key: ValueKey(
                              '${msg.id}_${msg.timestamp}_${msg.isChosen}',
                            ),
                            message: msg,
                            role: msg.role,
                            timestampText: _formatTime(msg.timestamp),
                            horizontalMargin: 8,
                            isLastMessage: isLastMessage,
                            hideReasoning:
                                _characterChatController
                                    .characterCard
                                    ?.hideReasoningBubbles ??
                                false, // 传递设置
                            onRollbackComplete: () =>
                                _characterChatController.loadMessages(),
                            onRollbackRequested:
                                _characterChatController.handleRollback,
                            onRegenerateRequested:
                                _characterChatController.regenerateLastMessage,
                            onStartLoading: () =>
                                _characterChatController.setGenerating(true),
                            onStopLoading: () =>
                                _characterChatController.setGenerating(false),
                            versionIndex: verIdx,
                            versionTotal: verTotal,
                            onPrevVersion: prevCb,
                            onNextVersion: nextCb,
                          );
                        },
                      );
                    },
                  ),
                ),
                if (_characterChatController.isGenerating)
                  const LinearProgressIndicator(),
                SafeArea(
                  child: Column(
                    children: [
                      // 录音中：显示计时与结束按钮，隐藏菜单/表情
                      if (_isRecording) _buildRecordingBar(),
                      if (!_isRecording && _showMenu)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ChatMenu(
                            onEmoji: _toggleEmojiPicker,
                            onImage: _showImageUploadDialog, // 直接传递方法
                            onVoice: _startVoiceRecording,
                            onCall: _startVoiceCall, // AI 语音通话
                          ),
                        ),
                      if (!_isRecording && _showEmojiPicker) // 新增：表情选择器
                        LayoutBuilder(
                          builder: (context, constraints) {
                            // 动态计算列数和高度
                            final width = constraints.maxWidth;
                            final emojiSizeMax = 24.0;
                            final columnCount = (width / emojiSizeMax / 2)
                                .toInt(); //(width / 50).clamp(5, 10).floor(); // 5-10列动态调整
                            final height =
                                200.0; //constraints.maxHeight * 0.4; // 占可用高度的40%

                            return SizedBox(
                              height: height,
                              child: EmojiPicker(
                                onEmojiSelected: (category, emoji) {
                                  _insertEmoji(emoji.emoji);
                                },
                                config: Config(
                                  emojiViewConfig: EmojiViewConfig(
                                    columns: columnCount, // 动态列数
                                    emojiSizeMax:
                                        emojiSizeMax, //32.0 * (columnCount / 7), // 根据列数缩放表情大小
                                    recentsLimit: 28,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      InputArea(
                        controller: _textController, // 传入controller
                        onSend: (text) {
                          _characterChatController.sendMessage(text);
                          setState(
                            () => _showEmojiPicker = false,
                          ); // 发送后关闭表情选择器
                        },
                        isGenerating: _characterChatController.isGenerating,
                        showMenu: _showMenu,
                        showMenuPicker: showMenuPicker, // 新增回调
                        toggleEmojiPicker: _toggleEmojiPicker, // 新增回调
                        focusNode: _focusNode,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
