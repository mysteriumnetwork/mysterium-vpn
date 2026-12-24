import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/extensions/string.dart';
import 'package:mysterium_vpn/stores/stores.dart';

enum _ABKey { reviewDestination }

class ABTestingStore extends ConfigCatStore {
  ABTestingStore(super.client, super.logger, this._analytics);

  final AnalyticsStore _analytics;

  // configFuture is not observable, so a reaction would only see the cached load.
  @override
  Future<void> refresh() async {
    await super.refresh();
    for (final MapEntry(:key, :value) in asUserProperties.entries) {
      try {
        await _analytics.setUserProperty(AnalyticsUserProperty.fromString(name: key, value: value));
      } catch (e, stack) {
        logger.warning('A/B group $key not reported', e, stack);
      }
    }
  }

  /// Which destination the review prompt's "Leave a review" button opens.
  /// Falls back to [ReviewDestination.store] when the variant is absent or not
  /// a string, so a malformed flag can never strand users without a review path.
  ReviewDestination get reviewDestination =>
      ReviewDestination.fromName(config[_ABKey.reviewDestination.name]?.toString());

  Map<String, String> get asUserProperties =>
      config.map((key, value) => MapEntry('group_${key.toSnakeCase}', value.toString()));
}
