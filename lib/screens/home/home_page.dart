// import 'package:flutter/material.dart';
// import 'package:file_picker/file_picker.dart';
// import 'package:permission_handler/permission_handler.dart';
import 'package:summer/utils/constants.dart';
import 'dart:io';
import 'package:video_player/video_player.dart';
import '../../services/storage_service.dart';
// lib/screens/sound_mixer_screen.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'sound_controller.dart';
import '../../widgets/sound_widgets.dart';
import 'live2d_page.dart';
import 'live2d_touch_regions.dart';
import 'companion_controller.dart';
import 'companion_chat_bar.dart';

class WhiteNoiseMixer extends StatelessWidget {
  const WhiteNoiseMixer({super.key});

  @override
  Widget build(BuildContext context) {
    // 控制器已在 HomePage 中初始化
    
    return Container(
      color: Colors.white.withValues(alpha: 0.95),
      child: SafeArea(
        child: Obx(() {
          final controller = Get.find<SoundMixerController>();
          
          // 显示加载状态
          if (controller.isLoading.value) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('加载声音文件...'),
                ],
              ),
            );
          }
          
          // 正常显示内容
          return Column(
            children: [
              CategoryTabs(),
              const Expanded(
                child: SoundGrid(),
              ),
              // NowPlayingBar(),
            ],
          );
        }),
      ),
    );
  }

}

// ==================== 声音网格组件 ====================

class SoundGrid extends StatelessWidget {
  const SoundGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SoundMixerController>();
    
    return Obx(() {
      final sounds = controller.getSoundsByCategory(controller.selectedCategory.value);
      
      if (sounds.isEmpty) {
        return EmptyStateWidget(
          message: '该分类暂无声音',
          emoji: '🎵',
        );
      }
      
      // 计算卡片宽度和期望的高度
      final screenWidth = MediaQuery.of(context).size.width;
      final padding = 16.0 * 2; // 左右内边距
      final spacing = 12.0 * 4; // 5列有4个间距
      final cardWidth = (screenWidth - padding - spacing) / 5;
      final desiredHeight = 80.0; // 你想要的高度
      
      // 计算宽高比
      final aspectRatio = cardWidth / desiredHeight;
      
      // 音乐卡片网格
      return GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: aspectRatio, // 使用计算出的比例
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: sounds.length,
        itemBuilder: (context, index) {
          return SoundCard(sound: sounds[index]);
        },
      );
    });
  }
}


