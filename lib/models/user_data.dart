// ignore_for_file: deprecated_member_use_from_same_package, deprecated_consistency

import 'package:flutter/widgets.dart';
import 'package:hive_ce/hive.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/extensions/extensions.dart';
import 'package:mysterium_vpn/models/models.dart';

part 'user_data.g.dart';

@HiveType(typeId: 1)
class UserData {
  UserData({
    required this.userId,
    // TODO(david): remove at a certain point
    required this.recentVPNLocations,
    this.emailCommunication = Approval.notSet,
    this.notifications = Approval.notSet,
    this.subscriptionPlan,
    this.refreshIPConnection = true,
    this.malwareContentBlocker = false,
    this.notSafeContentBlocker = false,
    this.vpnPrivacyPolicyConsent = false,
    this.subscriptionPurchaseId,
    this.shownBanners = const [],
    this.recentLocationCodes = const [],
    this.marketingConsentShown = false,
    this.protocolType = ProtocolType.wireguard,
    this.pushNotificationsPromptLastShownAt,
    this.appOpenCount = 0,
    this.noneSubsOnboardingCompleted = false,
    this.noneSubsOnboardingStep = 0,
    this.residentialEducationModalShown = false,
    this.residentialReminderShownAt,
    this.residentialConnectCount = 0,
    this.subscriptionOnboardingShown = false,
    this.favoriteIps = const [],
    this.splitTunnelEnabled = false,
    this.splitTunnelApps = const [],
    this.splitTunnelIncludes = false,
    this.splitTunnelIncludedApps = const [],
  });

  @HiveField(0)
  String userId;

  @Deprecated('Removed')
  @HiveField(1)
  Approval emailCommunication;

  @HiveField(2)
  @Deprecated('use recentLocations instead')
  @protected
  List<String> recentLocationCodes;

  @Deprecated('Removed')
  @HiveField(3)
  Approval notifications;

  @HiveField(4)
  String? subscriptionPlan;

  @Deprecated('Removed')
  @HiveField(5)
  String? subscriptionPurchaseId;

  @HiveField(7, defaultValue: true)
  bool refreshIPConnection;

  @HiveField(8, defaultValue: false)
  bool malwareContentBlocker;

  @HiveField(9, defaultValue: false)
  bool notSafeContentBlocker;

  @HiveField(10, defaultValue: false)
  bool vpnPrivacyPolicyConsent;

  @HiveField(11, defaultValue: <VPNLocation>[])
  @protected
  List<VPNLocation> recentVPNLocations;

  @HiveField(12, defaultValue: <BannerType>[])
  List<BannerType> shownBanners;

  @HiveField(13, defaultValue: false)
  bool marketingConsentShown;

  @HiveField(14, defaultValue: ProtocolType.wireguard)
  ProtocolType protocolType;

  @HiveField(15)
  DateTime? pushNotificationsPromptLastShownAt;

  @HiveField(16, defaultValue: 0)
  int appOpenCount;

  /// True once the user has finished onboarding (last-step "See Plans") or
  /// dismissed it (X button / system back). Force-quit mid-dialog leaves this
  /// false so onboarding re-surfaces on the next launch.
  @HiveField(17, defaultValue: false)
  bool noneSubsOnboardingCompleted;

  /// Index of the step the user was last viewing in the onboarding dialog.
  /// Used to resume from that step after an interruption. Reset is not
  /// needed once [noneSubsOnboardingCompleted] is true — onboarding won't open.
  @HiveField(18, defaultValue: 0)
  int noneSubsOnboardingStep;

  /// Whether the one-time residential-IP education modal has been shown.
  @HiveField(19, defaultValue: false)
  bool residentialEducationModalShown;

  /// When the last residential-IP education reminder/exposure happened.
  @HiveField(20)
  DateTime? residentialReminderShownAt;

  /// Number of qualifying residential connections (gates the education modal).
  @HiveField(21, defaultValue: 0)
  int residentialConnectCount;

  @HiveField(22, defaultValue: false)
  bool subscriptionOnboardingShown;

  @HiveField(23, defaultValue: <FavoriteIp>[])
  List<FavoriteIp> favoriteIps;

  @HiveField(24, defaultValue: false)
  bool splitTunnelEnabled;

  /// Apps picked to skip the VPN. Left out of [toString]: they are private.
  @HiveField(25, defaultValue: <String>[])
  List<String> splitTunnelApps;

  /// Whether [splitTunnelIncludedApps] counts instead of [splitTunnelApps].
  @HiveField(26, defaultValue: false)
  bool splitTunnelIncludes;

  /// Apps picked to be the only ones that use the VPN. Left out of [toString] too.
  @HiveField(27, defaultValue: <String>[])
  List<String> splitTunnelIncludedApps;

  set recentLocations(List<VPNLocation> locations) {
    recentVPNLocations = [
      ...locations,
      if (recentLocationCodes.isNotEmpty) ...recentLocationCodes.map(VPNLocation.fromCode),
    ].distinctBy((it) => (it.id, it.ipType)).toList();
    recentLocationCodes = [];
  }

  List<VPNLocation> get recentLocations => [
    ...recentLocationCodes.map(VPNLocation.fromCode),
    ...recentVPNLocations,
  ].distinctBy((it) => (it.id, it.ipType)).toList();

  @override
  String toString() =>
      '''
UserData : 
userId: $userId,
subscriptionPlan: $subscriptionPlan,
resetConnection: $refreshIPConnection
malwareBlocker: $malwareContentBlocker
notSafeContentBlocker: $notSafeContentBlocker,
recentVPNLocations: $recentVPNLocations,
shownBanners: $shownBanners
notSafeContentBlocker: $notSafeContentBlocker
vpnPrivacyPolicyConsent: $vpnPrivacyPolicyConsent
recentLocationCodes: $recentLocationCodes
marketingConsentShown: $marketingConsentShown
protocolType: $protocolType
pushNotificationsPromptLastShownAt: $pushNotificationsPromptLastShownAt
noneSubsOnboardingCompleted: $noneSubsOnboardingCompleted
noneSubsOnboardingStep: $noneSubsOnboardingStep
''';
}

@HiveType(typeId: 2)
enum Approval {
  @HiveField(0)
  approved,
  @HiveField(1)
  declined,
  @HiveField(2)
  notSet,
}
