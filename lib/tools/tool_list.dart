// tool_list.dart
import 'dart:async';
import 'package:summer/models/tool.dart';
import 'package:summer/services/web_tool_service.dart';
import 'package:summer/tools/location_tool.dart';
import 'package:summer/tools/note_tool.dart';
import 'package:summer/tools/schedule_tool.dart';

/// 预定义工具集合（定义 + 实现）
class PredefinedTools {
  // ==================== 工具定义 ====================

  static Tool getWeatherTool() {
    return Tool.create(
      name: 'get_weather',
      description: '获取天气信息，默认获取用户所在地的天气信息',
      parameters: ToolParameters(
        properties: {
          'city': ToolParameterProperty(
            type: 'string',
            description: '要查询天气的城市名称，默认为用户当前位置所在城市',
          ),
        },
        required: [],
      ),
    );
  }

  static Tool getCalculatorTool() {
    return Tool.create(
      name: 'calculator',
      description: '执行数学计算',
      parameters: ToolParameters(
        properties: {
          'expression': ToolParameterProperty(
            type: 'string',
            description: '数学表达式，例如：1 + 2 * 3',
          ),
        },
        required: ['expression'],
      ),
    );
  }

  static Tool getNoteTool() {
    return Tool.create(
      name: 'note',
      description: '管理笔记，支持创建、更新、删除和列出笔记',
      parameters: ToolParameters(
        properties: {
          'action': ToolParameterProperty(
            type: 'string',
            description: '''操作类型，支持：
- read: 读取名字为name的笔记内容
- create: 创建名字为name的新笔记
- write: 在名字为name的笔记末尾写入
- rewrite: 重写名字为name的笔记
- delete: 删除名字为name的笔记
- list: 列出所有笔记''',
            enumValues: [
              'read',
              'create',
              'write',
              'rewrite',
              'delete',
              'list',
            ],
          ),
          'name': ToolParameterProperty(
            type: 'string',
            description:
                '笔记名称。对于create操作，如果不提供将使用"Untitled Note"；对于update和delete操作用于定位要操作的笔记。建议使用自己的名字标记属于自己的笔记。',
          ),
          'content': ToolParameterProperty(
            type: 'string',
            description: '笔记内容。用于create和update操作，如果不提供将为空字符串',
          ),
        },
        required: ['action'],
      ),
    );
  }

  static Tool getScheduleTool() {
    return Tool.create(
      name: 'schedule',
      description:
          '管理用户的日程，支持创建(create)、修改(update)、删除(delete)和查询(list)。'
          '所有时间使用设备本地时间，格式为 YYYY-MM-DD HH:MM（例如 2026-12-27 09:00）。'
          '创建时需要 title、start_time、end_time；'
          '修改和删除需要 id（可先调用 list 查询日程获取 id）；修改时只传需要变更的字段。'
          'list 可选 start_date / end_date（格式 YYYY-MM-DD，包含当天）筛选日期范围；'
          '不带筛选时返回全部日程。如不确定当前时间，可先调用 get_current_time。',
      parameters: ToolParameters(
        properties: {
          'action': ToolParameterProperty(
            type: 'string',
            description: '操作类型：create 创建、update 修改、delete 删除、list 查询',
            enumValues: ['create', 'update', 'delete', 'list'],
          ),
          'id': ToolParameterProperty(
            type: 'integer',
            description: '日程 ID。update / delete 时必填，可通过 list 查询获得。',
          ),
          'title': ToolParameterProperty(
            type: 'string',
            description: '日程标题。create 时必填；update 时可选。',
          ),
          'content': ToolParameterProperty(
            type: 'string',
            description: '日程内容/备注。create 时可选；update 时传入空字符串可清空内容。',
          ),
          'start_time': ToolParameterProperty(
            type: 'string',
            description: '开始时间，格式 YYYY-MM-DD HH:MM。create 时必填；update 时可选。',
          ),
          'end_time': ToolParameterProperty(
            type: 'string',
            description: '结束时间，格式 YYYY-MM-DD HH:MM。create 时必填；update 时可选。',
          ),
          'start_date': ToolParameterProperty(
            type: 'string',
            description: 'list 查询用：起始日期 YYYY-MM-DD（含当天），可选。',
          ),
          'end_date': ToolParameterProperty(
            type: 'string',
            description: 'list 查询用：结束日期 YYYY-MM-DD（含当天），可选。',
          ),
        },
        required: ['action'],
      ),
    );
  }

