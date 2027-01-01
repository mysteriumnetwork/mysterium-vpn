// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a ja locale. All the
// messages from the main program should be duplicated here with the same
// function name.

// Ignore issues from commonly used lints in this file.
// ignore_for_file:unnecessary_brace_in_string_interps, unnecessary_new
// ignore_for_file:prefer_single_quotes,comment_references, directives_ordering
// ignore_for_file:annotate_overrides,prefer_generic_function_type_aliases
// ignore_for_file:unused_import, file_names, avoid_escaping_inner_quotes
// ignore_for_file:unnecessary_string_interpolations, unnecessary_string_escapes

import 'package:intl/intl.dart';
import 'package:intl/message_lookup_by_library.dart';

final messages = new MessageLookup();

typedef String MessageIfAbsent(String messageStr, List<dynamic> args);

class MessageLookup extends MessageLookupByLibrary {
  String get localeName => 'ja';

  static String m0(date) => "${date} まで利用可能";

  static String m1(store) => "${store} で支払い済みの有効なサブスクリプションがすでにあります。${store} で管理してください。";

  static String m2(amount, period) => "${amount} /${period}";

  static String m3(amount, period) => "${amount}/月 — ${period}請求";

  static String m4(duration) => "+${duration}";

  static String m5(count) => "${Intl.plural(count, zero: 'ボーナス${count}日', other: 'ボーナス${count}日')}";

  static String m6(duration, interval) =>
      "最初のご契約期間には${duration}が含まれます。その後は${interval}ごとに通常価格で更新されます。";

  static String m7(duration) => "最初のご契約期間には${duration}が含まれます。その後は通常価格で更新されます。";

  static String m8(duration) => "ご契約期間には${duration}が含まれます。";

  static String m9(count) =>
      "${Intl.plural(count, zero: 'ボーナス${count}か月', other: 'ボーナス${count}か月')}";

  static String m10(count) =>
      "${Intl.plural(count, zero: 'ボーナス${count}週間', other: 'ボーナス${count}週間')}";

  static String m11(count) =>
      "${Intl.plural(count, zero: 'ボーナス${count}年', other: 'ボーナス${count}年')}";

  static String m12(count) => "${Intl.plural(count, zero: '${count}か月', other: '${count}か月')}";

  static String m13(location) => "${location} に接続する";

  static String m14(couponCode) => "${couponCode} をクリップボードにコピーしました";

  static String m15(version) => "${version} は最新です";

  static String m16(version) => "${version} がインストールされています。新しいバージョンがあります";

  static String m17(ms) => "${ms} ms";

  static String m18(email) => "${email} にメールを送信しました";

  static String m19(email) => "「${email}」で有料サブスクリプションをすでにお持ちの可能性があります";

  static String m20(count, price) =>
      "${Intl.plural(count, zero: '${price}でプランを${count}日間延長', other: '${price}でプランを${count}日間延長')}";

  static String m21(errorCode) => "接続に失敗しました。もう一度お試しください [エラー: ${errorCode}]";

  static String m22(plan) => "${plan} を入手";

  static String m23(plan) => "${plan} プランを入手";

  static String m24(count) => "IP プール: ${count}";

  static String m25(location) => "${location} では代替の IP がありません。次回別の IP を取得するには、別の国または都市を選んでください。";

  static String m26(location) => "${location} では代替の IP がありません。次回別の IP を取得するには、別の国を選んでください。";

  static String m27(time) => "IP 更新の上限に達しました。${time} 後に新しい IP を再度リクエストできます。";

  static String m28(count) => "${Intl.plural(count, zero: '${count} 都市', other: '${count} 都市')}";

  static String m29(count) => "${Intl.plural(count, zero: '${count} IP', other: '${count} IP')}";

  static String m30(count) => "${Intl.plural(count, zero: '${count} 州', other: '${count} 州')}";

  static String m31(location) => "${location} は利用できません";

  static String m32(location) => "${location} を更新できませんでした";

  static String m33(location) => "${location} を更新しました";

  static String m34(date) => "次回の請求: ${date}";

  static String m35(count) =>
      "${Intl.plural(count, zero: '${count}か月一時停止', other: '${count}か月一時停止')}";

  static String m36(date) => "${date} まで一時停止中";

  static String m37(time) => "${time} 後に更新可能";

  static String m38(location) => "${location} を更新";

  static String m39(date) => "${date} に更新";

  static String m40(date) => "${date} に再開";

  static String m41(count) => "${Intl.plural(count, zero: '再送信', other: '再送信 (${count})')}";

  static String m42(percent) => "${percent}% お得";

  static String m43(percent, planId) => "${planId} プランで ${percent}% お得";

  static String m44(plan) => "${plan} にアップグレード";

  static String m45(plan) => "${plan} プランにアップグレード";

  static String m46(location) => "${location} に切り替える";

