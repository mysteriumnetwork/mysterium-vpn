import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

(ValueNotifier<Future<T>?> notifier, AsyncSnapshot<T> status) useFutureStatus<T>() {
  final notifier = useState<Future<T>?>(null);
  final future = useFuture(notifier.value);

  return (notifier, future);
}

extension ValueNotifierFutureExtension<T> on ValueNotifier<Future<T>?> {
  void run(Future<T> Function() futureBuilder) {
    // useFuture only listens from the next build, which a failure or an unmount can beat.
    value = futureBuilder()..ignore();
  }
}

extension AsyncSnapshotExtension<T> on AsyncSnapshot<T> {
  bool get isLoading => connectionState == ConnectionState.waiting;
}