  static Tool getLocationTool() {
    return Tool.create(
      name: 'get_location',
      description: '获取用户的当前位置信息，返回城市、经纬度等。当需要知道用户位置时调用此工具。',
      parameters: ToolParameters(properties: {}, required: []),
    );
  }

  static Tool getSetTimerTool() {
    return Tool.create(
      name: 'set_timer',
      description:
          '设置一个定时器，在指定时间点或指定延时后向当前会话主动发送一条 AI 消息'
          '（例如定时提醒、问候等）。'
          '可用 trigger_time 指定绝对时间点触发，或用 delay_seconds / delay_minutes '
          '指定相对延时触发；如需获取当前时间可调用 get_current_time。',
      parameters: ToolParameters(
        properties: {
          'message': ToolParameterProperty(
            type: 'string',
            description: '定时器触发时要主动发送给用户的消息内容',
          ),
          'trigger_time': ToolParameterProperty(
            type: 'string',
            description:
                '（可选）绝对触发时间，格式：HH:MM（如 14:30，当天该时刻，'
                '若已过则顺延到次日）或 YYYY-MM-DD HH:MM（如 2026-08-17 14:30）。'
                '提供此参数时优先使用，忽略 delay_seconds / delay_minutes。',
          ),
          'delay_seconds': ToolParameterProperty(
            type: 'number',
            description:
                '延时秒数（未提供 trigger_time 时使用）。与 delay_minutes 可同时提供，'
                '总延时为两者之和。',
          ),
          'delay_minutes': ToolParameterProperty(
            type: 'number',
            description:
                '延时分钟数（未提供 trigger_time 时使用）。与 delay_seconds 可同时提供，'
                '总延时为两者之和。',
          ),
        },
        required: ['message'],
      ),
    );
  }

  static Tool getCurrentTimeTool() {
    return Tool.create(
      name: 'get_current_time',
      description:
          '获取当前时间。当需要知道当前时间、或为 set_timer 的 trigger_time '
          '参数确定绝对时间点时调用。',
      parameters: ToolParameters(
        properties: {
          'timezone': ToolParameterProperty(
            type: 'string',
            description: '时区名称，默认 Asia/Shanghai',
          ),
        },
        required: [],
      ),
    );
  }

  static Tool getWebSearchTool() {
    return Tool.create(
      name: 'web_search',
      description:
          '使用 DeepSeek 网页搜索获取互联网上的信息，返回多条结果的标题、链接、来源、'
          '时间、摘要等。需要查阅最新资料、新闻、事实或查找某个主题时使用；'
          '需要阅读某条结果全文时，再调用 web_fetch 抓取它的链接。',
      parameters: ToolParameters(
        properties: {
          'query': ToolParameterProperty(
            type: 'string',
            description:
                '搜索关键词，支持 site:、lang:、after:、before:、'
                '"精确短语" 等搜索语法。',
          ),
          'count': ToolParameterProperty(
            type: 'integer',
            description: '返回结果数量，默认 5，范围 1～10。',
          ),
          'need_content': ToolParameterProperty(
            type: 'boolean',
            description:
                '是否在结果中附带网页正文，默认 false。'
                '正文较长时会截断，通常用 web_fetch 阅读指定网页更清晰。',
          ),
          'ori_question': ToolParameterProperty(
            type: 'string',
            description: '触发本次搜索的用户原始问题，可选，有助于提高搜索相关性。',
          ),
        },
        required: ['query'],
      ),
    );
  }

  static Tool getWebFetchTool() {
    return Tool.create(
      name: 'web_fetch',
      description:
          '抓取单个 HTTP/HTTPS 网页，返回页面标题和 Markdown 正文。'
          '通常在 web_search 找到相关链接后，用这个工具阅读网页全文。'
          '抓取结果受目标站点访问策略影响；正文过长时会被截断。',
      parameters: ToolParameters(
        properties: {
          'url': ToolParameterProperty(
            type: 'string',
            description: '要抓取的完整网页地址，必须是 HTTP 或 HTTPS URL。',
          ),
        },
        required: ['url'],
      ),
    );
  }

  static List<Tool> getAllPredefinedTools() {
    return [
      getWeatherTool(),
      getCalculatorTool(),
      getNoteTool(),
      getScheduleTool(),
      getLocationTool(),
      getCurrentTimeTool(),
      getWebSearchTool(),
      getWebFetchTool(),
      getSetTimerTool(),
    ];
  }

  // ==================== 工具实现 ====================