  static String m47(word) => "${word} を入力";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "LoggingYouIn": MessageLookupByLibrary.simpleMessage("ログイン中…"),
    "acceptOfferBtn": MessageLookupByLibrary.simpleMessage("オファーを受け取る"),
    "accessAvailableUntilLbl": MessageLookupByLibrary.simpleMessage("利用可能期限:"),
    "accessBlockedSitesReason": MessageLookupByLibrary.simpleMessage("ブロックされたサイトにアクセスできません"),
    "accessUntil": m0,
    "account": MessageLookupByLibrary.simpleMessage("アカウント"),
    "accountSuccessfullyDeleted": MessageLookupByLibrary.simpleMessage("アカウントを削除しました"),
    "activeSubsPaidVia": m1,
    "allLocations": MessageLookupByLibrary.simpleMessage("すべてのロケーション"),
    "allowBtn": MessageLookupByLibrary.simpleMessage("許可"),
    "allowNotificationsBtn": MessageLookupByLibrary.simpleMessage("通知を許可"),
    "allowPushNotificationsBtn": MessageLookupByLibrary.simpleMessage("通知を許可"),
    "and": MessageLookupByLibrary.simpleMessage(" と "),
    "appUpdateAvailableDesc": MessageLookupByLibrary.simpleMessage(
      "新しいアプリバージョンが登場しました。最新の機能と改善のために今すぐアップデートしましょう。",
    ),
    "appUpdateAvailableSetting": MessageLookupByLibrary.simpleMessage("アプリのアップデートがあります"),
    "appUpdateAvailableTitle": MessageLookupByLibrary.simpleMessage("アプリのアップデートがあります"),
    "appearanceSettingLbl": MessageLookupByLibrary.simpleMessage("外観"),
    "ar": MessageLookupByLibrary.simpleMessage("アラビア語"),
    "austria": MessageLookupByLibrary.simpleMessage("オーストリア"),
    "authenticationFailed": MessageLookupByLibrary.simpleMessage("サインインできませんでした。もう一度お試しください。"),
    "back": MessageLookupByLibrary.simpleMessage("戻る"),
    "backToSettingsLbl": MessageLookupByLibrary.simpleMessage("設定に戻る"),
    "berlinLbl": MessageLookupByLibrary.simpleMessage("ベルリン（ドイツ） 🇩🇪"),
    "billedInTotal": m2,
    "billedPerMonth": m3,
    "blockerSettingLbl": MessageLookupByLibrary.simpleMessage("ブロッカー"),
    "bonusDurationBadge": m4,
    "bonusDurationDays": m5,
    "bonusDurationExplanation": m6,
    "bonusDurationExplanationNoInterval": m7,
    "bonusDurationExplanationNoRenewal": m8,
    "bonusDurationMonths": m9,
    "bonusDurationWeeks": m10,
    "bonusDurationYears": m11,
    "bonusRenewalInterval": m12,
    "buttonUpdateApp": MessageLookupByLibrary.simpleMessage("今すぐアップデート"),
    "bypassRestrictionsReason": MessageLookupByLibrary.simpleMessage("制限を回避"),
    "cancelBtn": MessageLookupByLibrary.simpleMessage("キャンセル"),
    "cancelDisconnects": MessageLookupByLibrary.simpleMessage("切断"),
    "cancelDowntimes": MessageLookupByLibrary.simpleMessage("ダウンタイム"),
    "cancelError7040": MessageLookupByLibrary.simpleMessage("エラー 7040"),
    "cancelLatency": MessageLookupByLibrary.simpleMessage("遅延"),
    "cancelMissingFeatures": MessageLookupByLibrary.simpleMessage("不足している機能"),
    "cancelSpeed": MessageLookupByLibrary.simpleMessage("速度"),
    "cancelSubscriptionPromptDesc": MessageLookupByLibrary.simpleMessage("サブスクリプションを解約しますか？"),
    "cancelSubscriptionTitle": MessageLookupByLibrary.simpleMessage("サブスクリプションを解約"),
    "cancelSubscriptionWarningDesc": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションは解約されます。アクセス終了まで Mysterium VPN を引き続き利用できます。",
    ),
    "cancelSurveyTellUsMoreHint": MessageLookupByLibrary.simpleMessage("詳しく教えて（任意）"),
    "cancelSurveyTitle": MessageLookupByLibrary.simpleMessage("キャンセルの理由"),
    "cancelTooExpensive": MessageLookupByLibrary.simpleMessage("高すぎる"),
    "cancelUnableToAccessBlockedSites": MessageLookupByLibrary.simpleMessage("ブロックされたサイトにアクセスできない"),
    "cancelUsabilityIssues": MessageLookupByLibrary.simpleMessage("使いやすさの問題"),
    "cancelYourSubsMess": MessageLookupByLibrary.simpleMessage(
      "アカウントを削除する前に、App Store のサブスクリプションをキャンセルしてください。",
    ),
    "cancellationDateLbl": MessageLookupByLibrary.simpleMessage("解約日:"),
    "cancelled": MessageLookupByLibrary.simpleMessage("キャンセル済み"),
    "changeIpOnReconnect": MessageLookupByLibrary.simpleMessage("再接続時に IP を変更"),
    "changeIpOnReconnectDesc": MessageLookupByLibrary.simpleMessage("接続するたびに別の IP を使用します"),
    "checkSubsStatusFailedDesc": MessageLookupByLibrary.simpleMessage("プラン情報を取得できませんでした。"),
    "checkSubsStatusFailedTitle": MessageLookupByLibrary.simpleMessage("プラン情報を取得できません"),
    "checkSubsStatusTitle": MessageLookupByLibrary.simpleMessage("プラン情報を取得中…"),
    "checkYourEmail": MessageLookupByLibrary.simpleMessage("メールをご確認ください"),
    "cityIpsNotAvailableOnPlan": MessageLookupByLibrary.simpleMessage(
      "都市単位の IP は現在のプランではご利用いただけません。",
    ),
    "clearSearchBtn": MessageLookupByLibrary.simpleMessage("検索をクリア"),
    "closeBtn": MessageLookupByLibrary.simpleMessage("閉じる"),
    "communicationLbl": MessageLookupByLibrary.simpleMessage("お知らせ"),
    "communicationLblDesktop": MessageLookupByLibrary.simpleMessage("お知らせ"),
    "completeBtn": MessageLookupByLibrary.simpleMessage("完了"),
    "confirm": MessageLookupByLibrary.simpleMessage("確認"),
    "connect": MessageLookupByLibrary.simpleMessage("接続"),
    "connectBestServer": MessageLookupByLibrary.simpleMessage("最適なサーバー"),
    "connectToLocationBtn": m13,
    "connected": MessageLookupByLibrary.simpleMessage("接続済み"),
    "connectedSince": MessageLookupByLibrary.simpleMessage("接続時間"),
    "connecting": MessageLookupByLibrary.simpleMessage("接続中…"),
    "connectingToPaymentProcesor": MessageLookupByLibrary.simpleMessage("決済プロセッサに接続中…"),
    "connection": MessageLookupByLibrary.simpleMessage("接続"),
    "connectionDetails": MessageLookupByLibrary.simpleMessage("接続の詳細"),
    "connectionSettingLbl": MessageLookupByLibrary.simpleMessage("接続と保護"),
    "connectionTimeout": MessageLookupByLibrary.simpleMessage(
      "接続がタイムアウトしました。後でもう一度お試しください。問題が続く場合はサポートチームにお問い合わせください",
    ),
    "consistentSpeedReason": MessageLookupByLibrary.simpleMessage("安定した速度"),
    "consumeLink": MessageLookupByLibrary.simpleMessage(
      "リクエストしたデバイスでのみ動作します。続行するには、メール内のリンクをクリックしてください。",
    ),
    "continueBtn": MessageLookupByLibrary.simpleMessage("続行"),
    "continueCancellationOnWebDesc": MessageLookupByLibrary.simpleMessage(
      "解約を完了するため、Mysterium VPN のウェブサイトに移動します。",
    ),
    "continueCancellationOnWebTitle": MessageLookupByLibrary.simpleMessage("ウェブで解約を続ける"),
    "continueToCancelBtn": MessageLookupByLibrary.simpleMessage("解約を続ける"),
    "continueToWebBtn": MessageLookupByLibrary.simpleMessage("ウェブサイトへ"),
    "continueWithApple": MessageLookupByLibrary.simpleMessage("Apple で続行"),
    "continueWithEmail": MessageLookupByLibrary.simpleMessage("メールで続行"),
    "continueWithGoogle": MessageLookupByLibrary.simpleMessage("Google で続行"),
    "copyLink": MessageLookupByLibrary.simpleMessage("リンクをコピーしてブラウザに貼り付けてください"),
    "couponCodeCopied": m14,
    "dark": MessageLookupByLibrary.simpleMessage("ダーク"),
    "dataCentreComparisonCardItem1": MessageLookupByLibrary.simpleMessage("検出されやすい"),
    "dataCentreComparisonCardItem2": MessageLookupByLibrary.simpleMessage("サイトでブロックされがち"),
    "dataCentreComparisonCardItem3": MessageLookupByLibrary.simpleMessage("プライバシーが低い"),
    "dataCentreComparisonCardLbl": MessageLookupByLibrary.simpleMessage("データセンター IP"),
    "dataCentreComparisonCardTitle": MessageLookupByLibrary.simpleMessage("多くの VPN"),
    "datacenterIpBadge": MessageLookupByLibrary.simpleMessage("データセンター IP"),
    "de": MessageLookupByLibrary.simpleMessage("ドイツ語"),
    "deleteAccount": MessageLookupByLibrary.simpleMessage("アカウントを削除"),
    "deleteAccountQuestion": MessageLookupByLibrary.simpleMessage("アカウントを削除しますか？"),
    "deleteBtn": MessageLookupByLibrary.simpleMessage("削除"),
    "deviceLimitReachedDesc": MessageLookupByLibrary.simpleMessage(
      "接続できるデバイスの上限に達しました。新しいデバイスを追加するには、アカウントから既存のデバイスを削除してください。",
    ),
    "deviceLimitReachedOpenDashboard": MessageLookupByLibrary.simpleMessage("ダッシュボードを開く"),
    "deviceLimitReachedTitle": MessageLookupByLibrary.simpleMessage("デバイスの上限に達しました"),
    "diagnosticsAllGood": MessageLookupByLibrary.simpleMessage("すべて正常です"),
    "diagnosticsAllowed": MessageLookupByLibrary.simpleMessage("許可済み"),
    "diagnosticsApi": MessageLookupByLibrary.simpleMessage("Mysterium VPN サービス"),
    "diagnosticsApiError": MessageLookupByLibrary.simpleMessage("エラーが返されました。時間をおいてお試しください。"),
    "diagnosticsApiUnreachable": MessageLookupByLibrary.simpleMessage(
      "接続できません。時間をおくか、別のネットワークでお試しください。",
    ),
    "diagnosticsAppSection": MessageLookupByLibrary.simpleMessage("アプリとアカウント"),
    "diagnosticsAppVersion": MessageLookupByLibrary.simpleMessage("アプリのバージョン"),
    "diagnosticsAppVersionLatest": m15,
    "diagnosticsAppVersionOutdated": m16,
    "diagnosticsClock": MessageLookupByLibrary.simpleMessage("日付と時刻"),
    "diagnosticsClockRight": MessageLookupByLibrary.simpleMessage("正確です"),
    "diagnosticsClockWrong": MessageLookupByLibrary.simpleMessage(
      "端末の時計がずれています。日付と時刻の自動設定をオンにしてください。",
    ),
    "diagnosticsContactSupportBtn": MessageLookupByLibrary.simpleMessage("サポートに問い合わせる"),
    "diagnosticsCopyReportBtn": MessageLookupByLibrary.simpleMessage("レポートをコピー"),
    "diagnosticsDns": MessageLookupByLibrary.simpleMessage("ドメイン検索 (DNS)"),
    "diagnosticsDnsDown": MessageLookupByLibrary.simpleMessage(
      "アドレスが見つかりません。別のネットワークか DNS サーバーをお試しください。",
    ),
    "diagnosticsInternet": MessageLookupByLibrary.simpleMessage("インターネット接続"),
    "diagnosticsInternetDown": MessageLookupByLibrary.simpleMessage(
      "接続がありません。Wi-Fi またはモバイルデータを確認してください。",
    ),
    "diagnosticsIssuesFound": MessageLookupByLibrary.simpleMessage("確認が必要な項目があります"),
    "diagnosticsLatency": m17,
    "diagnosticsLbl": MessageLookupByLibrary.simpleMessage("診断"),
    "diagnosticsLiveUpdates": MessageLookupByLibrary.simpleMessage("リアルタイム更新"),
    "diagnosticsLiveUpdatesDown": MessageLookupByLibrary.simpleMessage(
      "未接続です。アプリは使えますが、変更の反映が遅れることがあります。",
    ),
    "diagnosticsNetworkSection": MessageLookupByLibrary.simpleMessage("ネットワーク"),
    "diagnosticsNotChecked": MessageLookupByLibrary.simpleMessage("確認できませんでした"),
    "diagnosticsNotificationsOff": MessageLookupByLibrary.simpleMessage("システム設定でオフになっています"),
    "diagnosticsOtherVpn": MessageLookupByLibrary.simpleMessage("他の VPN アプリ"),
    "diagnosticsOtherVpnOn": MessageLookupByLibrary.simpleMessage(
      "別の VPN がオンになっているようです。接続する前にオフにしてください。",
    ),
    "diagnosticsReportCopied": MessageLookupByLibrary.simpleMessage(
      "レポートをコピーしました。サポートへのメッセージに貼り付けてください。",
    ),
    "diagnosticsReportNote": MessageLookupByLibrary.simpleMessage("レポートに IP アドレスとメールアドレスは含まれません。"),
    "diagnosticsRunAgainBtn": MessageLookupByLibrary.simpleMessage("再確認"),
    "diagnosticsRunning": MessageLookupByLibrary.simpleMessage("確認中…"),
    "diagnosticsSignedIn": MessageLookupByLibrary.simpleMessage("ログイン済み"),
    "diagnosticsSignedOut": MessageLookupByLibrary.simpleMessage("ログインしていません"),
    "diagnosticsSubscriptionActive": MessageLookupByLibrary.simpleMessage("有効"),
    "diagnosticsTunnel": MessageLookupByLibrary.simpleMessage("VPN 接続"),
    "diagnosticsTunnelBypassed": MessageLookupByLibrary.simpleMessage(
      "一部の通信が VPN を通っていない可能性があります。切断してから再接続してください。",
    ),
    "diagnosticsTunnelNoTraffic": MessageLookupByLibrary.simpleMessage(
      "接続済みですが、通信できていません。IP を更新するか、別のロケーションを選んでください。",
    ),
    "diagnosticsTunnelOff": MessageLookupByLibrary.simpleMessage("未接続"),
    "diagnosticsUdp": MessageLookupByLibrary.simpleMessage("UDP 通信"),
    "diagnosticsUdpBlocked": MessageLookupByLibrary.simpleMessage(
      "UDP で応答がありません。WireGuard には UDP が必要です。別のプロトコルかネットワークをお試しください。",
    ),
    "diagnosticsUdpBlockedUnused": MessageLookupByLibrary.simpleMessage(
      "UDP で応答がありません。現在のプロトコルは UDP なしで動作します。",
    ),
    "diagnosticsVpnPermission": MessageLookupByLibrary.simpleMessage("VPN の許可"),
    "diagnosticsVpnPermissionMissing": MessageLookupByLibrary.simpleMessage(
      "許可がありません。「接続」を押して、システムの確認を許可してください。",
    ),
    "diagnosticsVpnSection": MessageLookupByLibrary.simpleMessage("VPN"),
    "diagnosticsWorking": MessageLookupByLibrary.simpleMessage("正常"),
    "disconnect": MessageLookupByLibrary.simpleMessage("切断"),
    "disconnected": MessageLookupByLibrary.simpleMessage("切断済み"),
    "disconnecting": MessageLookupByLibrary.simpleMessage("切断中…"),
    "discountedPriceLabel": MessageLookupByLibrary.simpleMessage("特価"),
    "dismissNewIpPreview": MessageLookupByLibrary.simpleMessage("新しい IP のプレビューを閉じる"),
    "dns": MessageLookupByLibrary.simpleMessage("DNS 保護"),
    "dnsDesc": MessageLookupByLibrary.simpleMessage("DNS リークを防止します"),
    "doneBtn": MessageLookupByLibrary.simpleMessage("完了"),
    "duration": MessageLookupByLibrary.simpleMessage("期間"),
    "email": MessageLookupByLibrary.simpleMessage("メールアドレス"),
    "emailIsNotValid": MessageLookupByLibrary.simpleMessage("メールアドレスが無効です"),
    "emailIsRequired": MessageLookupByLibrary.simpleMessage("メールアドレスは必須です"),
    "emailNotificationsSetting": MessageLookupByLibrary.simpleMessage("メール通知"),
    "emailSentTo": m18,
    "en": MessageLookupByLibrary.simpleMessage("英語"),
    "es": MessageLookupByLibrary.simpleMessage("スペイン語"),
    "existingSubscriptionDesc": m19,
    "existingSubscriptionTitle": MessageLookupByLibrary.simpleMessage("ログアウトしてメールで試すか、この警告を無視できます"),
    "extendPlanOffer": m20,
    "failedToConnectError": m21,
    "failedToSubmitFeedback": MessageLookupByLibrary.simpleMessage(
      "フィードバックの送信に失敗しました。もう一度お試しください。",
    ),
    "failedToSubscribe": MessageLookupByLibrary.simpleMessage("サブスクリプションで問題が発生しました。もう一度お試しください。"),
    "failedToVerifySubs": MessageLookupByLibrary.simpleMessage(
      "前回のサブスクリプション購入を確認できませんでした。下のボタンを押して再試行してください。",
    ),
    "favoriteIpAddAction": MessageLookupByLibrary.simpleMessage("お気に入り IP に追加"),
    "favoriteIpAddedToast": MessageLookupByLibrary.simpleMessage("IP をお気に入りに追加しました"),
    "favoriteIpLimitReached": MessageLookupByLibrary.simpleMessage(
      "お気に入り IP の上限に達しました。新しく保存するには IP を削除してください。",
    ),
    "favoriteIpRemoveAction": MessageLookupByLibrary.simpleMessage("お気に入り IP から削除"),
    "favoriteIpRemovedToast": MessageLookupByLibrary.simpleMessage("IP をお気に入りから削除しました"),
    "favoriteIpUnavailableError": MessageLookupByLibrary.simpleMessage("このお気に入りの IP は利用できなくなりました。"),
    "favoriteIpsDisclaimer": MessageLookupByLibrary.simpleMessage(
      "保存した IP の利用可否は時間とともに変わることがあります。お気に入りの IP が利用できなくなったため、最も近い利用可能なロケーションに接続しました。",
    ),
    "favoriteIpsEmptyBody": MessageLookupByLibrary.simpleMessage(
      "接続して接続カードのハートをタップすると、IP を保存してすぐに使えます。",
    ),
    "favoriteIpsEmptyTitle": MessageLookupByLibrary.simpleMessage("お気に入り IP がありません"),
    "favoriteIpsLabel": MessageLookupByLibrary.simpleMessage("お気に入り IP"),
    "favoriteIpsLockedBody": MessageLookupByLibrary.simpleMessage(
      "Plus または Pro にアップグレードすると、使いやすい IP を保存して、必要なときにすぐ利用できます。",
    ),
    "favoriteIpsLockedTitle": MessageLookupByLibrary.simpleMessage("お気に入り IP を保存"),
    "favoriteIpsNotAvailableOnPlan": MessageLookupByLibrary.simpleMessage(
      "保存した IP は現在のプランではご利用いただけません。",
    ),
    "favoriteIpsTab": MessageLookupByLibrary.simpleMessage("お気に入り"),
    "favoriteIpsUnavailableHeading": MessageLookupByLibrary.simpleMessage("利用できない IP"),
    "favoriteIpsUpgradePlan": MessageLookupByLibrary.simpleMessage("プランをアップグレード"),
    "featureToggleMinVersionNotSatisfied": MessageLookupByLibrary.simpleMessage(
      "アプリのバージョンが古くなっています。引き続き使用するにはアプリをアップデートしてください。",
    ),
    "formValidationError": MessageLookupByLibrary.simpleMessage(
      "フォームのデータが無効です。項目を確認してもう一度お試しください。",
    ),
    "fr": MessageLookupByLibrary.simpleMessage("フランス語"),
    "france": MessageLookupByLibrary.simpleMessage("フランス"),
    "frequentDisconnectsReason": MessageLookupByLibrary.simpleMessage("頻繁な切断"),
    "fullPriceLabel": MessageLookupByLibrary.simpleMessage("通常価格:"),
    "germany": MessageLookupByLibrary.simpleMessage("ドイツ"),
    "getAPlanBtn": MessageLookupByLibrary.simpleMessage("プランを入手"),
    "getNewIPAddress": MessageLookupByLibrary.simpleMessage("更新時に新しい IP アドレスを取得"),
    "getSubscriptionModalDesc": MessageLookupByLibrary.simpleMessage(
      "接続を保護し、すぐにプライベートな閲覧をお楽しみください",
    ),
    "getSubscriptionModalTitle": m22,
    "getSubscriptionPlanBtn": m23,
    "gettingIPAddress": MessageLookupByLibrary.simpleMessage("IP アドレスを取得中…"),
    "goBackButton": MessageLookupByLibrary.simpleMessage("戻る"),
    "goToLoginBtn": MessageLookupByLibrary.simpleMessage("ログインへ"),
    "hapticFeedbackSettingDesc": MessageLookupByLibrary.simpleMessage("接続、切断、選択時に振動します"),
    "hapticFeedbackSettingLbl": MessageLookupByLibrary.simpleMessage("触覚フィードバック"),
    "helpSupportLbl": MessageLookupByLibrary.simpleMessage("ヘルプとサポート"),
    "hi": MessageLookupByLibrary.simpleMessage("ヒンディー語"),
    "hiddenLbl": MessageLookupByLibrary.simpleMessage("非表示"),
    "highLatencyReason": MessageLookupByLibrary.simpleMessage("高遅延"),
    "highSpeed": MessageLookupByLibrary.simpleMessage("データセンター"),
    "homeLbl": MessageLookupByLibrary.simpleMessage("ホーム"),
    "id": MessageLookupByLibrary.simpleMessage("インドネシア語"),
    "incorrectLocationReason": MessageLookupByLibrary.simpleMessage("ロケーションが正しくない"),
    "incorrectMagicLink": MessageLookupByLibrary.simpleMessage("マジックリンクが正しくありません。もう一度お試しください。"),
    "ipAddressLbl": MessageLookupByLibrary.simpleMessage("IP アドレス"),
    "ipDetails": MessageLookupByLibrary.simpleMessage("IP の詳細"),
    "ipPool": MessageLookupByLibrary.simpleMessage("IP プール"),
    "ipPoolLabel": m24,
    "ipRefreshExhaustedCity": m25,
    "ipRefreshExhaustedCountry": m26,
    "ipRefreshLimitReached": m27,
    "ipType": MessageLookupByLibrary.simpleMessage("IP タイプ"),
    "ipTypeDataCenter": MessageLookupByLibrary.simpleMessage("データセンター IP"),
    "ipTypeDataCenterDisclaimer": MessageLookupByLibrary.simpleMessage(
      "速度とパフォーマンスに最適化されたデータセンター IP。",
    ),
    "ipTypeDataCenterTab": MessageLookupByLibrary.simpleMessage("データセンター"),
    "ipTypeResidential": MessageLookupByLibrary.simpleMessage("レジデンシャル IP"),
    "ipTypeResidentialDisclaimer": MessageLookupByLibrary.simpleMessage(
      "実際の家庭から提供。ほぼ検出不可能ですが安定性は低めです。",
    ),
    "ipTypeResidentialTab": MessageLookupByLibrary.simpleMessage("レジデンシャル"),
    "ipTypeResidentialTooltipBody": MessageLookupByLibrary.simpleMessage(
      "レジデンシャル IP は実際の家庭用デバイスから提供されるため、利用可否は時間とともに変わることがあります。\n\nノードがオフラインになると、アプリは最寄りの利用可能な レジデンシャル IP に再接続します。",
    ),
    "ipTypeResidentialTooltipTitle": MessageLookupByLibrary.simpleMessage("IP はなぜ変わるのですか？"),
    "it": MessageLookupByLibrary.simpleMessage("イタリア語"),
    "italy": MessageLookupByLibrary.simpleMessage("イタリア"),
    "ja": MessageLookupByLibrary.simpleMessage("日本語"),
    "keepSubscriptionBtn": MessageLookupByLibrary.simpleMessage("解約しない"),
    "killSwitch": MessageLookupByLibrary.simpleMessage("Kill switch"),
    "killSwitchDesc": MessageLookupByLibrary.simpleMessage("VPN 接続が切断されるとインターネット通信を遮断します"),
    "languageSettingLbl": MessageLookupByLibrary.simpleMessage("言語"),
    "light": MessageLookupByLibrary.simpleMessage("ライト"),
    "linkCopied": MessageLookupByLibrary.simpleMessage("リンクをクリップボードにコピーしました"),
    "linkExpires": MessageLookupByLibrary.simpleMessage("このリンクは 30 分で期限切れになり、1 回だけ使用できます。"),
    "location": MessageLookupByLibrary.simpleMessage("ロケーション"),
    "locationItemCityCount": m28,
    "locationItemNodeCount": m29,
    "locationItemStatesCount": m30,
    "locationLbl": MessageLookupByLibrary.simpleMessage("ロケーション"),
    "locationUnavailableAction": MessageLookupByLibrary.simpleMessage("最寄りの IP に接続"),
    "locationUnavailableSubtitle": MessageLookupByLibrary.simpleMessage(
      "最寄りの IP に接続するか、手動で選択してください",
    ),
    "locationUnavailableTitle": m31,
    "locationsUpdateFailed": m32,
    "locationsUpdated": m33,
    "loginSessionExpired": MessageLookupByLibrary.simpleMessage("セッションの有効期限が切れました。もう一度ログインしてください。"),
    "loginSignupLabel": MessageLookupByLibrary.simpleMessage("ログインまたは新規登録"),
    "logout": MessageLookupByLibrary.simpleMessage("ログアウト"),
    "logoutConfirmationDesc": MessageLookupByLibrary.simpleMessage("ログアウトしようとしています。よろしいですか？"),
    "logoutConfirmationTitle": MessageLookupByLibrary.simpleMessage("ログアウト"),
    "logoutVPNConnectedDesc": MessageLookupByLibrary.simpleMessage(
      "VPN はオンです。ログアウトを続けると VPN サーバーから切断されます。",
    ),
    "lowLatencyReason": MessageLookupByLibrary.simpleMessage("低遅延"),
    "madridLbl": MessageLookupByLibrary.simpleMessage("マドリード（スペイン） 🇪🇸"),
    "malwareLbl": MessageLookupByLibrary.simpleMessage("マルウェア"),
    "manageFavoriteIpsBtn": MessageLookupByLibrary.simpleMessage("管理"),
    "manageOnWebBtn": MessageLookupByLibrary.simpleMessage("ウェブで管理"),
    "marketingConsentPopupDesc": MessageLookupByLibrary.simpleMessage(
      "Mysterium Network からのメール更新、プライバシーのヒント、特別オファーを受け取りますか？",
    ),
    "marketingConsentPopupTitle": MessageLookupByLibrary.simpleMessage("メールで最新情報を受け取る"),
    "month": MessageLookupByLibrary.simpleMessage("月"),
    "monthly": MessageLookupByLibrary.simpleMessage("毎月"),
    "myIp": MessageLookupByLibrary.simpleMessage("自分の IP"),
    "navLocations": MessageLookupByLibrary.simpleMessage("ロケーション"),
    "navMap": MessageLookupByLibrary.simpleMessage("地図"),
    "navProducts": MessageLookupByLibrary.simpleMessage("製品"),
    "nextBilling": m34,
    "nextBillingDateLbl": MessageLookupByLibrary.simpleMessage("次回請求日:"),
    "no": MessageLookupByLibrary.simpleMessage("いいえ"),
    "noActiveSubsDesc": MessageLookupByLibrary.simpleMessage("有効なサブスクリプションがありません"),
    "noEmailApp": MessageLookupByLibrary.simpleMessage("デバイスにメールアプリがありません。"),
    "noLocationsFound": MessageLookupByLibrary.simpleMessage("ロケーションが見つかりません"),
    "noServersAvailable": MessageLookupByLibrary.simpleMessage("利用可能なサーバーがありません"),
    "noServersAvailableSub": MessageLookupByLibrary.simpleMessage(
      "接続に問題が発生しており、利用可能なサーバーがありません。後でお試しください。",
    ),
    "noSubscriptionAction": MessageLookupByLibrary.simpleMessage("プランを入手"),
    "noSubscriptionTitle": MessageLookupByLibrary.simpleMessage("有効なプランがありません"),
    "noneLbl": MessageLookupByLibrary.simpleMessage("なし"),
    "notAvailableMsg": MessageLookupByLibrary.simpleMessage("利用できません"),
    "notNowBtn": MessageLookupByLibrary.simpleMessage("今はしない"),
    "notReadyToCancelTitle": MessageLookupByLibrary.simpleMessage("まだ解約したくない？"),
    "nsfwLbl": MessageLookupByLibrary.simpleMessage("NSFW とマルウェア"),
    "onboardingStep1Desc": MessageLookupByLibrary.simpleMessage(
      "あなたの IP と位置情報は、ウェブサイト、トラッカー、公共 Wi-Fi ネットワークから見えています。",
    ),
    "onboardingStep1Title": MessageLookupByLibrary.simpleMessage("あなたの接続は露出しています"),
    "onboardingStep2Desc": MessageLookupByLibrary.simpleMessage(
      "Mysterium VPN は IP、ISP、位置情報を隠し、本当のプライバシーで閲覧できるようにします。",
    ),
    "onboardingStep2Title": MessageLookupByLibrary.simpleMessage("ワンタップで本当の身元を隠す"),
    "onboardingStep3Desc": MessageLookupByLibrary.simpleMessage(
      "レジデンシャル IP なら、接続が自然に見え、一般的な VPN トラフィックのようには見えません。",
    ),
    "onboardingStep3Title": MessageLookupByLibrary.simpleMessage("すべての VPN が同じではありません"),
    "openEmailApp": MessageLookupByLibrary.simpleMessage("メールアプリを開く"),
    "openSystemSettingsBtn": MessageLookupByLibrary.simpleMessage("システム設定を開く"),
    "optional": MessageLookupByLibrary.simpleMessage("任意"),
    "or": MessageLookupByLibrary.simpleMessage("または"),
    "orSelectCountryManually": MessageLookupByLibrary.simpleMessage(
      "最適なサーバーに接続します。または国を手動で選択できます。",
    ),
    "otherReason": MessageLookupByLibrary.simpleMessage("その他…"),
    "pauseDurationRequiredError": MessageLookupByLibrary.simpleMessage("一時停止の期間を選択"),
    "pauseForMonths": m35,
    "pauseSubscriptionBtn": MessageLookupByLibrary.simpleMessage("一時停止する"),
    "pauseSubscriptionFailed": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションを一時停止できませんでした。もう一度お試しください。",
    ),
    "pauseSubscriptionInfoDesc": MessageLookupByLibrary.simpleMessage("プランは請求サイクルごとに1回まで一時停止できます。"),
    "paused": MessageLookupByLibrary.simpleMessage("一時停止中"),
    "pausedUntil": m36,
    "pendingTransactionMessage": MessageLookupByLibrary.simpleMessage(
      "進行中の決済がすでにあります。新しい決済を開始する前に完了してください。",
    ),
    "perMonth": MessageLookupByLibrary.simpleMessage("月"),
    "pl": MessageLookupByLibrary.simpleMessage("ポーランド語"),
    "planAlreadyPurchasedMsg": MessageLookupByLibrary.simpleMessage("準備完了です。このプランはすでに有効になっています。"),
    "plan_2_years": MessageLookupByLibrary.simpleMessage("2 年プラン"),
    "plan_2_years_basic": MessageLookupByLibrary.simpleMessage("Basic 2 年"),
    "plan_2_years_plus": MessageLookupByLibrary.simpleMessage("Plus 2 年"),
    "plan_2_years_pro": MessageLookupByLibrary.simpleMessage("Pro 2 年"),
    "plan_6_months": MessageLookupByLibrary.simpleMessage("6 か月プラン"),
    "plan_monthly": MessageLookupByLibrary.simpleMessage("月額プラン"),
    "plan_monthly_basic": MessageLookupByLibrary.simpleMessage("Basic 月額"),
    "plan_monthly_plus": MessageLookupByLibrary.simpleMessage("Plus 月額"),
    "plan_monthly_pro": MessageLookupByLibrary.simpleMessage("Pro 月額"),
    "plan_yearly": MessageLookupByLibrary.simpleMessage("年間プラン"),
    "plan_yearly_basic": MessageLookupByLibrary.simpleMessage("Basic 年間"),
    "plan_yearly_plus": MessageLookupByLibrary.simpleMessage("Plus 年間"),
    "plan_yearly_pro": MessageLookupByLibrary.simpleMessage("Pro 年間"),
    "poland": MessageLookupByLibrary.simpleMessage("ポーランド"),
    "preferences": MessageLookupByLibrary.simpleMessage("環境設定"),
    "priceIncludesVat": MessageLookupByLibrary.simpleMessage("価格には適用される付加価値税（VAT）が含まれます。"),
    "pricingPlanSeePlansBtn": MessageLookupByLibrary.simpleMessage("すべてのプランを見る"),
    "privacyPolicy": MessageLookupByLibrary.simpleMessage("プライバシーポリシー"),
    "processingPayment": MessageLookupByLibrary.simpleMessage("お支払いを処理中です。まもなく完了します…"),
    "productsActivePlanWebSyncAlert": MessageLookupByLibrary.simpleMessage(
      "すでに有効なプランがあります。ウェブでアップグレードしてください。変更は自動的に同期されます",
    ),
    "productsAllPlansLbl": MessageLookupByLibrary.simpleMessage("すべてのプラン:"),
    "productsBasicDescription": MessageLookupByLibrary.simpleMessage("日常のプライバシーに必要な機能"),
    "productsDuration1Month": MessageLookupByLibrary.simpleMessage("1 か月"),
    "productsDuration1Year": MessageLookupByLibrary.simpleMessage("1 年"),
    "productsDuration2Year": MessageLookupByLibrary.simpleMessage("2 年"),
    "productsExploreSubtitle": MessageLookupByLibrary.simpleMessage("プランと機能を見る"),
    "productsManageSubtitle": MessageLookupByLibrary.simpleMessage("ウェブで管理・アップグレード"),
    "productsMaxPlanAlert": MessageLookupByLibrary.simpleMessage("すでに利用可能な最上位プランをご利用中です。"),
    "productsNotAvailable": MessageLookupByLibrary.simpleMessage("現在利用できる製品がありません。後でもう一度お試しください。"),
    "productsPlusDescription": MessageLookupByLibrary.simpleMessage("より多くのデバイスとロケーション"),
    "productsProDescription": MessageLookupByLibrary.simpleMessage("ヘビーユーザー向けの最大限の保護"),
    "productsSubscribeWebAlert": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションはウェブで管理します。プランはアプリに自動的に同期されます。",
    ),
    "productsSubscribeWebSubtitle": MessageLookupByLibrary.simpleMessage("ウェブで登録"),
    "productsTitle": MessageLookupByLibrary.simpleMessage("VPN 製品"),
    "protectedLbl": MessageLookupByLibrary.simpleMessage("保護中"),
    "protocol": MessageLookupByLibrary.simpleMessage("プロトコル"),
    "protocolPickerSettingDesc": MessageLookupByLibrary.simpleMessage(
      "VPN プロトコルを切り替えると接続が切断されます。その後、再接続が必要です。",
    ),
    "protocolPickerSettingTitle": MessageLookupByLibrary.simpleMessage("VPN プロトコルの切り替え"),
    "pt": MessageLookupByLibrary.simpleMessage("ポルトガル語"),
    "ptBR": MessageLookupByLibrary.simpleMessage("ブラジルポルトガル語"),
    "pushNotificationsConsentPopupDesc": MessageLookupByLibrary.simpleMessage(
      "新機能、役立つヒント、限定オファーなど、便利な最新情報をお届けします。",
    ),
    "pushNotificationsConsentPopupTitle": MessageLookupByLibrary.simpleMessage("プッシュ通知で最新情報を受け取る"),
    "pushNotificationsSetting": MessageLookupByLibrary.simpleMessage("プッシュ通知"),
    "pushNotificationsSettingDesc": MessageLookupByLibrary.simpleMessage("製品の最新情報、ヒント、特別オファー"),
    "qaToolboxLbl": MessageLookupByLibrary.simpleMessage("QA Toolbox"),
    "quitAppConnectedDesc": MessageLookupByLibrary.simpleMessage(
      "接続中です。終了すると Mysterium VPN が閉じ、VPN の接続も切断されます。",
    ),
    "quitAppDesc": MessageLookupByLibrary.simpleMessage("Mysterium VPN を閉じて、バックグラウンドでの実行を停止します。"),
    "quitAppTitle": MessageLookupByLibrary.simpleMessage("Mysterium VPN を終了しますか？"),
    "quitBtn": MessageLookupByLibrary.simpleMessage("終了"),
    "rateConnection": MessageLookupByLibrary.simpleMessage("接続の調子はいかがですか？"),
    "rateConnectionDislike": MessageLookupByLibrary.simpleMessage("どこが気に入りませんでしたか？"),
    "rateConnectionLike": MessageLookupByLibrary.simpleMessage("どこが良かったですか？"),
    "recentLocations": MessageLookupByLibrary.simpleMessage("最近のロケーション"),
    "redeemDiscountCode": MessageLookupByLibrary.simpleMessage("割引コードを利用"),
    "redirectToLoginPage": MessageLookupByLibrary.simpleMessage(
      "アカウントを正常に削除しました。ログイン画面にリダイレクトされます。",
    ),
    "refresh": MessageLookupByLibrary.simpleMessage("更新"),
    "refreshIP": MessageLookupByLibrary.simpleMessage("IP を更新"),
    "refreshIPAddress": MessageLookupByLibrary.simpleMessage("IP アドレスを更新"),
    "refreshIn": m37,
    "refreshLocationsTooltip": m38,
    "renewsOn": m39,
    "resetAppDesc": MessageLookupByLibrary.simpleMessage("うまく動作しないときにリセット"),
    "resetAppDialogContent": MessageLookupByLibrary.simpleMessage(
      "アプリのリセットを続行すると、Mysterium VPN から切断されます。",
    ),
    "resetAppDialogTitle": MessageLookupByLibrary.simpleMessage("現在 VPN 接続がアクティブです"),
    "resetAppFailed": MessageLookupByLibrary.simpleMessage("アプリのリセットに失敗しました。もう一度お試しください。"),
    "resetAppSuccess": MessageLookupByLibrary.simpleMessage("アプリを正常にリセットしました。"),
    "resetAppTitle": MessageLookupByLibrary.simpleMessage("アプリをリセット"),
    "resetBtn": MessageLookupByLibrary.simpleMessage("リセット"),
    "residential": MessageLookupByLibrary.simpleMessage("レジデンシャル"),
    "residentialCentreComparisonCardItem1": MessageLookupByLibrary.simpleMessage("本物のユーザーに見える"),
    "residentialCentreComparisonCardItem2": MessageLookupByLibrary.simpleMessage("検出されにくい"),
    "residentialCentreComparisonCardItem3": MessageLookupByLibrary.simpleMessage("ブロックが少ない"),
    "residentialCentreComparisonCardLbl": MessageLookupByLibrary.simpleMessage("レジデンシャル IP"),
    "residentialEducationBlock1Body": MessageLookupByLibrary.simpleMessage(
      "レジデンシャル IP は実際の家庭用デバイスから提供されるため、トラフィックが通常のインターネット利用のように見えます。",
    ),
    "residentialEducationBlock1Title": MessageLookupByLibrary.simpleMessage("実際の家庭用デバイス"),
    "residentialEducationBlock2Body": MessageLookupByLibrary.simpleMessage(
      "これらの IP は実際のデバイスから提供されるため、一部のノードは時々オフラインになることがあります。",
    ),
    "residentialEducationBlock2Title": MessageLookupByLibrary.simpleMessage("利用可否は変わることがあります"),
    "residentialEducationBlock3Body": MessageLookupByLibrary.simpleMessage(
      "現在の IP が利用できなくなると、アプリは最寄りの利用可能な レジデンシャル IP に再接続します。",
    ),
    "residentialEducationBlock3Title": MessageLookupByLibrary.simpleMessage("自動再接続"),
    "residentialEducationGotIt": MessageLookupByLibrary.simpleMessage("わかりました"),
    "residentialEducationSubtitle": MessageLookupByLibrary.simpleMessage(
      "レジデンシャル IP はデータセンター IP とは異なります。知っておきたいポイントをご紹介します。",
    ),
    "residentialEducationTitle": MessageLookupByLibrary.simpleMessage("レジデンシャル IP の仕組み"),
    "residentialIpBadge": MessageLookupByLibrary.simpleMessage("レジデンシャル IP"),
    "residentialIpsNotAvailableOnPlan": MessageLookupByLibrary.simpleMessage(
      "レジデンシャル IP は現在のプランではご利用いただけません。",
    ),
    "resumeBtn": MessageLookupByLibrary.simpleMessage("再開"),
    "resumeSubscriptionFailed": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションを再開できませんでした。もう一度お試しください。",
    ),
    "resumeSubscriptionPromptDesc": MessageLookupByLibrary.simpleMessage("サブスクリプションはすぐに再開されます。"),
    "resumeSubscriptionTitle": MessageLookupByLibrary.simpleMessage("サブスクリプションを再開しますか？"),
    "resumesOn": m40,
    "retryBtn": MessageLookupByLibrary.simpleMessage("再試行"),
    "reviewLeaveReviewBtn": MessageLookupByLibrary.simpleMessage("レビューを書く"),
    "reviewPositiveTitle": MessageLookupByLibrary.simpleMessage("素晴らしいですね。よろしければレビューを書いていただけますか？"),
    "reviewSatisfactionTitle": MessageLookupByLibrary.simpleMessage("このアプリを他の人に勧めますか？"),
    "searchForLocations": MessageLookupByLibrary.simpleMessage("ロケーションを検索"),
    "seePlansBtn": MessageLookupByLibrary.simpleMessage("プランを見る"),
    "selectEmailApp": MessageLookupByLibrary.simpleMessage("続行するにはメールアプリを選択"),
    "semiAnnual": MessageLookupByLibrary.simpleMessage("半年ごと"),
    "sendAgain": m41,
    "serverUnreachableError": MessageLookupByLibrary.simpleMessage(
      "サーバーに接続できません。インターネット接続を確認して、もう一度お試しください。",
    ),
    "serviceUnavailableError": MessageLookupByLibrary.simpleMessage(
      "一時的なネットワークの問題が発生しています。後でもう一度お試しください。",
    ),
    "settingManageBtn": MessageLookupByLibrary.simpleMessage("管理"),
    "settings": MessageLookupByLibrary.simpleMessage("設定"),
    "setupTunnerPermissionsDialogDesc": MessageLookupByLibrary.simpleMessage(
      "Mysterium VPN を使用するには、VPN プロファイルのインストール許可が必要です。",
    ),
    "setupTunnerPermissionsDialogDisclaimer": MessageLookupByLibrary.simpleMessage(
      "あなたの匿名性は保護されています。閲覧アクティビティを閲覧、収集、保存することはありません。",
    ),
    "setupTunnerPermissionsDialogTitle": MessageLookupByLibrary.simpleMessage("許可が必要です"),
    "signIn": MessageLookupByLibrary.simpleMessage("Mysterium VPN にサインイン"),
    "signInAbortedMsg": MessageLookupByLibrary.simpleMessage("サインインが中断されました"),
    "signInBtn": MessageLookupByLibrary.simpleMessage("サインイン"),
    "signInDisclaimer": MessageLookupByLibrary.simpleMessage(
      "Mysterium VPN はあなたのオンラインアクティビティを記録せず、あなた、デバイス、IP アドレス、メールに紐づく記録も残しません。サインインすると、以下に同意したものとみなされます",
    ),
    "sixMonths": MessageLookupByLibrary.simpleMessage("6 か月"),
    "skipBtn": MessageLookupByLibrary.simpleMessage("スキップ"),
    "somethingWentWrong": MessageLookupByLibrary.simpleMessage("問題が発生しました。もう一度お試しください。"),
    "stableConnectionReason": MessageLookupByLibrary.simpleMessage("安定した接続"),
    "status": MessageLookupByLibrary.simpleMessage("ステータス"),
    "stayButton": MessageLookupByLibrary.simpleMessage("残る"),
    "stayOnAppBtn": MessageLookupByLibrary.simpleMessage("アプリに残る"),
    "submitBtn": MessageLookupByLibrary.simpleMessage("送信"),
    "subscribeOnWebBtn": MessageLookupByLibrary.simpleMessage("ウェブで登録"),
    "subscriptionActive": MessageLookupByLibrary.simpleMessage("朗報です。サブスクリプションが有効になりました。"),
    "subscriptionAllPlansBackToPlans": MessageLookupByLibrary.simpleMessage("プランに戻る"),
    "subscriptionAllPlansCompareAll": MessageLookupByLibrary.simpleMessage("すべての機能を比較"),
    "subscriptionAllPlansCurrentPlan": MessageLookupByLibrary.simpleMessage("現在のプラン"),
    "subscriptionAllPlansPurchase": MessageLookupByLibrary.simpleMessage("プランを入手"),
    "subscriptionAllPlansTabMonth": MessageLookupByLibrary.simpleMessage("月額"),
    "subscriptionAllPlansTabYear": MessageLookupByLibrary.simpleMessage("1 年"),
    "subscriptionAllPlansTitle": MessageLookupByLibrary.simpleMessage("すべてのプラン"),
    "subscriptionAllPlansUpgrade": MessageLookupByLibrary.simpleMessage("プランをアップグレード"),
    "subscriptionOnboardingBoostProtectionDescription": MessageLookupByLibrary.simpleMessage(
      "VPN プロトコルやマルウェアブロックなどの高度な機能を活用しましょう。",
    ),
    "subscriptionOnboardingBoostProtectionTitle": MessageLookupByLibrary.simpleMessage("保護を強化"),
    "subscriptionOnboardingCancelTourLabel": MessageLookupByLibrary.simpleMessage("今はスキップ"),
    "subscriptionOnboardingConnectDescription": MessageLookupByLibrary.simpleMessage(
      "最適なサーバーに接続します。",
    ),
    "subscriptionOnboardingConnectTitle": MessageLookupByLibrary.simpleMessage("接続してプライバシーを守る"),
    "subscriptionOnboardingManagePlanDescription": MessageLookupByLibrary.simpleMessage(
      "アカウントのアクセス権に応じて、プランの購入、アップグレード、確認ができます。",
    ),
    "subscriptionOnboardingManagePlanTitle": MessageLookupByLibrary.simpleMessage("プランを管理"),
    "subscriptionOnboardingMapDesktopDescription": MessageLookupByLibrary.simpleMessage(
      "地図を見るか、サイドバーからロケーションを探索できます。",
    ),
    "subscriptionOnboardingMapDesktopTitle": MessageLookupByLibrary.simpleMessage(
      "好きな方法でロケーションを探索",
    ),
    "subscriptionOnboardingMapMobileDescription": MessageLookupByLibrary.simpleMessage(
      "地図を見て国を選び、すぐに接続できます。",
    ),
    "subscriptionOnboardingMapMobileTitle": MessageLookupByLibrary.simpleMessage("地図から接続"),
    "subscriptionOnboardingPromptDescription": MessageLookupByLibrary.simpleMessage(
      "アップデートされたアプリの使い方を覚え、主要な機能の場所を確認しましょう。",
    ),
    "subscriptionOnboardingPromptTitle": MessageLookupByLibrary.simpleMessage("簡単なツアーをどうぞ"),
    "subscriptionOnboardingSearchDescription": MessageLookupByLibrary.simpleMessage(
      "検索で国、都市、サーバーをすばやく見つけられます。",
    ),
    "subscriptionOnboardingSearchTitle": MessageLookupByLibrary.simpleMessage("検索でより速く接続"),
    "subscriptionOnboardingSetupCompleteDescription": MessageLookupByLibrary.simpleMessage(
      "ロケーションを選んで、よりプライベートな閲覧を始めましょう。",
    ),
    "subscriptionOnboardingSetupCompleteTitle": MessageLookupByLibrary.simpleMessage("セットアップ完了"),
    "subscriptionOnboardingStartTourLabel": MessageLookupByLibrary.simpleMessage("ツアーを開始"),
    "subscriptionOnboardingVPNLocationsDesktopDescription": MessageLookupByLibrary.simpleMessage(
      "国と都市を一か所で探索できます。",
    ),
    "subscriptionOnboardingVPNLocationsMobileDescription": MessageLookupByLibrary.simpleMessage(
      "国、都市、最近の接続、専用サーバーを一か所で探索できます。",
    ),
    "subscriptionOnboardingVPNLocationsTitle": MessageLookupByLibrary.simpleMessage(
      "VPN ロケーションを見る",
    ),
    "subscriptionPlanBestValue": MessageLookupByLibrary.simpleMessage("一番お得"),
    "subscriptionPlanCityLevel": MessageLookupByLibrary.simpleMessage("都市単位で選択"),
    "subscriptionPlanCityLevelDesc": MessageLookupByLibrary.simpleMessage(
      "ほとんどの VPN より精密なロケーション制御が可能です。一般的な VPN では国や州単位でしか選べません。",
    ),
    "subscriptionPlanDevicesSecured": MessageLookupByLibrary.simpleMessage("同時に保護できるデバイス数"),
    "subscriptionPlanDoubleVPN": MessageLookupByLibrary.simpleMessage("ダブル VPN"),
    "subscriptionPlanDoubleVPNDesc": MessageLookupByLibrary.simpleMessage(
      "セキュリティをさらに強化。インターネットトラフィックを 2 つの異なる VPN サーバー経由でルーティングし、データを二重に暗号化し、IP アドレスを 2 つ目のサーバーの背後に隠します",
    ),
    "subscriptionPlanMalwareBlocker": MessageLookupByLibrary.simpleMessage("マルウェアブロッカー"),
    "subscriptionPlanMalwareBlockerDesc": MessageLookupByLibrary.simpleMessage(
      "脅威がデバイスに届く前に阻止して保護します。バックグラウンドで静かに動作し、操作を妨げません。",
    ),
    "subscriptionPlanMoneyBack": MessageLookupByLibrary.simpleMessage("7 日間返金保証"),
    "subscriptionPlanNameBasic": MessageLookupByLibrary.simpleMessage("Basic"),
    "subscriptionPlanNamePlus": MessageLookupByLibrary.simpleMessage("Plus"),
    "subscriptionPlanNamePro": MessageLookupByLibrary.simpleMessage("Pro"),
    "subscriptionPlanPF1Basic": MessageLookupByLibrary.simpleMessage("同時に 6 台のデバイスを保護"),
    "subscriptionPlanPF1Plus": MessageLookupByLibrary.simpleMessage("同時に 10 台のデバイスを保護"),
    "subscriptionPlanPF2Basic": MessageLookupByLibrary.simpleMessage("57 か国に対応"),
    "subscriptionPlanPF2Plus": MessageLookupByLibrary.simpleMessage("100 か国以上に対応"),
    "subscriptionPlanPF3Basic": MessageLookupByLibrary.simpleMessage("10 サーバー"),
    "subscriptionPlanPF3Plus": MessageLookupByLibrary.simpleMessage("100 サーバー"),
    "subscriptionPlanPF4Basic": MessageLookupByLibrary.simpleMessage("VPN プロトコル"),
    "subscriptionPlanPF4Plus": MessageLookupByLibrary.simpleMessage("7,500 以上の レジデンシャル IP"),
    "subscriptionPlanPF5Plus": MessageLookupByLibrary.simpleMessage("VPN プロトコル"),
    "subscriptionPlanPF6Plus": MessageLookupByLibrary.simpleMessage("都市単位で選択"),
    "subscriptionPlanResidentialIPs": MessageLookupByLibrary.simpleMessage("レジデンシャル IP"),
    "subscriptionPlanResidentialIPsDesc": MessageLookupByLibrary.simpleMessage(
      "通常の家庭ユーザーのように見せることで、ストリーミングサービスにアクセスでき、VPN の検出を回避できます。",
    ),
    "subscriptionPlanSavePercent": m42,
    "subscriptionPlanSaveWith": m43,
    "subscriptionPlanServers": MessageLookupByLibrary.simpleMessage("サーバー"),
    "subscriptionPlanSupportedCountries": MessageLookupByLibrary.simpleMessage("対応国"),
    "subscriptionPlanWireGuard": MessageLookupByLibrary.simpleMessage("VPN プロトコル"),
    "subscriptionPlanWireGuardDesc": MessageLookupByLibrary.simpleMessage(
      "WireGuard - ゲームやストリーミングに最適な高速プロトコル\nOpenVPN - 他のプロトコルが機能しない環境でも動作する高度な設定が可能なプロトコル（Android では利用不可）",
    ),
    "subscriptionProcessCanceled": MessageLookupByLibrary.simpleMessage("サブスクリプションの変更が完了していません。"),
    "subscriptionResumed": MessageLookupByLibrary.simpleMessage("サブスクリプションが再び有効になりました。"),
    "subscriptionUpgrade": MessageLookupByLibrary.simpleMessage("アップグレード"),
    "subscriptionUpgradeCTA": m44,
    "subscriptionUpgradeModalDescription": MessageLookupByLibrary.simpleMessage(
      "7,500 以上の レジデンシャル IP にアクセス",
    ),
    "subscriptionUpgradeModalTitle": m45,
    "subscriptionUpgradeSeeAllPlans": MessageLookupByLibrary.simpleMessage("すべてのプランを見る"),
    "subscriptionVerificationFailed": MessageLookupByLibrary.simpleMessage("確認を再試行"),
    "subscripton": MessageLookupByLibrary.simpleMessage("サブスクリプション"),
    "switchToLocationBtn": m46,
    "system": MessageLookupByLibrary.simpleMessage("システム"),
    "takeBackTheInternetLbl": MessageLookupByLibrary.simpleMessage("インターネットを取り戻そう。"),
    "termsAndConditions": MessageLookupByLibrary.simpleMessage("利用規約"),
    "termsConditionsAcceptBtn": MessageLookupByLibrary.simpleMessage("同意する"),
    "termsConditionsAcceptingBtn": MessageLookupByLibrary.simpleMessage("同意しています"),
    "termsConditionsCheckingBtn": MessageLookupByLibrary.simpleMessage("更新を確認しています"),
    "termsConditionsLoadFailureContent": MessageLookupByLibrary.simpleMessage(
      "同意する前に、更新後の利用規約をご確認いただく必要があります。もう一度お試しください。",
    ),
    "termsConditionsLoadFailureTitle": MessageLookupByLibrary.simpleMessage("利用規約を読み込めませんでした"),
    "termsConditionsLoading": MessageLookupByLibrary.simpleMessage("利用規約を読み込んでいます"),
    "termsConditionsLoadingBtn": MessageLookupByLibrary.simpleMessage("コンテンツを読み込み中"),
    "termsConditionsSaveFailureContent": MessageLookupByLibrary.simpleMessage(
      "更新後の利用規約への同意中に問題が発生しました。Mysterium VPN を引き続き利用するには、もう一度お試しください。",
    ),
    "termsConditionsSaveFailureTitle": MessageLookupByLibrary.simpleMessage("同意を保存できませんでした"),
    "termsConditionsUpdatedSubtitle": MessageLookupByLibrary.simpleMessage(
      "利用規約を更新しました。Mysterium VPN を引き続き利用するには、更新後の規約を確認して同意してください。",
    ),
    "termsConditionsUpdatedTitle": MessageLookupByLibrary.simpleMessage("利用規約が変更されました"),
    "title": MessageLookupByLibrary.simpleMessage("こんにちは"),
    "toManyRequestsErrorMsg": MessageLookupByLibrary.simpleMessage("リクエストが多すぎます。後でもう一度お試しください。"),
    "tokenAlreadyUsed": MessageLookupByLibrary.simpleMessage("トークンはすでに使用されています。もう一度お試しください。\n"),
    "tooManyConnectionsBannerCTADisconnect": MessageLookupByLibrary.simpleMessage("切断"),
    "tooManyConnectionsBannerCTAReconnect": MessageLookupByLibrary.simpleMessage("再接続"),
    "tooManyConnectionsBannerDesc": MessageLookupByLibrary.simpleMessage(
      "アカウントで接続できるデバイス 6 台の上限に達しました。VPN を使い続けるには、クリックして再接続してください。",
    ),
    "tooManyConnectionsBannerDescConnected": MessageLookupByLibrary.simpleMessage(
      "アカウントで接続できるデバイス 6 台の上限に達しました。VPN を使い続けるには、切断をクリックしてもう一度お試しください。",
    ),
    "tooManyConnectionsBannerTitle": MessageLookupByLibrary.simpleMessage("接続が切断されました"),
    "topLocations": MessageLookupByLibrary.simpleMessage("人気のロケーション"),
    "tr": MessageLookupByLibrary.simpleMessage("トルコ語"),
    "tryAgainBtn": MessageLookupByLibrary.simpleMessage("もう一度試す"),
    "tryAnotherLocation": MessageLookupByLibrary.simpleMessage("別のロケーションを検索してみてください"),
    "tunnelDegradedDesc": MessageLookupByLibrary.simpleMessage(
      "接続中の IP に問題がある可能性があります。更新するか、これを閉じて別の国を選んでください。",
    ),
    "tunnelDegradedDescNoRefresh": MessageLookupByLibrary.simpleMessage(
      "接続中の IP に問題がある可能性があります。この場所には他の IP がありません。これを閉じて別の国を選んでください。",
    ),
    "tunnelDegradedRefresh": MessageLookupByLibrary.simpleMessage("IP を更新"),
    "tunnelDegradedTitle": MessageLookupByLibrary.simpleMessage("接続が不安定な可能性があります"),
    "tunnelNoNetwork": MessageLookupByLibrary.simpleMessage("インターネット接続が検出されません。"),
    "tunnelPermissionRequired": MessageLookupByLibrary.simpleMessage("VPNトンネルを開始するには許可が必要です。"),
    "tunnelSetupError": MessageLookupByLibrary.simpleMessage("トンネルの設定中にエラーが発生しました"),
    "typeDelete": m47,
    "typeFeedback": MessageLookupByLibrary.simpleMessage("ここにフィードバックを入力…"),
    "udpBlockedConfirm": MessageLookupByLibrary.simpleMessage("OpenVPN に切り替える"),
    "udpBlockedDesc": MessageLookupByLibrary.simpleMessage(
      "このネットワークでは WireGuard がブロックされているようです。OpenVPN は別の方法で接続するため、通常はここでも利用できます。今すぐ切り替えますか？",
    ),
    "udpBlockedSwitched": MessageLookupByLibrary.simpleMessage("OpenVPN に切り替えました。設定からいつでも変更できます。"),
    "udpBlockedTitle": MessageLookupByLibrary.simpleMessage("WireGuard 接続がブロックされています"),
    "ukraine": MessageLookupByLibrary.simpleMessage("ウクライナ"),
    "unableToConnectToPaymentProcesor": MessageLookupByLibrary.simpleMessage(
      "決済プロセッサに接続できません。もう一度お試しください。",
    ),
    "unauthenticatedBannerTitle": MessageLookupByLibrary.simpleMessage("サインインしていません"),
    "unauthenticatedSettingSubtitle": MessageLookupByLibrary.simpleMessage(
      "サインインしてアカウントにアクセスし、すべての機能を利用しましょう",
    ),
    "unauthenticatedSettingTitle": MessageLookupByLibrary.simpleMessage("サインインしていません"),
    "undo": MessageLookupByLibrary.simpleMessage("元に戻す"),
    "unprotectedLbl": MessageLookupByLibrary.simpleMessage("未保護"),
    "unstableSpeedReason": MessageLookupByLibrary.simpleMessage("不安定な速度"),
    "updateBtn": MessageLookupByLibrary.simpleMessage("アップデート"),
    "updateCurrentVersionLbl": MessageLookupByLibrary.simpleMessage("現在のバージョン"),
    "updateDownloadStarted": MessageLookupByLibrary.simpleMessage(
      "ダウンロードを開始しました。ファイルを開いてアップデートをインストールしてください。",
    ),
    "updateRequiredTitle": MessageLookupByLibrary.simpleMessage("アップデートが必要です"),
    "updateRequiredVersionLbl": MessageLookupByLibrary.simpleMessage("必要なバージョン"),
    "userIntentBestSpeed": MessageLookupByLibrary.simpleMessage("最速"),
    "userIntentBestSpeedDesc": MessageLookupByLibrary.simpleMessage(
      "最適なパフォーマンスのため、利用可能な最速のサーバーに接続します",
    ),
    "userIntentLabel": MessageLookupByLibrary.simpleMessage("専用サーバー"),
    "userIntentLowLatency": MessageLookupByLibrary.simpleMessage("低遅延"),
    "userIntentLowLatencyDesc": MessageLookupByLibrary.simpleMessage(
      "安定して信頼できるアクセスのため、最寄りのサーバーに自動接続します",
    ),
    "userIntentMaxPrivacy": MessageLookupByLibrary.simpleMessage("最大限のプライバシー"),
    "userIntentMaxPrivacyDesc": MessageLookupByLibrary.simpleMessage(
      "国に応じて、言論の自由と速度に最適なサーバーを取得します",
    ),
    "userIntentNearestLocation": MessageLookupByLibrary.simpleMessage("最寄りのロケーション"),
    "userIntentNearestLocationDesc": MessageLookupByLibrary.simpleMessage(
      "現在地に基づき、最適な速度とパフォーマンスの最寄りの VPN IP に接続します",
    ),
    "userIntentP2P": MessageLookupByLibrary.simpleMessage("P2P"),
    "userIntentP2PDesc": MessageLookupByLibrary.simpleMessage(
      "安全な暗号取引、ファイル共有、ゲームホスティング、通信に最適なサーバーを選びます",
    ),
    "userIntentStreaming": MessageLookupByLibrary.simpleMessage("Streaming"),
    "userIntentStreamingDesc": MessageLookupByLibrary.simpleMessage(
      "地域限定のプラットフォームでお気に入りの番組や映画にアクセスできます",
    ),
    "viewAllFeaturesBtn": MessageLookupByLibrary.simpleMessage("すべての機能を見る"),
    "viewLessBtn": MessageLookupByLibrary.simpleMessage("折りたたむ"),
    "vodafoneLbl": MessageLookupByLibrary.simpleMessage("Vodafone Iberia"),
    "vpnDetails": MessageLookupByLibrary.simpleMessage("VPN の詳細"),
    "vpnIp": MessageLookupByLibrary.simpleMessage("VPN の IP"),
    "vpnProtocolSettingLbl": MessageLookupByLibrary.simpleMessage("VPN プロトコル"),
    "year": MessageLookupByLibrary.simpleMessage("年"),
    "yearly": MessageLookupByLibrary.simpleMessage("毎年"),
    "yes": MessageLookupByLibrary.simpleMessage("はい"),
    "zh": MessageLookupByLibrary.simpleMessage("中国語"),
  };
}
