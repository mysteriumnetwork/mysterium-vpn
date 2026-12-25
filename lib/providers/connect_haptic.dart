import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

/// Fires the success haptic each time [store] completes a connect the user caused.
ReactionDisposer connectHapticReaction(VpnStore store) =>
    reaction((_) => store.connectCompletedEpoch, (_) => HapticLevel.success.fire());
