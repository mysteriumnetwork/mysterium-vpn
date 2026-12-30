import 'package:configcat_client/configcat_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/stores/stores.dart';

import '../support/mocks.dart';

void main() {
  late RemoteConfigStore store;
  late MockConfigCatClient client;
  late MockTalker logger;
  late MockRealIPInfoStore ipInfoStore;
  late ConfigCatUser configCatUser;

  setUp(() async {
    client = MockConfigCatClient();
    logger = MockTalker();
    ipInfoStore = MockRealIPInfoStore();
    configCatUser = ConfigCatUser(identifier: 'mock');

    when(ipInfoStore.infoFuture).thenAnswer(
      (_) =>
          ObservableFuture.value(const IPInfo(ip: '192.168.1.1', country: 'LT', city: 'Vilnius')),
    );
    when(logger.handle(any, any)).thenAnswer((_) async {});
    when(logger.warning(any)).thenAnswer((_) async {});

    when(client.setDefaultUser(any)).thenAnswer((_) async {});
    when(client.forceRefresh())
        .thenAnswer((_) async => RefreshResult(true, null, RefreshErrorCode.none));
    when(client.getAllValues()).thenAnswer((_) async => {});
  });

  RemoteConfigStore createStore({bool isDev = true}) =>
      RemoteConfigStore(client, logger, isDev: isDev)..setUser(configCatUser);

  Future<RemoteConfigStore> storeWith(Map<String, dynamic> values) async {
    when(client.getAllValues()).thenAnswer((_) async => values);
    final store = createStore();
    await store.configFuture;
    return store;
  }

  group('RemoteConfigStore.cancelSubscriptionReasonKeys', () {
    test('returns null if config does not have the key', () async {
      store = createStore();
      await store.configFuture;
      expect(store.cancelSubscriptionReasonKeys, isNull);
    });

    test('returns set of strings if key exists and is array', () async {
      store = createStore();

      when(client.getAllValues())
          .thenAnswer((_) async => {'cancelSurveyOptions': '["ReasonA", "ReasonB"]'});
      await store.configFuture;
      expect(store.cancelSubscriptionReasonKeys, equals({'ReasonA', 'ReasonB'}));
    });

    test('returns null and logs a warning on invalid JSON', () async {
      store = createStore();

      when(client.getAllValues())
          .thenAnswer((_) async => {'cancelSurveyOptions': '{not valid json'});
      await store.configFuture;
      expect(store.cancelSubscriptionReasonKeys, isNull);
      verify(logger.warning(argThat(contains('cancelSurveyOptions')))).called(1);
      verifyNever(logger.handle(any, any));
    });

    test('handles non-iterable values gracefully', () async {
      store = createStore();

      when(client.getAllValues())
          .thenAnswer((_) async => {'cancelSurveyOptions': '"just a string"'});

      await store.configFuture;
      expect(store.cancelSubscriptionReasonKeys, isNull);
    });
  });

  group('RemoteConfigStore.pauseSubscriptionEnabled', () {
    test('returns the config value when present', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'pauseSubscriptionEnabled': true});
      store = createStore();
      await store.configFuture;
      expect(store.pauseSubscriptionEnabled, isTrue);
    });

    test('defaults to false when not in config', () async {
      when(client.getAllValues()).thenAnswer((_) async => {});
      store = createStore();
      await store.configFuture;
      expect(store.pauseSubscriptionEnabled, isFalse);
    });

    test('defaults to false when value has the wrong type', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'pauseSubscriptionEnabled': 'yes'});
      store = createStore();
      await store.configFuture;
      expect(store.pauseSubscriptionEnabled, isFalse);
    });
  });

  group('RemoteConfigStore.cancelSubscriptionPage', () {
    test('returns the config URL when present', () async {
      when(client.getAllValues())
          .thenAnswer((_) async => {'cancelSubscriptionPage': 'https://example.com/cancel'});
      store = createStore();
      await store.configFuture;
      expect(store.cancelSubscriptionPage, 'https://example.com/cancel');
    });

    test('falls back to Env.cancelSubscriptionPage when not in config', () async {
      when(client.getAllValues()).thenAnswer((_) async => {});
      store = createStore();
      await store.configFuture;
      expect(store.cancelSubscriptionPage, Env.cancelSubscriptionPage);
    });

    test('trims whitespace', () async {
      when(client.getAllValues())
          .thenAnswer((_) async => {'cancelSubscriptionPage': '  https://example.com/cancel  '});
      store = createStore();
      await store.configFuture;
      expect(store.cancelSubscriptionPage, 'https://example.com/cancel');
    });

    test('falls back to Env when config is whitespace-only', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'cancelSubscriptionPage': '   '});
      store = createStore();
      await store.configFuture;
      expect(store.cancelSubscriptionPage, Env.cancelSubscriptionPage.trim());
      verifyNever(logger.warning(any));
    });

    test('falls back to Env when value has the wrong type', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'cancelSubscriptionPage': true});
      store = createStore();
      await store.configFuture;
      expect(store.cancelSubscriptionPage, Env.cancelSubscriptionPage.trim());
    });
  });

  group('RemoteConfigStore.upgradeSubscriptionPage / manageSubscriptionPage', () {
    test('falls back to Env when config is whitespace-only', () async {
      when(
        client.getAllValues(),
      ).thenAnswer((_) async => {'upgradeSubscriptionPage': '  ', 'manageSubscriptionPage': '\t'});
      store = createStore();
      await store.configFuture;
      expect(store.upgradeSubscriptionPage, Env.upgradeSubscriptionPage.trim());
      expect(store.manageSubscriptionPage, Env.manageSubscriptionPage.trim());
    });
  });

  group('RemoteConfigStore.splitTunnelingEnabled', () {
    test('defaults to the dev flavor only', () async {
      store = createStore(isDev: false);
      await store.configFuture;
      expect(store.splitTunnelingEnabled, isFalse);

      store = createStore();
      await store.configFuture;
      expect(store.splitTunnelingEnabled, isTrue);
    });

    test('returns the config value when present', () async {
      expect((await storeWith({'splitTunnelingEnabled': false})).splitTunnelingEnabled, isFalse);

      when(client.getAllValues()).thenAnswer((_) async => {'splitTunnelingEnabled': true});
      store = createStore(isDev: false);
      await store.configFuture;
      expect(store.splitTunnelingEnabled, isTrue);
    });

    test('falls back to the default when the value has the wrong type', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'splitTunnelingEnabled': 'yes'});
      store = createStore(isDev: false);
      await store.configFuture;
      expect(store.splitTunnelingEnabled, isFalse);
    });
  });

  group('RemoteConfigStore.splitTunnelingWindowsEnabled', () {
    test('defaults to the dev flavor only', () async {
      store = createStore(isDev: false);
      await store.configFuture;
      expect(store.splitTunnelingWindowsEnabled, isFalse);

      store = createStore();
      await store.configFuture;
      expect(store.splitTunnelingWindowsEnabled, isTrue);
    });

    test('returns the config value when present', () async {
      expect(
        (await storeWith({'splitTunnelingWindowsEnabled': false})).splitTunnelingWindowsEnabled,
        isFalse,
      );

      when(client.getAllValues()).thenAnswer((_) async => {'splitTunnelingWindowsEnabled': true});
      store = createStore(isDev: false);
      await store.configFuture;
      expect(store.splitTunnelingWindowsEnabled, isTrue);
    });

    test('falls back to the default when the value has the wrong type', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'splitTunnelingWindowsEnabled': 'yes'});
      store = createStore(isDev: false);
      await store.configFuture;
      expect(store.splitTunnelingWindowsEnabled, isFalse);
    });
  });

  group('RemoteConfigStore.enableQaHelpers', () {
    test('returns value from config if present', () async {
      store = createStore();

      // Simulate config with enableQaHelpers set to true
      when(client.getAllValues()).thenAnswer((_) async => {'enableQaHelpers': true});
      await store.configFuture;
      expect(store.enableQaHelpers, isTrue);

      // Simulate config with enableQaHelpers set to false
      when(client.getAllValues()).thenAnswer((_) async => {'enableQaHelpers': false});
      // Re-create store to refresh config
      store = createStore();
      await store.configFuture;
      expect(store.enableQaHelpers, isFalse);
    });

    test('returns true if not in config but env is dev', () async {
      // Mock flavorConfig.env.isDev to true
      store = createStore();
      when(client.getAllValues()).thenAnswer((_) async => {});
      await store.configFuture;
      expect(store.enableQaHelpers, isTrue);
    });

    test('returns false if not in config and env is not dev', () async {
      // Mock flavorConfig.env.isDev to false
      store = createStore(isDev: false);
      when(client.getAllValues()).thenAnswer((_) async => {});
      await store.configFuture;
      expect(store.enableQaHelpers, isFalse);
    });
  });

  group('RemoteConfigStore.locationsPullToRefreshEnabled', () {
    test('returns value from config if present', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'locationsPullToRefreshEnabled': false});
      store = createStore();
      await store.configFuture;
      expect(store.locationsPullToRefreshEnabled, isFalse);
    });

    test('defaults to true when not in config', () async {
      when(client.getAllValues()).thenAnswer((_) async => {});
      store = createStore();
      await store.configFuture;
      expect(store.locationsPullToRefreshEnabled, isTrue);
    });

    test('defaults to true when value has the wrong type', () async {
      when(client.getAllValues())
          .thenAnswer((_) async => {'locationsPullToRefreshEnabled': 'nope'});
      store = createStore();
      await store.configFuture;
      expect(store.locationsPullToRefreshEnabled, isTrue);
    });
  });

  group('RemoteConfigStore.favoriteLocationsEnabled', () {
    test('returns the config value when present', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'favoriteLocationsEnabled': true});
      store = createStore();
      await store.configFuture;
      expect(store.favoriteLocationsEnabled, isTrue);
    });

    test('defaults to false when not in config', () async {
      when(client.getAllValues()).thenAnswer((_) async => {});
      store = createStore();
      await store.configFuture;
      expect(store.favoriteLocationsEnabled, isFalse);
    });

    test('defaults to false when value has the wrong type', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'favoriteLocationsEnabled': 'yes'});
      store = createStore();
      await store.configFuture;
      expect(store.favoriteLocationsEnabled, isFalse);
    });
  });

  group('RemoteConfigStore.termsConditionsEnabled', () {
    test('returns the config value when present', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'termsConditionsEnabled': true});
      store = createStore();
      await store.configFuture;
      expect(store.termsConditionsEnabled, isTrue);
    });

    test('returns false when the flag acts as a kill switch', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'termsConditionsEnabled': false});
      store = createStore();
      await store.configFuture;
      expect(store.termsConditionsEnabled, isFalse);
    });

    test('defaults to true when not in config', () async {
      when(client.getAllValues()).thenAnswer((_) async => {});
      store = createStore();
      await store.configFuture;
      expect(store.termsConditionsEnabled, isTrue);
    });

    test('defaults to true when value has the wrong type', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'termsConditionsEnabled': 'yes'});
      store = createStore();
      await store.configFuture;
      expect(store.termsConditionsEnabled, isTrue);
    });
  });

  group('RemoteConfigStore.newsCenterEnabled', () {
    test('returns the config value when present (false acts as a kill switch)', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'newsCenterEnabled': false});
      store = createStore();
      await store.configFuture;
      expect(store.newsCenterEnabled, isFalse);
    });

    test('defaults to true when not in config', () async {
      when(client.getAllValues()).thenAnswer((_) async => {});
      store = createStore();
      await store.configFuture;
      expect(store.newsCenterEnabled, isTrue);
    });

    test('defaults to true when value has the wrong type', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'newsCenterEnabled': 'yes'});
      store = createStore();
      await store.configFuture;
      expect(store.newsCenterEnabled, isTrue);
    });
  });

  group('RemoteConfigStore.pushNotificationsEnabled', () {
    test('returns the config value when present (false acts as a kill switch)', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'pushNotificationsEnabled': false});
      store = createStore();
      await store.configFuture;
      expect(store.pushNotificationsEnabled, isFalse);
    });

    test('returns true when the config says true', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'pushNotificationsEnabled': true});
      store = createStore();
      await store.configFuture;
      expect(store.pushNotificationsEnabled, isTrue);
    });

    test('defaults to true when not in config', () async {
      when(client.getAllValues()).thenAnswer((_) async => {});
      store = createStore();
      await store.configFuture;
      expect(store.pushNotificationsEnabled, isTrue);
    });

    test('defaults to true when value has the wrong type', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'pushNotificationsEnabled': 'yes'});
      store = createStore();
      await store.configFuture;
      expect(store.pushNotificationsEnabled, isTrue);
    });

    // Env.notifierConfigured is true under .env.dev, so the flag decides here.
    test('notifierEnabled follows the flag', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'pushNotificationsEnabled': false});
      store = createStore();
      await store.configFuture;
      expect(store.notifierEnabled, isFalse);
    });
  });

  group('RemoteConfigStore.switchThroughTunnelEnabled', () {
    test('returns the config value when present (false acts as a kill switch)', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'switchThroughTunnelEnabled': false});
      store = createStore();
      await store.configFuture;
      expect(store.switchThroughTunnelEnabled, isFalse);
    });

    test('returns true when the config says true', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'switchThroughTunnelEnabled': true});
      store = createStore();
      await store.configFuture;
      expect(store.switchThroughTunnelEnabled, isTrue);
    });

    test('defaults to true when not in config', () async {
      when(client.getAllValues()).thenAnswer((_) async => {});
      store = createStore();
      await store.configFuture;
      expect(store.switchThroughTunnelEnabled, isTrue);
    });

    test('defaults to true when value has the wrong type', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'switchThroughTunnelEnabled': 'yes'});
      store = createStore();
      await store.configFuture;
      expect(store.switchThroughTunnelEnabled, isTrue);
    });
  });

  group('RemoteConfigStore.newsCenterRefreshIntervalMinutes', () {
    test('returns the config value when present (0 disables auto-refresh)', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'newsCenterRefreshIntervalMinutes': 0});
      store = createStore();
      await store.configFuture;
      expect(store.newsCenterRefreshIntervalMinutes, 0);
    });

    test('returns a valid positive value', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'newsCenterRefreshIntervalMinutes': 15});
      store = createStore();
      await store.configFuture;
      expect(store.newsCenterRefreshIntervalMinutes, 15);
    });

    test('defaults to 30 when not in config', () async {
      when(client.getAllValues()).thenAnswer((_) async => {});
      store = createStore();
      await store.configFuture;
      expect(store.newsCenterRefreshIntervalMinutes, 30);
    });

    test('defaults to 30 when value has the wrong type', () async {
      when(client.getAllValues())
          .thenAnswer((_) async => {'newsCenterRefreshIntervalMinutes': '15'});
      store = createStore();
      await store.configFuture;
      expect(store.newsCenterRefreshIntervalMinutes, 30);
    });

    test('defaults to 30 when value is negative (out of range)', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'newsCenterRefreshIntervalMinutes': -5});
      store = createStore();
      await store.configFuture;
      expect(store.newsCenterRefreshIntervalMinutes, 30);
    });
  });

  group('RemoteConfigStore.locationsRefreshButtonEnabled', () {
    test('returns value from config if present', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'locationsRefreshButtonEnabled': false});
      store = createStore();
      await store.configFuture;
      expect(store.locationsRefreshButtonEnabled, isFalse);
    });

    test('defaults to true when not in config', () async {
      when(client.getAllValues()).thenAnswer((_) async => {});
      store = createStore();
      await store.configFuture;
      expect(store.locationsRefreshButtonEnabled, isTrue);
    });

    test('defaults to true when value has the wrong type', () async {
      when(client.getAllValues()).thenAnswer((_) async => {'locationsRefreshButtonEnabled': 1});
      store = createStore();
      await store.configFuture;
      expect(store.locationsRefreshButtonEnabled, isTrue);
    });
  });

  group('RemoteConfigStore.gatewaysSupportingUpgrade', () {
    test('returns parsed set if valid JSON array is provided', () async {
      store = createStore();

      when(client.getAllValues())
          .thenAnswer((_) async => {'gatewaysSupportingUpgrade': '["stripe", "adyen", "paypal"]'});
      await store.configFuture;
      expect(store.gatewaysSupportingUpgrade, equals({'stripe', 'adyen', 'paypal'}));
    });

    test('lowercases all keys from the array', () async {
      store = createStore();

      when(client.getAllValues())
          .thenAnswer((_) async => {'gatewaysSupportingUpgrade': '["Stripe", "ADYEN", "PayPal"]'});
      await store.configFuture;
      expect(store.gatewaysSupportingUpgrade, equals({'stripe', 'adyen', 'paypal'}));
    });

    test('returns default set if key is not present in config', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {});
      await store.configFuture;
      expect(store.gatewaysSupportingUpgrade, equals({'stripe', 'adyen', 'primer'}));
    });

    test('returns default set if JSON is invalid', () async {
      store = createStore();

      when(client.getAllValues())
          .thenAnswer((_) async => {'gatewaysSupportingUpgrade': '{not valid json'});
      await store.configFuture;
      expect(store.gatewaysSupportingUpgrade, equals({'stripe', 'adyen', 'primer'}));
    });

    test('returns default set if JSON is not an array', () async {
      store = createStore();

      when(client.getAllValues())
          .thenAnswer((_) async => {'gatewaysSupportingUpgrade': '"just a string"'});
      await store.configFuture;
      expect(store.gatewaysSupportingUpgrade, equals({'stripe', 'adyen', 'primer'}));
    });

    test('handles empty array gracefully', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'gatewaysSupportingUpgrade': '[]'});
      await store.configFuture;
      expect(store.gatewaysSupportingUpgrade, equals(<String>{}));
    });

    test('handles array with null values gracefully', () async {
      store = createStore();

      when(client.getAllValues())
          .thenAnswer((_) async => {'gatewaysSupportingUpgrade': '["stripe", null, "adyen"]'});
      await store.configFuture;
      expect(store.gatewaysSupportingUpgrade, equals({'stripe', 'null', 'adyen'}));
    });
  });

  group('RemoteConfigStore.checkoutWebRedirectUrl', () {
    test('returns parsed Uri if valid URL string is provided', () async {
      store = createStore();
      const testUrl = 'https://example.com/checkout';

      when(client.getAllValues()).thenAnswer((_) async => {'checkoutWebRedirectUrl': testUrl});
      await store.configFuture;
      expect(store.checkoutWebRedirectUrl, equals(Uri.parse(testUrl)));
    });

    test('returns default Uri if key is not present in config', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {});
      await store.configFuture;

      // The default should be Uri.https(Env.webAppUrl, '/checkout/payment-upgrade')
      expect(store.checkoutWebRedirectUrl.path, contains('/checkout/payment-upgrade'));
      expect(store.checkoutWebRedirectUrl.scheme, equals('https'));
    });

    test('returns default Uri for a blank value', () async {
      final store = await storeWith({'checkoutWebRedirectUrl': ' '});
      expect(store.checkoutWebRedirectUrl.path, '/checkout/payment-upgrade');
      expect(store.checkoutWebRedirectUrl.scheme, 'https');
    });

    test('returns default Uri if URL parsing fails with invalid scheme', () async {
      store = createStore();

      when(client.getAllValues())
          .thenAnswer((_) async => {'checkoutWebRedirectUrl': ':::invalid:::'});
      await store.configFuture;

      expect(store.checkoutWebRedirectUrl.path, contains('/checkout/payment-upgrade'));
      expect(store.checkoutWebRedirectUrl.scheme, equals('https'));
    });

    test('handles relative path gracefully', () async {
      store = createStore();

      when(client.getAllValues())
          .thenAnswer((_) async => {'checkoutWebRedirectUrl': '/checkout/custom'});
      await store.configFuture;

      final uri = store.checkoutWebRedirectUrl;
      expect(uri.path, equals('/checkout/custom'));
    });

    test('handles URL with path segments correctly', () async {
      store = createStore();
      const testUrl = 'https://api.example.com/v1/checkout/payment';

      when(client.getAllValues()).thenAnswer((_) async => {'checkoutWebRedirectUrl': testUrl});
      await store.configFuture;

      final uri = store.checkoutWebRedirectUrl;
      expect(uri.scheme, equals('https'));
      expect(uri.host, equals('api.example.com'));
      expect(uri.path, equals('/v1/checkout/payment'));
    });

    test('handles URL with query parameters correctly', () async {
      store = createStore();
      const testUrl = 'https://example.com/checkout?token=123&lang=en';

      when(client.getAllValues()).thenAnswer((_) async => {'checkoutWebRedirectUrl': testUrl});
      await store.configFuture;

      final uri = store.checkoutWebRedirectUrl;
      expect(uri.queryParameters['token'], equals('123'));
      expect(uri.queryParameters['lang'], equals('en'));
    });
  });

  group('RemoteConfigStore.hideReedemCode', () {
    test('returns false if key is not present in config (default)', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {});
      await store.configFuture;
      expect(store.hideReedemCode, isFalse);
    });

    test('returns true if config has true value', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'hideReedemCode': true});
      await store.configFuture;
      expect(store.hideReedemCode, isTrue);
    });

    test('returns false if config has false value', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'hideReedemCode': false});
      await store.configFuture;
      expect(store.hideReedemCode, isFalse);
    });
  });

  group('RemoteConfigStore.pricingMonthly', () {
    test('returns true if config has true value', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'pricingMonthly': true});
      await store.configFuture;
      expect(store.pricingMonthly, isTrue);
    });

    test('returns false if config has false value', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'pricingMonthly': false});
      await store.configFuture;
      expect(store.pricingMonthly, isFalse);
    });

    test('returns true if key is not present in config (default)', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {});
      await store.configFuture;
      expect(store.pricingMonthly, isTrue);
    });

    test('defaults to true when value has the wrong type', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'pricingMonthly': 'false'});
      await store.configFuture;
      expect(store.pricingMonthly, isTrue);
    });
  });

  group('RemoteConfigStore.pushNotifPermissionPromptCooldown', () {
    test('defaults to 24 when the key is absent', () async {
      expect((await storeWith({})).pushNotifPermissionPromptCooldown, 24);
    });

    test('returns the configured value', () async {
      final store = await storeWith({'pushNotifPermissionPromptCooldown': 6});
      expect(store.pushNotifPermissionPromptCooldown, 6);
    });

    test('defaults to 24 when value has the wrong type', () async {
      final store = await storeWith({'pushNotifPermissionPromptCooldown': '6'});
      expect(store.pushNotifPermissionPromptCooldown, 24);
    });

    test('defaults to 24 when value is negative', () async {
      final store = await storeWith({'pushNotifPermissionPromptCooldown': -1});
      expect(store.pushNotifPermissionPromptCooldown, 24);
    });
  });

  group('RemoteConfigStore.residentialEducationConnectThreshold', () {
    test('returns 2 if key is not present in config (default)', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer((_) async => {});
      await store.configFuture;
      expect(store.residentialEducationConnectThreshold, 2);
    });

    test('returns config value when a positive int', () async {
      store = createStore();
      when(client.getAllValues())
          .thenAnswer((_) async => {'residentialEducationConnectThreshold': 3});
      await store.configFuture;
      expect(store.residentialEducationConnectThreshold, 3);
    });

    test('falls back to default when value is zero or negative', () async {
      store = createStore();
      when(client.getAllValues())
          .thenAnswer((_) async => {'residentialEducationConnectThreshold': 0});
      await store.configFuture;
      expect(store.residentialEducationConnectThreshold, 2);
    });

    test('falls back to default when value is not an int', () async {
      store = createStore();
      when(client.getAllValues())
          .thenAnswer((_) async => {'residentialEducationConnectThreshold': '3'});
      await store.configFuture;
      expect(store.residentialEducationConnectThreshold, 2);
    });
  });

  group('RemoteConfigStore.residentialReminderInterval', () {
    test('returns 30 days if key is not present in config (default)', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer((_) async => {});
      await store.configFuture;
      expect(store.residentialReminderInterval, const Duration(days: 30));
    });

    test('interprets the config value as minutes', () async {
      store = createStore();
      when(client.getAllValues())
          .thenAnswer((_) async => {'residentialReminderIntervalMinutes': 2});
      await store.configFuture;
      expect(store.residentialReminderInterval, const Duration(minutes: 2));
    });

    test('falls back to default when value is zero or negative', () async {
      store = createStore();
      when(client.getAllValues())
          .thenAnswer((_) async => {'residentialReminderIntervalMinutes': 0});
      await store.configFuture;
      expect(store.residentialReminderInterval, const Duration(days: 30));
    });

    test('falls back to default when value is not an int', () async {
      store = createStore();
      when(client.getAllValues())
          .thenAnswer((_) async => {'residentialReminderIntervalMinutes': '5'});
      await store.configFuture;
      expect(store.residentialReminderInterval, const Duration(days: 30));
    });
  });

  group('RemoteConfigStore.locationsRefreshInterval', () {
    test('returns 10 minutes if key is not present in config (default)', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer((_) async => {});
      await store.configFuture;
      expect(store.locationsRefreshInterval, const Duration(minutes: 10));
    });

    test('interprets the config value as seconds', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer((_) async => {'locationsRefreshInterval': 120});
      await store.configFuture;
      expect(store.locationsRefreshInterval, const Duration(minutes: 2));
    });

    // It feeds a periodic timer: zero would poll without pause.
    test('falls back to default when value is zero or negative', () async {
      for (final value in [0, -30]) {
        store = createStore();
        when(client.getAllValues()).thenAnswer((_) async => {'locationsRefreshInterval': value});
        await store.configFuture;
        expect(store.locationsRefreshInterval, const Duration(minutes: 10), reason: '$value');
      }
    });

    test('falls back to default when value is not an int', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer((_) async => {'locationsRefreshInterval': '120'});
      await store.configFuture;
      expect(store.locationsRefreshInterval, const Duration(minutes: 10));
    });
  });

  group('RemoteConfigStore.userIntentsRefreshInterval', () {
    test('returns 10 minutes if key is not present in config (default)', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer((_) async => {});
      await store.configFuture;
      expect(store.userIntentsRefreshInterval, const Duration(minutes: 10));
    });

    test('interprets the config value as seconds', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer((_) async => {'userIntentsRefreshInterval': 120});
      await store.configFuture;
      expect(store.userIntentsRefreshInterval, const Duration(minutes: 2));
    });

    // It feeds a periodic timer: zero would poll without pause.
    test('falls back to default when value is zero or negative', () async {
      for (final value in [0, -30]) {
        store = createStore();
        when(client.getAllValues()).thenAnswer((_) async => {'userIntentsRefreshInterval': value});
        await store.configFuture;
        expect(store.userIntentsRefreshInterval, const Duration(minutes: 10), reason: '$value');
      }
    });

    test('falls back to default when value is not an int', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer((_) async => {'userIntentsRefreshInterval': '120'});
      await store.configFuture;
      expect(store.userIntentsRefreshInterval, const Duration(minutes: 10));
    });
  });

  group('RemoteConfigStore.canShowNoSubsOnboardingFlow', () {
    test('returns true if key is not present in config (default)', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {});
      await store.configFuture;
      expect(store.canShowNoSubsOnboardingFlow, isTrue);
    });

    test('returns true if config has true value', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'canShowNoSubsOnboardingFlow': true});
      await store.configFuture;
      expect(store.canShowNoSubsOnboardingFlow, isTrue);
    });

    test('returns false if config has false value (kill switch flipped)', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'canShowNoSubsOnboardingFlow': false});
      await store.configFuture;
      expect(store.canShowNoSubsOnboardingFlow, isFalse);
    });
  });

  group('RemoteConfigStore.reviewPromptConfig', () {
    test('returns defaults when key is absent', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer((_) async => {});
      await store.configFuture;
      final config = store.reviewPromptConfig;
      expect(config.enabled, isTrue);
      expect(config.minAccountAgeMinutes, 10080);
      expect(config.minAppOpens, 5);
      expect(config.minConnections, 10);
      expect(config.cleanSessionsRequired, 3);
      expect(config.stableSessionSeconds, 60);
      expect(config.cooldownDismissMinutes, 43200);
      expect(config.cooldownNegativeMinutes, 108000);
      expect(config.cooldownPositiveMinutes, 151200);
      expect(config.yearlyCap, 3);
    });

    test('parses a full JSON payload', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer(
        (_) async => {
          'reviewPromptConfig':
              '{"enabled":false,"minAccountAgeMinutes":14,"minAppOpens":8,"minConnections":20,'
              '"cleanSessionsRequired":2,"stableSessionSeconds":120,"cooldownDismissMinutes":45,'
              '"cooldownNegativeMinutes":90,"cooldownPositiveMinutes":120,"yearlyCap":5}',
        },
      );
      await store.configFuture;
      final config = store.reviewPromptConfig;
      expect(config.enabled, isFalse);
      expect(config.minAccountAgeMinutes, 14);
      expect(config.minAppOpens, 8);
      expect(config.minConnections, 20);
      expect(config.cleanSessionsRequired, 2);
      expect(config.stableSessionSeconds, 120);
      expect(config.cooldownDismissMinutes, 45);
      expect(config.cooldownNegativeMinutes, 90);
      expect(config.cooldownPositiveMinutes, 120);
      expect(config.yearlyCap, 5);
    });

    test('falls back per-field for missing/invalid entries', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer(
        // minAppOpens present, cooldownDismissMinutes negative, yearlyCap wrong type.
        (_) async => {
          'reviewPromptConfig': '{"minAppOpens":8,"cooldownDismissMinutes":-1,"yearlyCap":"oops"}',
        },
      );
      await store.configFuture;
      final config = store.reviewPromptConfig;
      expect(config.minAppOpens, 8); // honoured
      expect(config.cooldownDismissMinutes, 43200); // negative → default
      expect(config.yearlyCap, 3); // wrong type → default
      expect(config.minConnections, 10); // absent → default
    });

    test('accepts zero (gate/cooldown disabled)', () async {
      store = createStore();
      when(
        client.getAllValues(),
      ).thenAnswer((_) async => {'reviewPromptConfig': '{"minAccountAgeMinutes":0,"yearlyCap":0}'});
      await store.configFuture;
      expect(store.reviewPromptConfig.minAccountAgeMinutes, 0);
      expect(store.reviewPromptConfig.yearlyCap, 0);
    });

    test('returns defaults when JSON is malformed', () async {
      store = createStore();
      when(client.getAllValues())
          .thenAnswer((_) async => {'reviewPromptConfig': '{not valid json'});
      await store.configFuture;
      expect(store.reviewPromptConfig.minAppOpens, 5);
    });
  });

  group('RemoteConfigStore.canShowSubscriptionOnboardingFlow', () {
    test('returns true if key is not present in config (default)', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {});
      await store.configFuture;
      expect(store.canShowSubscriptionOnboardingFlow, isTrue);
    });

    test('returns true if config has true value', () async {
      store = createStore();

      when(client.getAllValues())
          .thenAnswer((_) async => {'canShowSubscriptionOnboardingFlow': true});
      await store.configFuture;
      expect(store.canShowSubscriptionOnboardingFlow, isTrue);
    });

    test('returns false if config has false value (kill switch flipped)', () async {
      store = createStore();

      when(client.getAllValues())
          .thenAnswer((_) async => {'canShowSubscriptionOnboardingFlow': false});
      await store.configFuture;
      expect(store.canShowSubscriptionOnboardingFlow, isFalse);
    });
  });

  group('RemoteConfigStore.shouldCheckUdp', () {
    test('defaults to true when the key is absent', () async {
      store = createStore();
      await store.configFuture;
      expect(store.shouldCheckUdp, isTrue);
    });

    test('returns the configured value', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'shouldCheckUdp': false});
      await store.configFuture;
      expect(store.shouldCheckUdp, isFalse);
    });

    test('defaults to true on a wrong-typed value', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'shouldCheckUdp': 'nope'});
      await store.configFuture;
      expect(store.shouldCheckUdp, isTrue);
    });
  });

  group('RemoteConfigStore.showApiVersion', () {
    test('defaults to false when the key is absent', () async {
      store = createStore();
      await store.configFuture;
      expect(store.showApiVersion, isFalse);
    });

    test('returns the configured value', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'showApiVersion': true});
      await store.configFuture;
      expect(store.showApiVersion, isTrue);
    });

    test('is independent of showCitiesAndStates', () async {
      store = createStore();

      when(client.getAllValues())
          .thenAnswer((_) async => {'showApiVersion': false, 'showCitiesAndStates': true});
      await store.configFuture;
      expect(store.showApiVersion, isFalse);
      expect(store.showCitiesAndStates, isTrue);
    });

    test('defaults to false on a wrong-typed value', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'showApiVersion': 'yes'});
      await store.configFuture;
      expect(store.showApiVersion, isFalse);
    });
  });

  group('RemoteConfigStore.showCitiesAndStates', () {
    test('defaults to false when the key is absent', () async {
      store = createStore();
      await store.configFuture;
      expect(store.showCitiesAndStates, isFalse);
    });

    test('returns the configured value', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'showCitiesAndStates': true});
      await store.configFuture;
      expect(store.showCitiesAndStates, isTrue);
    });

    test('defaults to false on a wrong-typed value', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'showCitiesAndStates': 1});
      await store.configFuture;
      expect(store.showCitiesAndStates, isFalse);
    });
  });

  group('RemoteConfigStore.isProtocolPickerAvailable', () {
    test('defaults to false when the key is absent', () async {
      store = createStore();
      await store.configFuture;
      expect(store.isProtocolPickerAvailable, isFalse);
    });

    test('returns the configured value', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'isProtocolPickerAvailable': true});
      await store.configFuture;
      expect(store.isProtocolPickerAvailable, isTrue);
    });

    test('defaults to false on a wrong-typed value', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'isProtocolPickerAvailable': 1});
      await store.configFuture;
      expect(store.isProtocolPickerAvailable, isFalse);
    });
  });

  group('RemoteConfigStore.vlessEnabled', () {
    test('defaults to false when the key is absent', () async {
      store = createStore();
      await store.configFuture;
      expect(store.vlessEnabled, isFalse);
    });

    test('returns the configured value', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'vlessEnabled': true});
      await store.configFuture;
      expect(store.vlessEnabled, isTrue);
    });

    test('defaults to false on a wrong-typed value', () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'vlessEnabled': 'yes'});
      await store.configFuture;
      expect(store.vlessEnabled, isFalse);
    });
  });

  // The single Windows min-version key since the Microsoft Store build was
  // retired; it now gates every Windows user, not just standalone installs.
  group('RemoteConfigStore.minWindowsStandAloneBuildNumber', () {
    test('returns the configured value', () async {
      store = createStore();

      when(client.getAllValues())
          .thenAnswer((_) async => {'minWindowsStandAloneBuildNumber': '2.5.0'});
      await store.configFuture;
      expect(store.minWindowsStandAloneBuildNumber, '2.5.0');
    });

    test("defaults to '0' when not in config", () async {
      store = createStore();

      await store.configFuture;
      expect(store.minWindowsStandAloneBuildNumber, '0');
    });

    test("defaults to '0' on a wrong-typed value", () async {
      store = createStore();

      when(client.getAllValues()).thenAnswer((_) async => {'minWindowsStandAloneBuildNumber': 2});
      await store.configFuture;
      expect(store.minWindowsStandAloneBuildNumber, '0');
    });
  });

  group('RemoteConfigStore.domainDiscoveryConfig', () {
    void expectDefaults(DiscoveryTuning tuning) {
      expect(tuning.enabled, isTrue);
      expect(tuning.checkInterval, const Duration(minutes: 30));
      expect(tuning.cooldown, const Duration(minutes: 30));
      expect(tuning.refreshInterval, const Duration(hours: 1));
    }

    test('returns defaults when the key is absent — discovery ships on', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer((_) async => {});
      await store.configFuture;
      expectDefaults(store.domainDiscoveryConfig);
    });

    test('reads every field from a full payload', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer(
        (_) async => {
          'domainDiscoveryConfig':
              '{"enabled":false,"checkIntervalMinutes":5,"cooldownMinutes":10,'
              '"refreshIntervalMinutes":15}',
        },
      );
      await store.configFuture;
      final tuning = store.domainDiscoveryConfig;
      expect(tuning.enabled, isFalse);
      expect(tuning.checkInterval, const Duration(minutes: 5));
      expect(tuning.cooldown, const Duration(minutes: 10));
      expect(tuning.refreshInterval, const Duration(minutes: 15));
    });

    test('each wrong-typed field falls back on its own', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer(
        (_) async => {
          'domainDiscoveryConfig':
              '{"enabled":"no","checkIntervalMinutes":"5","cooldownMinutes":true,'
              '"refreshIntervalMinutes":1.5}',
        },
      );
      await store.configFuture;
      expectDefaults(store.domainDiscoveryConfig);
    });

    test('out-of-range intervals fall back, and a zero check interval does not', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer(
        (_) async => {
          'domainDiscoveryConfig':
              '{"checkIntervalMinutes":0,"cooldownMinutes":-5,"refreshIntervalMinutes":2000}',
        },
      );
      await store.configFuture;
      final tuning = store.domainDiscoveryConfig;
      expect(tuning.checkInterval, Duration.zero);
      expect(tuning.cooldown, const Duration(minutes: 30));
      expect(tuning.refreshInterval, const Duration(hours: 1));
    });

    test('decodes the payload once while it is unchanged', () async {
      store = createStore();
      when(client.getAllValues())
          .thenAnswer((_) async => {'domainDiscoveryConfig': '{"enabled":false}'});
      await store.configFuture;

      expect(identical(store.domainDiscoveryConfig, store.domainDiscoveryConfig), isTrue);
      expect(store.domainDiscoveryConfig.enabled, isFalse);
    });

    test('an undecodable payload yields the defaults', () async {
      store = createStore();
      when(client.getAllValues())
          .thenAnswer((_) async => {'domainDiscoveryConfig': 'not json at all'});
      await store.configFuture;
      expectDefaults(store.domainDiscoveryConfig);
    });
  });

  group('RemoteConfigStore.tunnelHealthConfig', () {
    void expectDefaults(TunnelHealthConfig config) {
      expect(config.enabled, isFalse);
      expect(config.minBackgroundSeconds, 300);
      expect(config.degradedFloorMs, 1500);
      expect(config.latencyRatioPercent, 200);
    }

    test('returns defaults when the key is absent — the feature ships dark', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer((_) async => {});
      await store.configFuture;
      final config = store.tunnelHealthConfig;
      expectDefaults(config);
    });

    test('reads every field from a full payload', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer(
        (_) async => {
          'tunnelHealthConfig':
              '{"enabled":true,"minBackgroundSeconds":15,"degradedFloorMs":3000,'
              '"latencyRatioPercent":300}',
        },
      );
      await store.configFuture;
      final config = store.tunnelHealthConfig;
      expect(config.enabled, isTrue);
      expect(config.minBackgroundSeconds, 15);
      expect(config.degradedFloorMs, 3000);
      expect(config.latencyRatioPercent, 300);
    });

    test('a partial payload keeps defaults for the fields it omits', () async {
      store = createStore();
      when(client.getAllValues())
          .thenAnswer((_) async => {'tunnelHealthConfig': '{"enabled":true}'});
      await store.configFuture;
      final config = store.tunnelHealthConfig;
      expect(config.enabled, isTrue);
      expect(config.minBackgroundSeconds, 300);
      expect(config.degradedFloorMs, 1500);
      expect(config.latencyRatioPercent, 200);
    });

    test('each wrong-typed field falls back on its own', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer(
        (_) async => {
          // latencyRatioPercent as a double is the exact foot-gun the int
          // percentage exists to avoid.
          'tunnelHealthConfig':
              '{"enabled":"yes","minBackgroundSeconds":"15","degradedFloorMs":true,'
              '"latencyRatioPercent":2.0}',
        },
      );
      await store.configFuture;
      final config = store.tunnelHealthConfig;
      expectDefaults(config);
    });

    test('zero disables the check but is rejected for the thresholds', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer(
        (_) async => {
          'tunnelHealthConfig':
              '{"minBackgroundSeconds":0,"degradedFloorMs":0,"latencyRatioPercent":0}',
        },
      );
      await store.configFuture;
      final config = store.tunnelHealthConfig;
      expect(config.minBackgroundSeconds, 0);
      expect(config.degradedFloorMs, 1500);
      expect(config.latencyRatioPercent, 200);
    });

    test('a latency floor at or above the probe timeout is out of range', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer(
        // 5000 == the probe timeout, so no successful leg could ever reach it.
        (_) async => {'tunnelHealthConfig': '{"degradedFloorMs":5000}'},
      );
      await store.configFuture;
      expect(store.tunnelHealthConfig.degradedFloorMs, 1500);
    });

    test('negative values are out of range for every numeric field', () async {
      store = createStore();
      when(client.getAllValues()).thenAnswer(
        (_) async => {
          'tunnelHealthConfig':
              '{"minBackgroundSeconds":-1,"degradedFloorMs":-1,"latencyRatioPercent":-1}',
        },
      );
      await store.configFuture;
      final config = store.tunnelHealthConfig;
      expect(config.minBackgroundSeconds, 300);
      expect(config.degradedFloorMs, 1500);
      expect(config.latencyRatioPercent, 200);
    });

    test('reads a list of control IPs from the payload', () async {
      store = createStore();
      when(client.getAllValues())
          .thenAnswer((_) async => {'tunnelHealthConfig': '{"controlIps":["1.2.3.4","5.6.7.8"]}'});
      await store.configFuture;
      expect(store.tunnelHealthConfig.controlIps, ['1.2.3.4', '5.6.7.8']);
    });

    test('accepts a bare string for the single-address form', () async {
      store = createStore();
      when(client.getAllValues())
          .thenAnswer((_) async => {'tunnelHealthConfig': '{"controlIps":"1.2.3.4"}'});
      await store.configFuture;
      expect(store.tunnelHealthConfig.controlIps, ['1.2.3.4']);
    });

    test('keeps only the parseable members', () async {
      store = createStore();
      when(
        client.getAllValues(),
      ).thenAnswer((_) async => {'tunnelHealthConfig': '{"controlIps":["1.2.3.4","not-an-ip"]}'});
      await store.configFuture;
      expect(store.tunnelHealthConfig.controlIps, ['1.2.3.4']);
    });

    test('an all-unparseable list falls back, since it gates the check', () async {
      store = createStore();
      when(client.getAllValues())
          .thenAnswer((_) async => {'tunnelHealthConfig': '{"controlIps":["not-an-ip"]}'});
      await store.configFuture;
      expect(store.tunnelHealthConfig.controlIps, kDefaultControlIps);
    });

    test('malformed JSON yields the defaults rather than throwing', () async {
      store = createStore();
      when(client.getAllValues())
          .thenAnswer((_) async => {'tunnelHealthConfig': 'not json at all'});
      await store.configFuture;
      final config = store.tunnelHealthConfig;
      expect(config.enabled, isFalse);
      expect(config.minBackgroundSeconds, 300);
    });
  });

  group('RemoteConfigStore readers', () {
    final getters = <String, Object? Function(RemoteConfigStore)>{
      'isServiceAvailable': (s) => s.isServiceAvailable,
      'isServiceAvailableMessage': (s) => s.isServiceAvailableMessage,
      'hideDeleteAccount': (s) => s.hideDeleteAccount,
      'minAndroidBuildNumber': (s) => s.minAndroidBuildNumber,
      'minIosBuildNumber': (s) => s.minIosBuildNumber,
      'minMacosBuildNumber': (s) => s.minMacosBuildNumber,
      'hideMalwareBlocker': (s) => s.hideMalwareBlocker,
      'hideNotSafeContentBlocker': (s) => s.hideNotSafeContentBlocker,
      'malwareBlockerDnsAddress': (s) => s.malwareBlockerDnsAddress,
      'notSafeContentBlockerDnsAddress': (s) => s.notSafeContentBlockerDnsAddress,
      'mqttExperiment': (s) => s.mqttExperiment,
      'hideResetAppSetting': (s) => s.hideResetAppSetting,
      'browseUnauthenticated': (s) => s.browseUnauthenticated,
      'latestStableAppVersion': (s) => s.latestStableAppVersion,
      'useStoreVersionChecker': (s) => s.useStoreVersionChecker,
      'showUserIntents': (s) => s.showUserIntents,
      'recentLocationsLimit': (s) => s.recentLocationsLimit,
      'hideReedemCode': (s) => s.hideReedemCode,
      'canShowNoSubsOnboardingFlow': (s) => s.canShowNoSubsOnboardingFlow,
      'canShowSubscriptionOnboardingFlow': (s) => s.canShowSubscriptionOnboardingFlow,
    };

    for (final MapEntry(:key, value: read) in getters.entries) {
      test('$key reads a wrong-typed value as unset and logs it', () async {
        final unset = read(await storeWith({}));
        final rejected = read(
          await storeWith({
            key: ['wrong type'],
          }),
        );
        expect(rejected, unset);
        verify(logger.warning(argThat(contains(key)))).called(1);
      });
    }

    test('logs a rejected value once however often it is read', () async {
      final store = await storeWith({'showUserIntents': 'yes'});
      for (var i = 0; i < 3; i++) {
        expect(store.showUserIntents, isFalse);
      }
      verify(logger.warning(any)).called(1);
    });

    test('reads a blank JSON value as unset without logging', () async {
      final store = await storeWith({'countriesWithStates': '  '});
      expect(store.countriesWithStates, isEmpty);
      verifyNever(logger.warning(any));
    });
  });
}
