import 'dart:io';

import 'package:in_app_update/in_app_update.dart';
import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

part 'update_available_store.g.dart';

class UpdateAvailableStore = _UpdateAvailableStore with _$UpdateAvailableStore;

abstract class _UpdateAvailableStore with Store {
  _UpdateAvailableStore(this._remoteConfigStore, this._buildInfo) {
    updateAvailabilityFuture = ObservableFuture(_getNewVersionStatus());
  }

  final RemoteConfigStore _remoteConfigStore;
  final BuildInfo _buildInfo;

  @observable
  late ObservableFuture<UpdateAvailability?> updateAvailabilityFuture;

  @action
  Future<UpdateAvailability?> _getNewVersionStatus() async {
    if (!_remoteConfigStore.useStoreVersionChecker) {
      return null;
    }
    if (Platform.isAndroid) {
      try {
        return (await InAppUpdate.checkForUpdate()).updateAvailability;
      } catch (e, s) {
        Sentry.captureException(e, stackTrace: s);
        return null;
      }
    }
    return null;
  }

  /// Without it, no update being available may only mean that nobody told us about one.
  @computed
  bool get isLatestVersionKnown =>
      _remoteConfigStore.hasLatestStableAppVersion ||
      updateAvailabilityFuture.value == UpdateAvailability.updateNotAvailable;

  @computed
  bool get appUpdateAvailable {
    final latestStableAppVersion = _remoteConfigStore.latestStableAppVersion;
    final currentBuildVersion = _buildInfo.buildVersion;
    final updateAvailable = updateAvailabilityFuture.value == UpdateAvailability.updateAvailable;
    if (isCurrentVersionBehind(
          currentAppVersion: currentBuildVersion,
          comparisonVersion: latestStableAppVersion,
        ) ||
        updateAvailable) {
      return true;
    }
    return false;
  }
}
