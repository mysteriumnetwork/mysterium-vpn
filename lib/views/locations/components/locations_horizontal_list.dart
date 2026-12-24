import 'package:circle_flags/circle_flags.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:mysterium_vpn/common/extensions/extensions.dart';
import 'package:mysterium_vpn/common/extensions/vpn_location.dart';
import 'package:mysterium_vpn/components/components.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

class LocationsHorizontalList extends HookWidget {
  const LocationsHorizontalList({
    required this.title,
    required this.items,
    required this.onItemPressed,
    this.connectedLocation,
    this.connectingLocation,
    this.isLoading = false,
    this.listConstraints = const BoxConstraints(maxHeight: 66),
    super.key,
  });

  final String title;
  final List<VPNLocation> items;
  final void Function(VPNLocation) onItemPressed;
  final VPNLocation? connectedLocation;

  /// Location a connection is being established to (or torn down from).
  /// Only the matching card shows a spinner.
  final VPNLocation? connectingLocation;

  /// A connection operation is in flight. Disables every card, including the
  /// window before [connectingLocation] resolves.
  final bool isLoading;
  final BoxConstraints listConstraints;

  @override
  Widget build(BuildContext context) {
    final scrollController = useScrollController();
    return _Container(
      title: title,
      constraints: listConstraints,
      scrollController: scrollController,
      child: ListView.separated(
        itemCount: items.length,
        controller: scrollController,
        scrollDirection: Axis.horizontal,
        separatorBuilder: (_, _) => SizedBox(width: Theme.of(context).spacing.ms),
        itemBuilder: (_, index) {
          final item = items[index];
          // covers(): a country entry stays highlighted while the tunnel sits
          // on a city inside it.
          final isConnecting = item.covers(connectingLocation);
          final isConnected = item.covers(connectedLocation);
          return LocationCard(
            icon: CircleFlag(item.countryCode, size: 24),
            name: item.getName(context),
            subtitle: item.ipType.localizedLabel,
            onTap: isLoading ? null : () => onItemPressed(item),
            status: switch ((isConnecting, isConnected)) {
              (true, _) => LocationCardStatus.connecting,
              (_, true) => LocationCardStatus.selected,
              _ => LocationCardStatus.idle,
            },
          );
        },
      ),
    );
  }
}

class _Container extends StatelessWidget {
  const _Container({
    required this.title,
    required this.constraints,
    required this.scrollController,
    required this.child,
  });

  final String title;
  final BoxConstraints constraints;
  final ScrollController scrollController;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final hasIndicator = ScreenType.of(context) >= ScreenType.tablet;

    Widget child = ConstrainedBox(constraints: constraints, child: this.child);

    if (hasIndicator) {
      child = HorizontalScrollIndicator(controller: scrollController, child: child);
    }

    final spacing = Theme.of(context).spacing;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing.md,
      children: [
        Text(
          title,
          style: Theme.of(context).textStyles.textMd.semibold
              .copyWith(color: Theme.of(context).palette.textTertiary),
        ),
        child,
      ],
    );
  }
}
