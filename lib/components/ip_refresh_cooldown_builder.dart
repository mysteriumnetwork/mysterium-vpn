import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/stores/stores.dart';

/// Rebuilds with the time left on the unique-IP cooldown, on each of its whole seconds.
class IpRefreshCooldownBuilder extends StatefulWidget {
  const IpRefreshCooldownBuilder({required this.store, required this.builder, super.key});

  final IpRefreshCooldownStore store;
  final Widget Function(BuildContext context, Duration remaining) builder;

  @override
  State<IpRefreshCooldownBuilder> createState() => _IpRefreshCooldownBuilderState();
}

class _IpRefreshCooldownBuilderState extends State<IpRefreshCooldownBuilder> {
  ReactionDisposer? _disposer;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _watch();
  }

  @override
  void didUpdateWidget(IpRefreshCooldownBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store != widget.store) {
      _watch();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _disposer?.call();
    super.dispose();
  }

  void _watch() {
    _disposer?.call();
    _disposer = reaction<DateTime?>((_) => widget.store.cooldownUntil, (_) {
      setState(() {});
      _schedule();
    });
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    final store = widget.store;
    if (store.cooldownUntil == null) {
      return;
    }
    // Aimed at the next whole second: a free-running tick skips and repeats labels.
    final part = store.remaining.inMicroseconds % Duration.microsecondsPerSecond;
    final wait = part == 0 ? 1000 : (part / 1000).ceil();
    _timer = Timer(Duration(milliseconds: wait), () {
      setState(() {});
      if (store.remaining == Duration.zero) {
        store.clear();
      } else {
        _schedule();
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, widget.store.remaining);
}
