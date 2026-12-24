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
  // Equal apart from the gateways is equal once both cover them.
  final gateways = [...from.gateways, ...to.gateways];
  return const ListEquality<_Range>().equals(
    _merged([...from.allowed, ...gateways]),
    _merged([...to.allowed, ...gateways]),
  );
}

/// Whether [running] and [next] set up the same interface: addresses, resolvers, MTU and the rest.
bool interfacesMatch(String running, String next) =>
    const DeepCollectionEquality().equals(_readInterface(running), _readInterface(next));

Map<String, List<String>> _readInterface(String config) {
  final settings = <String, List<String>>{};
  var inInterface = false;
  for (final raw in config.split('\n')) {
    final line = raw.split('#').first.trim();
    if (line.startsWith('[')) {
      inInterface = line.toLowerCase() == '[interface]';
      continue;
    }
    final equals = line.indexOf('=');
    if (!inInterface || equals < 0) {
      continue;
    }
    final key = line.substring(0, equals).trim().toLowerCase();
    final values = line.substring(equals + 1).split(',').map((value) => value.trim());
    settings.putIfAbsent(key, () => []).addAll(values);
  }
  return settings;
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
      final end = range.last > last.last ? range.last : last.last;
      merged.last = (bits: last.bits, first: last.first, last: end);
    } else {
      merged.add(range);
    }
  }
  return merged;
}
