import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../screens/characters/c_list_page.dart';
import '../screens/conversation/list_page.dart';
import '../screens/home/home_page.dart';
import '../screens/home/companion_controller.dart';
import '../screens/tools/tools_page.dart';
import '../services/proactive_debug_log.dart';
import '../services/proactive_message_service.dart';
import '../utils/constants.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with RouteAware {
  int _currentIndex = 2; // 默认选中主页
  bool _routeVisible = true;
  bool _routeSubscribed = false;

  // 页面列表，对应底部导航栏的每一项
  final List<Widget> _pages = const [
    CharacterListPage(),
    ConversationPage(),
    HomePage(),
    ToolsPage(),
  ];

  @override
  void initState() {
    super.initState();
    _notifyCompanionPageVisibility();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeSubscribed) return;
    final route = ModalRoute.of(context);
    if (route != null) {
      proactiveRouteObserver.subscribe(this, route);
      _routeSubscribed = true;
    }
  }

  @override
  void didPushNext() {
    _routeVisible = false;
    _notifyCompanionPageVisibility();
  }

  @override
  void didPopNext() {
    _routeVisible = true;
    _notifyCompanionPageVisibility();
  }

  void _notifyCompanionPageVisibility() {
    ProactiveDebugLog.instance.add(
      'MainScreen 可见性通知：Tab=$_currentIndex（陪伴Tab=${_currentIndex == 2}），'
      '主页面路由在最上层=$_routeVisible',
    );
    unawaited(
      ProactiveMessageService().setCompanionPageVisible(
        _currentIndex == 2 && _routeVisible,
      ),
    );
  }

  @override
  void dispose() {
    if (_routeSubscribed) {
      proactiveRouteObserver.unsubscribe(this);
      _routeSubscribed = false;
    }
    unawaited(ProactiveMessageService().setCompanionPageVisible(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 禁用键盘导致的 body 收缩：保证 IndexedStack 内各页（尤其陪伴页背景）
      // 不随输入法上滑；需要跟随键盘的输入框自行用 viewInsets 上移
      resizeToAvoidBottomInset: false,
      extendBodyBehindAppBar: true, // 让 body 延伸到 AppBar 背后
      extendBody: true, // 让 body 延伸到底部导航栏背后
      backgroundColor: Theme.of(context).colorScheme.surface, // 整体背景色
      body: Container(
        color: Theme.of(context).colorScheme.surface, // IndexedStack 背景色
        child: IndexedStack(
          index: _currentIndex, // 当前显示的页面索引
          children: _pages, // 页面内容
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(), // 底部导航栏
    );
  }

  // 构建底部导航栏
  Widget _buildBottomNavigationBar() {
    return Container(
      color: Theme.of(context).colorScheme.surface, // 底部导航栏背景色
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDimens.borderRadiusLarge), // 顶部圆角
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex, // 当前选中的索引
          onTap: (index) {
            setState(() => _currentIndex = index);
            _notifyCompanionPageVisibility();
            // 从角色/会话等 Tab 回到陪伴页时主动重读消息，作为 Isar
            // watch 事件的兜底，避免角色聊天页的新消息未及时出现。
            if (index == 2 && Get.isRegistered<CompanionController>()) {
              unawaited(
                Get.find<CompanionController>().refreshMessagesFromStorage(),
              );
            }
          },
          backgroundColor: Theme.of(context).colorScheme.surface, // 背景色
          selectedItemColor: Theme.of(context).primaryColor, // 选中项颜色
          unselectedItemColor: Theme.of(
            context,
          ).colorScheme.secondary, // 未选中项颜色
          type: BottomNavigationBarType.fixed, // 固定类型
          elevation: 0, // 无阴影
          showUnselectedLabels: false, // 不显示未选中项文字
          items: [
            _buildNavItem(Icons.perm_identity, AppStrings.characterTab), // 角色
            _buildNavItem(Icons.chat, AppStrings.conversationsTab), // 会话
            _buildNavItem(Icons.home, AppStrings.homeTab), // 主页
            _buildNavItem(Icons.build, AppStrings.toolsTab), // 工具
          ],
        ),
      ),
    );
  }

  // 构建底部导航栏的每一项
  BottomNavigationBarItem _buildNavItem(IconData icon, String label) {
    return BottomNavigationBarItem(
      icon: Padding(
        padding: const EdgeInsets.only(bottom: AppDimens.spaceTiny), // 图标底部间距
        child: Icon(icon),
      ),
      label: label, // 标签文字
    );
  }
}
