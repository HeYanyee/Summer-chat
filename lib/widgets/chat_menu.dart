import 'package:flutter/material.dart';
import '../utils/constants.dart';

class ChatMenu extends StatelessWidget {
  final VoidCallback onEmoji;
  final VoidCallback onImage;
  final VoidCallback onVoice;

  /// 语音通话回调；为 null 时不显示“语音通话”按钮（如不支持语音通话的页面）
  final VoidCallback? onCall;

  const ChatMenu({
    super.key,
    required this.onEmoji,
    required this.onImage,
    required this.onVoice,
    this.onCall,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(24),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildMenuItem(
                icon: Icons.emoji_emotions_outlined,
                label: "表情",
                onTap: onEmoji,
              ),
              _buildMenuItem(
                icon: Icons.image_outlined,
                label: "图片",
                onTap: onImage,
              ),
              _buildMenuItem(
                icon: Icons.mic_none_outlined,
                label: "录音",
                onTap: onVoice,
              ),
            ],
          ),
          if (onCall != null) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildMenuItem(
                  icon: Icons.call_outlined,
                  label: "语音通话",
                  onTap: onCall!,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      splashColor: Colors.blue.withAlpha(50), // 添加点击反馈
      borderRadius: BorderRadius.circular(8),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.warmGrey200,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 28, color: AppColors.warmGrey600),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}