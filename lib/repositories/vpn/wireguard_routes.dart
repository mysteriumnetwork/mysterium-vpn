import 'dart:io';

import 'package:collection/collection.dart';

typedef _Range = ({int bits, BigInt first, BigInt last});

/// Whether [next] routes what [running] does, gateways aside; false when either is unreadable.
bool routesMatchApartFromGateways(String running, String next) {
  final from = _readPeers(running);
  final to = _readPeers(next);
  if (from == null || to == null) {
    return false;
  }
  final gateways = [...from.gateways, ...to.gateways];
  return const ListEquality<_Range>().equals(
    _withoutAll(_merged(from.allowed), gateways),
    _withoutAll(_merged(to.allowed), gateways),
  );
}

({List<_Range> allowed, List<_Range> gateways})? _readPeers(String config) {
  final allowed = <_Range>[];
  final gateways = <_Range>[];
  var inPeer = false;
  for (final raw in config.split('\n')) {
    final line = raw.split('#').first.trim();
    if (line.startsWith('[')) {
      inPeer = line.toLowerCase() == '[peer]';
      continue;
    }
    final equals = line.indexOf('=');
    if (!inPeer || equals < 0) {
      continue;
    }
    final key = line.substring(0, equals).trim().toLowerCase();
    final value = line.substring(equals + 1).trim();
    if (key == 'allowedips') {
      for (final cidr in value.split(',')) {
        final range = _range(cidr.trim());
        if (range == null) {
          return null;
        }
        allowed.add(range);
      }
    } else if (key == 'endpoint') {
      final host = value.startsWith('[')
          ? value.substring(1).split(']').first
          : value.split(':').first;
      final gateway = host.contains('/') ? null : _range(host);
      if (gateway == null) {
        return null;
      }
      gateways.add(gateway);
    }
  }
  return (allowed: allowed, gateways: gateways);
}

_Range? _range(String cidr) {
  final slash = cidr.indexOf('/');
  final address = InternetAddress.tryParse(slash < 0 ? cidr : cidr.substring(0, slash));
  if (address == null) {
    return null;
  }
  final bits = address.rawAddress.length * 8;
  final prefix = slash < 0 ? bits : int.tryParse(cidr.substring(slash + 1));
  if (prefix == null || prefix < 0 || prefix > bits) {
    return null;
  }
  final hostBits = bits - prefix;
  final value = address.rawAddress.fold(BigInt.zero, (v, byte) => (v << 8) | BigInt.from(byte));
  final first = (value >> hostBits) << hostBits;
  return (bits: bits, first: first, last: first + (BigInt.one << hostBits) - BigInt.one);
}

List<_Range> _merged(List<_Range> ranges) {
  final sorted = [...ranges]
    ..sort((a, b) => a.bits != b.bits ? a.bits - b.bits : a.first.compareTo(b.first));
  final merged = <_Range>[];
  for (final range in sorted) {
    final last = merged.lastOrNull;
    if (last != null && last.bits == range.bits && range.first <= last.last + BigInt.one) {
      merged.last = (bits: last.bits, first: last.first, last: _max(last.last, range.last));
    } else {
      merged.add(range);
    }
  }
  return merged;
}

List<_Range> _withoutAll(List<_Range> ranges, List<_Range> holes) =>
    holes.fold(ranges, (rest, hole) => [for (final range in rest) ..._without(range, hole)]);

Iterable<_Range> _without(_Range range, _Range hole) sync* {
  if (range.bits != hole.bits || hole.last < range.first || hole.first > range.last) {
    yield range;
    return;
  }
  if (hole.first > range.first) {
    yield (bits: range.bits, first: range.first, last: hole.first - BigInt.one);
  }
  if (hole.last < range.last) {
    yield (bits: range.bits, first: hole.last + BigInt.one, last: range.last);
  }
}

BigInt _max(BigInt a, BigInt b) => a > b ? a : b;
