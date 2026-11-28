import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

void main() => runApp(const FlutterPlatformDemo());

class FlutterPlatformDemo extends StatelessWidget {
  const FlutterPlatformDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Platform Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: const DemoScreen(),
    );
  }
}

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  static const _batteryChannel = MethodChannel('pora.platform/battery');

  int _counter = 0;
  int _buildCount = 0;
  String _battery = 'Not requested';
  String _permission = 'Not checked';
  AppLifecycleState _lifecycleState = AppLifecycleState.detached;
  final List<String> _lifecycleEvents = [];
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _recordLifecycleEvent('Widget initState');
    final currentState = WidgetsBinding.instance.lifecycleState;
    if (currentState != null) {
      _lifecycleState = currentState;
      _recordLifecycleEvent('App ${currentState.name}');
    }
    _lifecycleListener = AppLifecycleListener(
      onStateChange: (state) {
        if (!mounted) return;
        setState(() {
          _lifecycleState = state;
          _recordLifecycleEvent('App ${state.name}');
        });
      },
    );
  }

  void _recordLifecycleEvent(String event) {
    _lifecycleEvents.insert(0, event);
    if (_lifecycleEvents.length > 4) _lifecycleEvents.removeLast();
  }

  Future<void> _loadBatteryLevel() async {
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      setState(() => _battery = 'Unsupported platform');
      return;
    }
    setState(() => _battery = 'Loading…');
    try {
      final level = await _batteryChannel.invokeMethod<int>('getBatteryLevel');
      if (!mounted) return;
      setState(() {
        _battery = level == null ? 'Unavailable' : '$level%';
      });
    } on MissingPluginException {
      if (mounted) setState(() => _battery = 'Native implementation missing');
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () => _battery = '${error.code}: ${error.message ?? 'Unavailable'}',
        );
      }
    } catch (error) {
      if (mounted) setState(() => _battery = 'Unexpected error: $error');
    }
  }

  Future<void> _checkCameraPermission({bool request = false}) async {
    try {
      final status = request
          ? await Permission.camera.request()
          : await Permission.camera.status;
      if (!mounted) return;
      setState(() => _permission = _permissionLabel(status));
    } on PlatformException catch (error) {
      if (mounted) setState(() => _permission = 'Error: ${error.code}');
    } catch (error) {
      if (mounted) setState(() => _permission = 'Unexpected error: $error');
    }
  }

  String _permissionLabel(PermissionStatus status) {
    if (status.isGranted) return 'Granted';
    if (status.isPermanentlyDenied) return 'Permanently denied';
    if (status.isRestricted) return 'Restricted';
    if (status.isLimited) return 'Limited';
    if (status.isDenied) return 'Denied';
    return status.name;
  }

  @override
  void dispose() {
    _recordLifecycleEvent('Widget dispose');
    debugPrint('Lifecycle: Widget dispose');
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _buildCount++;
    final platform = switch (defaultTargetPlatform) {
      TargetPlatform.android => 'Android',
      TargetPlatform.iOS => 'iOS',
      _ => defaultTargetPlatform.name,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Flutter Platform Demo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _DemoCard(
            title: 'Shared Dart UI',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Platform: $platform'),
                const SizedBox(height: 8),
                Text(
                  'Counter: $_counter',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    FilledButton(
                      onPressed: () => setState(() => _counter++),
                      child: const Text('Increment'),
                    ),
                    OutlinedButton(
                      onPressed: () => setState(() => _counter = 0),
                      child: const Text('Reset'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _DemoCard(
            title: 'Native battery API',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Battery level: $_battery'),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _loadBatteryLevel,
                  child: const Text('Read battery'),
                ),
                const Text(
                  'Dart MethodChannel → Kotlin BatteryManager / Swift UIDevice',
                ),
              ],
            ),
          ),
          _DemoCard(
            title: 'Camera permission',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Status: $_permission'),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => _checkCameraPermission(),
                      child: const Text('Check'),
                    ),
                    TextButton(
                      onPressed: () => _checkCameraPermission(request: true),
                      child: const Text('Request'),
                    ),
                    if (_permission == 'Permanently denied' ||
                        _permission == 'Restricted')
                      TextButton(
                        onPressed: openAppSettings,
                        child: const Text('Open settings'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          _DemoCard(
            title: 'Lifecycle',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('App state: ${_lifecycleState.name}'),
                Text('Widget builds: $_buildCount'),
                for (final event in _lifecycleEvents) Text('• $event'),
                const Text(
                  'Widget initState / build / dispose are separate from app state.',
                ),
              ],
            ),
          ),
          const _DemoCard(
            title: 'Interop map',
            child: Text(
              'Pure Dart packages run Dart code. Flutter plugins bridge to platform APIs. '
              'This app uses a custom MethodChannel. Dart FFI is an option for C-compatible APIs.',
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoCard extends StatelessWidget {
  const _DemoCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}
