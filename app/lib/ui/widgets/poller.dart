import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../config.dart';

/// Calls [onPoll] regularly and whenever the app comes back to the foreground,
/// but only while the surrounding screen is visible. This replaces push notifications for now.
class Poller extends StatefulWidget {
  const Poller({super.key, required this.onPoll, required this.child});

  final VoidCallback onPoll;
  final Widget child;

  @override
  State<Poller> createState() => _PollerState();
}

class _PollerState extends State<Poller> {
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _poll);
    _timer = Timer.periodic(pollInterval, (_) => _poll());
  }

  void _poll() {
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) widget.onPoll();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