// ==================== HomePage ====================

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  bool _isMusicPanelOpen = false;
  late AnimationController _animationController;
  late Animation<double> _slideAnimation;
  late Animation<double> _fadeAnimation;
  
  // 添加一个标志来跟踪控制器是否已初始化
  bool _isControllerInitialized = false;

  // 壁纸相关
  String? _wallpaperPath;
  bool _isVideoWallpaper = false;
  VideoPlayerController? _wallpaperVideoController;

  // 陪伴页对话气泡区是否展开（展开时隐藏右下角悬浮按钮）
  bool _bubblesExpanded = true;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    
    _slideAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    // 预先初始化控制器，但不显示面板
    _initControllers();
    _loadWallpaper();
    _loadBubblesExpanded();
  }

  /// 读取陪伴页气泡区展开状态（持久化）
  Future<void> _loadBubblesExpanded() async {
    try {
      final storage = ToolStorageService();
      await storage.initialize();
      final expanded = await storage.loadCompanionBubblesExpanded();
      if (mounted && expanded != _bubblesExpanded) {
        setState(() => _bubblesExpanded = expanded);
      }
    } catch (e) {
      debugPrint('读取陪伴气泡展开状态失败: $e');
    }
  }

  /// 展开/收起状态变化：更新按钮显隐并持久化
  void _onBubblesExpandedChanged(bool expanded) {
    if (expanded == _bubblesExpanded) return;
    setState(() => _bubblesExpanded = expanded);
    _persistBubblesExpanded(expanded);
  }

  /// 持久化气泡区展开状态（失败不影响交互）
  Future<void> _persistBubblesExpanded(bool expanded) async {
    try {
      final storage = ToolStorageService();
      await storage.initialize();
      await storage.saveCompanionBubblesExpanded(expanded);
    } catch (e) {
      debugPrint('保存陪伴气泡展开状态失败: $e');
    }
  }

  Future<void> _loadWallpaper() async {
    try {
      final storage = ToolStorageService();
      await storage.initialize();
      final saved = await storage.loadWallpaperPath();
      if (saved == null || saved.isEmpty) return;

      final file = File(saved);
      if (!await file.exists()) {
        // 如果文件已不存在，则删除保存记录
        await storage.deleteWallpaperPath();
        return;
      }

      final extension = saved.split('.').last.toLowerCase();
      const videoExtensions = ['mp4', 'mov', 'avi', 'mkv', 'wmv', 'flv', 'webm', 'm4v'];
      final isVideo = videoExtensions.contains(extension);

      setState(() {
        _wallpaperPath = saved;
        _isVideoWallpaper = isVideo;
      });

      if (isVideo) {
        // 初始化视频控制器并静音循环播放
        _wallpaperVideoController = VideoPlayerController.file(File(saved));
        try {
          await _wallpaperVideoController!.initialize();
          await _wallpaperVideoController!.setLooping(true);
          await _wallpaperVideoController!.setVolume(0.0);
          await _wallpaperVideoController!.play();
        } catch (e) {
          debugPrint('初始化壁纸视频失败: $e');
          // 失败则回退到默认背景
          setState(() {
            _wallpaperPath = null;
            _isVideoWallpaper = false;
          });
        }
      }
    } catch (e) {
      debugPrint('加载壁纸失败: $e');
    }
  }

  void _initControllers() {
    if (!_isControllerInitialized) {
      // 使用permanent: true让控制器常驻内存
      Get.put(AudioPlayerService(), permanent: true);
      Get.put(SoundMixerController(), permanent: true);
      // 陪伴聊天控制器（常驻，供底部聊天栏 / 陪伴设置页使用）
      Get.put(CompanionController(), permanent: true).initialize();
      _isControllerInitialized = true;
    }
  }

  @override
  void dispose() {
    _wallpaperVideoController?.dispose();
    _animationController.dispose();
    // 只在页面完全销毁时清理控制器
    if (_isControllerInitialized) {
      Get.delete<CompanionController>();
      Get.delete<SoundMixerController>();
      Get.delete<AudioPlayerService>();
    }
    super.dispose();
  }

  void _toggleMusicPanel() {
    setState(() {
      _isMusicPanelOpen = !_isMusicPanelOpen;
      if (_isMusicPanelOpen) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    });
  }

  /// Live2D 部位手势 → 以 system 消息插入角色会话并请求 AI 回复。
  Future<void> _handleLive2DRegionGesture(
    Live2DRegion region,
    bool isStroke,
  ) async {
    final controller = Get.find<CompanionController>();
    if (!controller.isBound || controller.isGenerating) return;

    final content = isStroke ? region.strokeMessage : region.tapMessage;
    try {
      await controller.sendSystemAction(content);
    } catch (e) {
      debugPrint('Live2D 触摸消息处理失败: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('回复失败: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // 外层 MainScreen 已禁用 resizeToAvoidBottomInset，这里同样禁用，
    // 保证背景/壁纸与 Live2D 位置固定、不随输入法上滑；
    // 底部聊天栏按 viewInsets 自行上移到键盘上方
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // 背景：优先使用已选择的壁纸（图片或视频），否则使用默认背景
          Positioned.fill(
            child: Builder(builder: (context) {
              if (_wallpaperPath == null) {
                return Image.asset(
                  'assets/images/bg_day.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                );
              }

              if (_isVideoWallpaper) {
                final controller = _wallpaperVideoController;
                if (controller == null || !controller.value.isInitialized) {
                  // 视频未初始化时显示占位或黑色背景
                  return Container(color: Colors.black);
                }

                // 使用 FittedBox + SizedBox 来实现 VideoPlayer 的 cover 效果
                final videoSize = controller.value.size;
                return SizedBox.expand(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: videoSize.width,
                      height: videoSize.height,
                      child: VideoPlayer(controller),
                    ),
                  ),
                );
              }

              // 图片壁纸：按界面大小铺满，保持比例（cover）
              return Image.file(
                File(_wallpaperPath!),
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (context, error, stackTrace) {
                  return Image.asset(
                    'assets/images/bg_day.jpg',
                    fit: BoxFit.cover,
                  );
                },
              );
            }),
          ),
          
          // Live2D 悬浮层（透明背景，悬浮于 HomePage 之上；
          // 展开对话时隐藏右下角按钮，避免与气泡区重叠）
          Live2DOverlay(
            buttonsHidden: _bubblesExpanded,
            onRegionGesture: _handleLive2DRegionGesture,
          ),

          // 底部陪伴聊天栏（位于 Live2D 之上、音乐面板之下；
          // 面板打开时会被覆盖，关闭时保持可交互；
          // 背景不随键盘收缩，故用 viewInsets 让聊天栏上移到键盘上方）
          Positioned(
            left: 0,
            right: 0,
            bottom: MediaQuery.of(context).viewInsets.bottom,
            child: CompanionChatBar(
              bubblesExpanded: _bubblesExpanded,
              onBubblesExpandedChanged: _onBubblesExpandedChanged,
            ),
          ),

          // 音乐控制面板（半透明）- 只有在打开时才显示内容
          // 放在 Live2D 悬浮层之后（最上层），保证面板打开时可正常交互；
          // 关闭时颜色置为透明，避免挡住 Live2D 手势层
          AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, MediaQuery.of(context).size.height * _slideAnimation.value),
                child: Opacity(
                  opacity: _fadeAnimation.value,
                  child: Container(
                    width: double.infinity,
                    height: double.infinity,
                    color: _isMusicPanelOpen && _isControllerInitialized
                        ? Colors.white.withAlpha(48)
                        : Colors.transparent,
                    // 只有在面板打开且控制器初始化后才显示内容
                    child: _isMusicPanelOpen && _isControllerInitialized 
                        ? const WhiteNoiseMixer() 
                        : null,
                  ),
                ),
              );
            },
          ),

          // 右下角的音乐按钮 - 根据播放状态改变图标
          // 放在 Live2D 悬浮层之后（最上层），保证模型手势层开启时依然可点击；
          // 固定右下角（底部偏移与 Live2D 显隐按钮一致，不随聊天栏高度漂移）；
          // 展开对话时隐藏（避免与气泡区重叠）。外观与 Live2D 显隐按钮一致。
          if (!_bubblesExpanded)
            Positioned(
              right: 12,
              bottom: AppDimens.companionButtonsInset +
                  MediaQuery.of(context).padding.bottom,
              child: Obx(() {
                try {
                  // 尝试获取控制器
                  final controller = Get.find<SoundMixerController>();

                  return Material(
                    color: Colors.white.withValues(alpha: 0.9),
                    shape: const CircleBorder(),
                    elevation: 3,
                    child: IconButton(
                      tooltip: '打开/关闭白噪音界面',
                      icon: Icon(
                        controller.isAnySoundPlaying
                            ? Icons.music_note
                            : Icons.music_off,
                        color: controller.isAnySoundPlaying
                            ? AppColors.primary
                            : Colors.grey,
                      ),
                      onPressed: _toggleMusicPanel,
                    ),
                  );
                } catch (e) {
                  // 如果控制器还未初始化，显示默认图标
                  return Material(
                    color: Colors.white.withValues(alpha: 0.9),
                    shape: const CircleBorder(),
                    elevation: 3,
                    child: IconButton(
                      tooltip: '白噪音',
                      icon: const Icon(Icons.music_off, color: Colors.grey),
                      onPressed: _toggleMusicPanel,
                    ),
                  );
                }
              }),
            ),
        ],
      ),
    );
  }
}
