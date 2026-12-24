import 'dart:math';

extension RandomListItem<T> on List<T> {
  T randomItem() => this[Random().nextInt(length)];
}

extension IterableExtensions<T> on Iterable<T> {
  Iterable<T> distinctBy<R>(R Function(T) selector) sync* {
    final seen = <R>{};
    for (final element in this) {
      final key = selector(element);
      if (seen.add(key)) {
        yield element;
      }
    }
  }

  Iterable<T> flattenBy(Iterable<T> Function(T) childrenExtractor) sync* {
    for (final element in this) {
      yield element;
      final children = childrenExtractor(element);
      if (children.isNotEmpty) {
        yield* children.flattenBy(childrenExtractor);
      }
    }
  }

  Iterable<T> intersect(Iterable<T> other) sync* {
    for (final element in this) {
      if (other.contains(element)) {
        yield other.firstWhere((it) => it == element);
      }
    }
  }
}

extension SetExtensions<T> on Set<T> {
  Set<T> toggle(T value) {
    final newSet = {...this};
    if (!newSet.add(value)) {
      newSet.remove(value);
    }
    return newSet;
  }
}