  static Future<String> _handleGetWeather(Map<String, dynamic> args) async {
    // 若传入了city参数，则获取指定城市的天气；否则获取用户当前位置的天气
    String? city = args['city'] as String?;
    if (city != null && city.isNotEmpty) {
      // 获取指定城市的天气
      LocationResult location = LocationResult(success: false);
      String result = '【$city天气信息】\n';
      result += await location.getWeatherByCity(city);
      return result;
    }
    LocationResult location = await LocationService.getLocation();

    String result = '【位置信息】\n';
    result += await location.getWeatherByLocaton();
    return result;
  }

  static Future<String> _handleCalculate(Map<String, dynamic> args) async {
    final expression = args['expression'] as String? ?? '';

    try {
      final result = _evaluateExpression(expression);
      return '【计算结果】\n表达式：$expression\n结果：$result';
    } catch (e) {
      return '计算错误：表达式 "$expression" 无效';
    }
  }

  static Future<String> _handleNote(Map<String, dynamic> args) async {
    final noteService = NoteService();
    final result = await noteService.handleNoteRequest(args);
    return result;
  }

  static Future<String> _handleSchedule(Map<String, dynamic> args) async {
    final scheduleToolService = ScheduleToolService();
    return await scheduleToolService.handleScheduleRequest(args);
  }

  static Future<String> _handleGetCurrentTime(Map<String, dynamic> args) async {
    final timezone = args['timezone'] as String? ?? 'Asia/Shanghai';
    final format = args['format'] as String? ?? 'YYYY-MM-DD HH:MM:SS';

    final now = DateTime.now();
    String formattedTime = now.toString().substring(0, 19).replaceAll('T', ' ');

    return '【当前时间】\n时区：$timezone\n时间：$formattedTime\n格式：$format';
  }

  static Future<String> _handleGetLocation(Map<String, dynamic> args) async {
    LocationResult location = await LocationService.getLocation();

    String result = '【位置信息】\n';
    result += '纬度：${location.latitude}\n经度：${location.longitude}';
    result += '\n精度：${location.accuracy}米\n来源：${location.source}\n';
    result += await location.decodeLocation();
    return result;
  }

  static Future<String> _handleWebSearch(Map<String, dynamic> args) async {
    final query = (args['query'] ?? '').toString().trim();
    if (query.isEmpty) return '搜索失败：query 不能为空。';

    final rawCount = args['count'];
    var count = WebToolService.defaultSearchCount;
    if (rawCount is int) {
      count = rawCount;
    } else if (rawCount is num) {
      count = rawCount.toInt();
    } else if (rawCount is String) {
      count = int.tryParse(rawCount) ?? count;
    }

    final rawNeedContent = args['need_content'];
    final needContent =
        rawNeedContent == true ||
        rawNeedContent?.toString().toLowerCase() == 'true';
    final originalQuestion = (args['ori_question'] ?? args['question'])
        ?.toString();
    return WebToolService().search(
      query: query,
      count: count,
      needContent: needContent,
      oriQuestion: originalQuestion,
    );
  }

  static Future<String> _handleWebFetch(Map<String, dynamic> args) async {
    final url = (args['url'] ?? '').toString().trim();
    if (url.isEmpty) return '抓取失败：url 不能为空。';
    return WebToolService().fetch(url);
  }

  // 辅助函数：简单表达式计算（仅供演示）
  static double _evaluateExpression(String expression) {
    expression = expression.replaceAll(' ', '');

    if (expression.contains('+')) {
      final parts = expression.split('+');
      return double.parse(parts[0]) + double.parse(parts[1]);
    } else if (expression.contains('-')) {
      final parts = expression.split('-');
      return double.parse(parts[0]) - double.parse(parts[1]);
    } else if (expression.contains('*')) {
      final parts = expression.split('*');
      return double.parse(parts[0]) * double.parse(parts[1]);
    } else if (expression.contains('/')) {
      final parts = expression.split('/');
      return double.parse(parts[0]) / double.parse(parts[1]);
    }

    return double.parse(expression);
  }

  /// 获取所有工具处理器（名称 -> 处理函数）
  static Map<String, Function(Map<String, dynamic>)> getHandlers() {
    return {
      'get_weather': _handleGetWeather,
      'calculator': _handleCalculate,
      'note': _handleNote,
      'schedule': _handleSchedule,
      'get_current_time': _handleGetCurrentTime,
      'get_location': _handleGetLocation,
      'web_search': _handleWebSearch,
      'web_fetch': _handleWebFetch,
    };
  }
}
