import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';

part 'app_split.freezed.dart';

/// Which apps a tunnel treats unlike the rest.
@freezed
abstract class AppSplit with _$AppSplit {
  /// [apps] is what the tunnel knows them by: package names on Android, paths on Windows.
  const factory AppSplit({required SplitTunnelMode mode, required List<String> apps}) = _AppSplit;

  /// Without apps there is nothing to tell apart, whatever the mode.
  factory AppSplit.of(SplitTunnelMode mode, List<String> apps) =>
      apps.isEmpty ? none : AppSplit(mode: mode, apps: apps);

  /// Everything uses the VPN.
  static const none = AppSplit(mode: SplitTunnelMode.exclude, apps: []);
}
