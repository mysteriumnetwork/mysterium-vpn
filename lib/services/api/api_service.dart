import 'package:dio/dio.dart' show CancelToken;
import 'package:mysterium_vpn/models/models.dart';
import 'package:vpn_api/vpn_api.dart';

abstract class ApiService {
  Future<WireguardConnectResponse> fetchVpnConfig({required WireguardConnectRequest request});
  Future<void> udpBlockedCheck();
  Future<void> createMarketingContact({required String? country});
  Future<void> updateMarketingContact({required bool consent});
  Future<bool> getMarketingContactStatus();

  /// Cancels the request once [within] has passed.
  Future<void> disconnect({Duration? within});

  /// Whether this device's session still stands, and its current exit when that is known.
  Future<ConnectionInfoResponse> connectionInfo({CancelToken? cancelToken});
  Future<Set<UserIntent>> fetchUserIntents();
  Future<OpenVpnConnectResponse> fetchOpenVpnConfig({required OpenVpnConnectRequest request});
  Future<VlessConnectResponse> fetchVlessConfig({required VlessConnectRequest request});
}
