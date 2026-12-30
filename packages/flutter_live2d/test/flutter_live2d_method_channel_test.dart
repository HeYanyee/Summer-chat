import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_live2d/flutter_live2d_method_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MethodChannelFlutterLive2d platform = MethodChannelFlutterLive2d();
  const MethodChannel channel = MethodChannel('flutter_live2d');
  final List<MethodCall> calls = [];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
          calls.add(methodCall);
          return '42';
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('getPlatformVersion', () async {
    expect(await platform.getPlatformVersion(), '42');
  });

  test('setParameterOverrides sends the complete parameter map', () async {
    await platform.setParameterOverrides(
      viewId: 7,
      parameters: {'ParamMouthOpenY': 0.6, 'ParamA': 0.25},
    );
    expect(calls, hasLength(1));
    expect(calls.single.method, 'setParameterOverrides');
    final args = calls.single.arguments as Map;
    expect(args['viewId'], 7);
    final parameters = args['parameters'] as Map;
    expect(parameters['ParamMouthOpenY'], 0.6);
    expect(parameters['ParamA'], 0.25);
  });

  test('clearParameterOverrides sends viewId', () async {
    await platform.clearParameterOverrides(viewId: 9);
    expect(calls, hasLength(1));
    expect(calls.single.method, 'clearParameterOverrides');
    expect(calls.single.arguments, {'viewId': 9});
  });
}
