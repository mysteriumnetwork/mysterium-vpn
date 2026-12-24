import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mysterium_vpn/common/enums/subscription_onboarding_step.dart';

class _HomeState {
  final typeSwitcherKey = GlobalKey();
  final locationsKey = GlobalKey();

  /// Anchors the residential-IP education reminder popover to the connection
  /// card on the map.
  final connectedCardKey = GlobalKey();

  /// The Locations list, registered by whichever layout renders it.
  ScrollController? locationsScrollController;

  /// Indexed by [SubscriptionOnboardingStep.platformIndex] (tour order),
  /// not by enum declaration order.
  final subscriptionOnboardingKeys = [
    for (final _ in SubscriptionOnboardingStep.values) GlobalKey<State<StatefulWidget>>(),
  ];

  /// Tracks the country code that was already scrolled to, so the
  /// scroll-to-selected logic fires only once per selection.
  String? lastScrolledCountryCode;
}

final homeStateProvider = Provider.autoDispose((ref) => _HomeState());
