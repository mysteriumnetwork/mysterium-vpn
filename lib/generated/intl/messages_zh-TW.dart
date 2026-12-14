// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a zh_TW locale. All the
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
  String get localeName => 'zh_TW';

  static String m0(date) => "可使用至 ${date}";

  static String m1(store) => "你已透過 ${store} 付費訂閱。請到 ${store} 管理。";

  static String m2(amount, period) => "${amount} /${period}";

  static String m3(amount, period) => "${amount}/月 — 按${period}計費";

  static String m4(duration) => "+${duration}";

  static String m5(count) => "${Intl.plural(count, zero: '加贈 ${count} 天', other: '加贈 ${count} 天')}";

  static String m6(duration, interval) => "你的第一個訂閱週期包含${duration}。之後，方案會每 ${interval} 以標準價格續訂。";

  static String m7(duration) => "你的第一個訂閱週期包含${duration}。之後，方案會以標準價格續訂。";

  static String m8(duration) => "你的訂閱週期包含${duration}。";

  static String m9(count) =>
      "${Intl.plural(count, zero: '加贈 ${count} 個月', other: '加贈 ${count} 個月')}";

  static String m10(count) =>
      "${Intl.plural(count, zero: '加贈 ${count} 週', other: '加贈 ${count} 週')}";

  static String m11(count) =>
      "${Intl.plural(count, zero: '加贈 ${count} 年', other: '加贈 ${count} 年')}";

  static String m12(count) => "${Intl.plural(count, zero: '${count} 個月', other: '${count} 個月')}";

  static String m13(location) => "連線至 ${location}";

  static String m14(couponCode) => "已將 ${couponCode} 複製到剪貼簿！";

  static String m15(email) => "我們已寄一封電子郵件到 ${email}";

  static String m16(email) => "你可能已用「${email}」購買付費訂閱";

  static String m17(count, price) =>
      "${Intl.plural(count, zero: '只要 ${price}，方案延長 ${count} 天', other: '只要 ${price}，方案延長 ${count} 天')}";

  static String m18(errorCode) => "連線失敗，請再試一次 [錯誤：${errorCode}]";

  static String m19(plan) => "選購 ${plan}";

  static String m20(plan) => "選購 ${plan} 方案";

  static String m21(count) => "IP 池：${count}";

  static String m22(location) => "${location} 沒有其他可用的 IP。請選擇其他國家/地區或城市，下次就能取得不同的 IP。";

  static String m23(location) => "${location} 沒有其他可用的 IP。請選擇其他國家/地區，下次就能取得不同的 IP。";

  static String m24(time) => "你已達 IP 更換次數上限。${time} 後可再次要求新的 IP。";

  static String m25(count) => "${Intl.plural(count, zero: '${count} 個城市', other: '${count} 個城市')}";

  static String m26(count) =>
      "${Intl.plural(count, zero: '${count} 個 IP', other: '${count} 個 IP')}";

  static String m27(count) => "${Intl.plural(count, zero: '${count} 個州', other: '${count} 個州')}";

  static String m28(location) => "${location} 目前無法使用";

  static String m29(location) => "無法更新 ${location}";

  static String m30(location) => "${location} 已更新";

  static String m31(date) => "下次扣款：${date}";

  static String m32(count) =>
      "${Intl.plural(count, zero: '暫停 ${count} 個月', other: '暫停 ${count} 個月')}";

  static String m33(date) => "暫停至 ${date}";

  static String m34(time) => "${time} 後可更換";

  static String m35(location) => "重新整理 ${location}";

  static String m36(date) => "${date} 續訂";

  static String m37(date) => "${date} 恢復";

  static String m38(count) => "${Intl.plural(count, zero: '重新傳送', other: '重新傳送 (${count})')}";

  static String m39(percent) => "省 ${percent}%";

  static String m40(percent, planId) => "選擇 ${planId} 方案可省 ${percent}%";

  static String m41(plan) => "升級到 ${plan}";

  static String m42(plan) => "升級到 ${plan} 方案";

  static String m43(location) => "切換至 ${location}";

  static String m44(word) => "輸入 ${word}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "LoggingYouIn": MessageLookupByLibrary.simpleMessage("正在為你登入…"),
    "acceptOfferBtn": MessageLookupByLibrary.simpleMessage("接受優惠"),
    "accessAvailableUntilLbl": MessageLookupByLibrary.simpleMessage("可使用至："),
    "accessBlockedSitesReason": MessageLookupByLibrary.simpleMessage("無法存取被封鎖的網站"),
    "accessUntil": m0,
    "account": MessageLookupByLibrary.simpleMessage("帳戶"),
    "accountSuccessfullyDeleted": MessageLookupByLibrary.simpleMessage("帳戶已刪除"),
    "activeSubsPaidVia": m1,
    "allLocations": MessageLookupByLibrary.simpleMessage("所有地點"),
    "allowBtn": MessageLookupByLibrary.simpleMessage("允許"),
    "allowNotificationsBtn": MessageLookupByLibrary.simpleMessage("允許通知"),
    "allowPushNotificationsBtn": MessageLookupByLibrary.simpleMessage("允許通知"),
    "and": MessageLookupByLibrary.simpleMessage(" 和 "),
    "appUpdateAvailableDesc": MessageLookupByLibrary.simpleMessage("新版 App 來了！立即更新，取得最新功能與改進。"),
    "appUpdateAvailableSetting": MessageLookupByLibrary.simpleMessage("有可用的更新！"),
    "appUpdateAvailableTitle": MessageLookupByLibrary.simpleMessage("有可用的更新"),
    "appearanceSettingLbl": MessageLookupByLibrary.simpleMessage("外觀"),
    "ar": MessageLookupByLibrary.simpleMessage("阿拉伯文"),
    "austria": MessageLookupByLibrary.simpleMessage("奧地利"),
    "authenticationFailed": MessageLookupByLibrary.simpleMessage("無法登入，請再試一次。"),
    "back": MessageLookupByLibrary.simpleMessage("返回"),
    "backToSettingsLbl": MessageLookupByLibrary.simpleMessage("返回設定"),
    "berlinLbl": MessageLookupByLibrary.simpleMessage("德國柏林 🇩🇪"),
    "billedInTotal": m2,
    "billedPerMonth": m3,
    "blockerSettingLbl": MessageLookupByLibrary.simpleMessage("攔截器"),
    "bonusDurationBadge": m4,
    "bonusDurationDays": m5,
    "bonusDurationExplanation": m6,
    "bonusDurationExplanationNoInterval": m7,
    "bonusDurationExplanationNoRenewal": m8,
    "bonusDurationMonths": m9,
    "bonusDurationWeeks": m10,
    "bonusDurationYears": m11,
    "bonusRenewalInterval": m12,
    "buttonUpdateApp": MessageLookupByLibrary.simpleMessage("立即更新"),
    "bypassRestrictionsReason": MessageLookupByLibrary.simpleMessage("突破限制"),
    "cancelBtn": MessageLookupByLibrary.simpleMessage("取消"),
    "cancelDisconnects": MessageLookupByLibrary.simpleMessage("連線中斷"),
    "cancelDowntimes": MessageLookupByLibrary.simpleMessage("服務中斷"),
    "cancelError7040": MessageLookupByLibrary.simpleMessage("錯誤 7040"),
    "cancelLatency": MessageLookupByLibrary.simpleMessage("延遲"),
    "cancelMissingFeatures": MessageLookupByLibrary.simpleMessage("缺少功能"),
    "cancelSpeed": MessageLookupByLibrary.simpleMessage("速度"),
    "cancelSubscriptionPromptDesc": MessageLookupByLibrary.simpleMessage("確定要取消訂閱嗎？"),
    "cancelSubscriptionTitle": MessageLookupByLibrary.simpleMessage("取消訂閱"),
    "cancelSubscriptionWarningDesc": MessageLookupByLibrary.simpleMessage(
      "你的訂閱將會取消。在使用期限結束前，你仍可繼續使用 Mysterium VPN。",
    ),
    "cancelSurveyTellUsMoreHint": MessageLookupByLibrary.simpleMessage("告訴我們更多（選填）"),
    "cancelSurveyTitle": MessageLookupByLibrary.simpleMessage("取消原因"),
    "cancelTooExpensive": MessageLookupByLibrary.simpleMessage("太貴了"),
    "cancelUnableToAccessBlockedSites": MessageLookupByLibrary.simpleMessage("無法存取被封鎖的網站"),
    "cancelUsabilityIssues": MessageLookupByLibrary.simpleMessage("使用上的問題"),
    "cancelYourSubsMess": MessageLookupByLibrary.simpleMessage("刪除帳戶前，請先到 App Store 的訂閱項目取消你的訂閱。"),
    "cancellationDateLbl": MessageLookupByLibrary.simpleMessage("取消日期："),
    "cancelled": MessageLookupByLibrary.simpleMessage("已取消"),
    "changeIpOnReconnect": MessageLookupByLibrary.simpleMessage("重新連線時更換 IP"),
    "changeIpOnReconnectDesc": MessageLookupByLibrary.simpleMessage("每次連線都使用不同的 IP"),
    "checkSubsStatusFailedDesc": MessageLookupByLibrary.simpleMessage("我們無法取得你的方案資訊。"),
    "checkSubsStatusFailedTitle": MessageLookupByLibrary.simpleMessage("無法取得方案資訊"),
    "checkSubsStatusTitle": MessageLookupByLibrary.simpleMessage("正在取得方案資訊…"),
    "checkYourEmail": MessageLookupByLibrary.simpleMessage("請查看你的電子郵件"),
    "cityIpsNotAvailableOnPlan": MessageLookupByLibrary.simpleMessage("目前的方案不支援城市層級 IP。"),
    "clearSearchBtn": MessageLookupByLibrary.simpleMessage("清除搜尋"),
    "closeBtn": MessageLookupByLibrary.simpleMessage("關閉"),
    "communicationLbl": MessageLookupByLibrary.simpleMessage("通訊"),
    "communicationLblDesktop": MessageLookupByLibrary.simpleMessage("通訊"),
    "completeBtn": MessageLookupByLibrary.simpleMessage("完成"),
    "confirm": MessageLookupByLibrary.simpleMessage("確認"),
    "connect": MessageLookupByLibrary.simpleMessage("連線"),
    "connectBestServer": MessageLookupByLibrary.simpleMessage("最佳伺服器"),
    "connectToLocationBtn": m13,
    "connected": MessageLookupByLibrary.simpleMessage("已連線"),
    "connectedSince": MessageLookupByLibrary.simpleMessage("已連線時間"),
    "connecting": MessageLookupByLibrary.simpleMessage("連線中"),
    "connectingToPaymentProcesor": MessageLookupByLibrary.simpleMessage("正在連線至付款處理服務…"),
    "connection": MessageLookupByLibrary.simpleMessage("連線"),
    "connectionDetails": MessageLookupByLibrary.simpleMessage("連線詳細資料"),
    "connectionSettingLbl": MessageLookupByLibrary.simpleMessage("連線與防護"),
    "connectionTimeout": MessageLookupByLibrary.simpleMessage("連線逾時。請稍後再試；如果問題持續發生，請聯絡客服。"),
    "consistentSpeedReason": MessageLookupByLibrary.simpleMessage("速度穩定"),
    "consumeLink": MessageLookupByLibrary.simpleMessage("這個連結只能在提出要求的裝置上使用——請點選電子郵件中的連結繼續。"),
    "continueBtn": MessageLookupByLibrary.simpleMessage("繼續"),
    "continueCancellationOnWebDesc": MessageLookupByLibrary.simpleMessage(
      "系統會將你導向 Mysterium VPN 網站以完成取消。",
    ),
    "continueCancellationOnWebTitle": MessageLookupByLibrary.simpleMessage("到網站上繼續取消"),
    "continueToCancelBtn": MessageLookupByLibrary.simpleMessage("繼續取消"),
    "continueToWebBtn": MessageLookupByLibrary.simpleMessage("前往網站"),
    "continueWithApple": MessageLookupByLibrary.simpleMessage("使用 Apple 繼續"),
    "continueWithEmail": MessageLookupByLibrary.simpleMessage("使用電子郵件繼續"),
    "continueWithGoogle": MessageLookupByLibrary.simpleMessage("使用 Google 繼續"),
    "copyLink": MessageLookupByLibrary.simpleMessage("複製連結並貼到瀏覽器中"),
    "couponCodeCopied": m14,
    "dark": MessageLookupByLibrary.simpleMessage("深色"),
    "dataCentreComparisonCardItem1": MessageLookupByLibrary.simpleMessage("容易被偵測"),
    "dataCentreComparisonCardItem2": MessageLookupByLibrary.simpleMessage("常被網站封鎖"),
    "dataCentreComparisonCardItem3": MessageLookupByLibrary.simpleMessage("隱私性較低"),
    "dataCentreComparisonCardLbl": MessageLookupByLibrary.simpleMessage("資料中心 IP"),
    "dataCentreComparisonCardTitle": MessageLookupByLibrary.simpleMessage("多數 VPN"),
    "datacenterIpBadge": MessageLookupByLibrary.simpleMessage("資料中心 IP"),
    "de": MessageLookupByLibrary.simpleMessage("德文"),
    "deleteAccount": MessageLookupByLibrary.simpleMessage("刪除帳戶"),
    "deleteAccountQuestion": MessageLookupByLibrary.simpleMessage("要刪除帳戶嗎？"),
    "deleteBtn": MessageLookupByLibrary.simpleMessage("刪除"),
    "deviceLimitReachedDesc": MessageLookupByLibrary.simpleMessage(
      "已連線的裝置數量已達上限。如要新增裝置，請先從帳戶中移除一台現有裝置。",
    ),
    "deviceLimitReachedOpenDashboard": MessageLookupByLibrary.simpleMessage("開啟主控台"),
    "deviceLimitReachedTitle": MessageLookupByLibrary.simpleMessage("已達裝置數量上限"),
    "disconnect": MessageLookupByLibrary.simpleMessage("中斷連線"),
    "disconnected": MessageLookupByLibrary.simpleMessage("已中斷連線"),
    "disconnecting": MessageLookupByLibrary.simpleMessage("正在中斷連線"),
    "discountedPriceLabel": MessageLookupByLibrary.simpleMessage("只要"),
    "dismissNewIpPreview": MessageLookupByLibrary.simpleMessage("關閉新 IP 預覽"),
    "dns": MessageLookupByLibrary.simpleMessage("DNS 防護"),
    "dnsDesc": MessageLookupByLibrary.simpleMessage("防止 DNS 外洩"),
    "doneBtn": MessageLookupByLibrary.simpleMessage("完成"),
    "duration": MessageLookupByLibrary.simpleMessage("期間"),
    "email": MessageLookupByLibrary.simpleMessage("電子郵件地址"),
    "emailIsNotValid": MessageLookupByLibrary.simpleMessage("電子郵件地址無效"),
    "emailIsRequired": MessageLookupByLibrary.simpleMessage("請輸入電子郵件地址"),
    "emailNotificationsSetting": MessageLookupByLibrary.simpleMessage("電子郵件通知"),
    "emailSentTo": m15,
    "en": MessageLookupByLibrary.simpleMessage("英文"),
    "es": MessageLookupByLibrary.simpleMessage("西班牙文"),
    "existingSubscriptionDesc": m16,
    "existingSubscriptionTitle": MessageLookupByLibrary.simpleMessage("你可以登出後改用你的電子郵件，或忽略這個警告"),
    "extendPlanOffer": m17,
    "failedToConnectError": m18,
    "failedToSubmitFeedback": MessageLookupByLibrary.simpleMessage("無法送出意見回饋，請再試一次。"),
    "failedToSubscribe": MessageLookupByLibrary.simpleMessage("訂閱時發生問題，請再試一次！"),
    "failedToVerifySubs": MessageLookupByLibrary.simpleMessage("我們無法驗證你最近一次的訂閱購買。請點選下方按鈕重新驗證。"),
    "favoriteIpAddAction": MessageLookupByLibrary.simpleMessage("加入最愛 IP"),
    "favoriteIpAddedToast": MessageLookupByLibrary.simpleMessage("已將 IP 加入最愛"),
    "favoriteIpLimitReached": MessageLookupByLibrary.simpleMessage("最愛 IP 已達上限。請先移除一個 IP，再儲存新的。"),
    "favoriteIpRemoveAction": MessageLookupByLibrary.simpleMessage("從最愛 IP 移除"),
    "favoriteIpRemovedToast": MessageLookupByLibrary.simpleMessage("已將 IP 從最愛移除"),
    "favoriteIpsDisclaimer": MessageLookupByLibrary.simpleMessage(
      "已儲存 IP 的可用狀態可能隨時間改變。你的最愛 IP 已無法使用，因此我們已為你連線至最近的可用地點。",
    ),
    "favoriteIpsEmptyBody": MessageLookupByLibrary.simpleMessage("連線後點一下連線卡片上的愛心，就能儲存 IP 方便快速使用。"),
    "favoriteIpsEmptyTitle": MessageLookupByLibrary.simpleMessage("還沒有最愛 IP"),
    "favoriteIpsLabel": MessageLookupByLibrary.simpleMessage("最愛 IP"),
    "favoriteIpsLockedBody": MessageLookupByLibrary.simpleMessage(
      "升級到 Plus 或 Pro，就能儲存好用的 IP，需要時隨時快速使用。",
    ),
    "favoriteIpsLockedTitle": MessageLookupByLibrary.simpleMessage("儲存最愛 IP"),
    "favoriteIpsNotAvailableOnPlan": MessageLookupByLibrary.simpleMessage("目前的方案不支援儲存 IP。"),
    "favoriteIpsTab": MessageLookupByLibrary.simpleMessage("最愛"),
    "favoriteIpsUnavailableHeading": MessageLookupByLibrary.simpleMessage("無法使用的 IP"),
    "favoriteIpsUpgradePlan": MessageLookupByLibrary.simpleMessage("升級方案"),
    "featureToggleMinVersionNotSatisfied": MessageLookupByLibrary.simpleMessage(
      "你的 App 版本過舊。請更新 App 後繼續使用。",
    ),
    "formValidationError": MessageLookupByLibrary.simpleMessage("表單資料無效。請檢查各欄位後再試一次。"),
    "fr": MessageLookupByLibrary.simpleMessage("法文"),
    "france": MessageLookupByLibrary.simpleMessage("法國"),
    "frequentDisconnectsReason": MessageLookupByLibrary.simpleMessage("經常斷線"),
    "fullPriceLabel": MessageLookupByLibrary.simpleMessage("原價："),
    "germany": MessageLookupByLibrary.simpleMessage("德國"),
    "getAPlanBtn": MessageLookupByLibrary.simpleMessage("選購方案"),
    "getNewIPAddress": MessageLookupByLibrary.simpleMessage("更換時取得新的 IP 位址"),
    "getSubscriptionModalDesc": MessageLookupByLibrary.simpleMessage("保護你的連線，立即享有私密瀏覽"),
    "getSubscriptionModalTitle": m19,
    "getSubscriptionPlanBtn": m20,
    "gettingIPAddress": MessageLookupByLibrary.simpleMessage("正在取得 IP 位址…"),
    "goBackButton": MessageLookupByLibrary.simpleMessage("返回"),
    "goToLoginBtn": MessageLookupByLibrary.simpleMessage("前往登入"),
    "hapticFeedbackSettingDesc": MessageLookupByLibrary.simpleMessage("連線、中斷連線和選取時震動"),
    "hapticFeedbackSettingLbl": MessageLookupByLibrary.simpleMessage("觸覺回饋"),
    "helpSupportLbl": MessageLookupByLibrary.simpleMessage("說明與支援"),
    "hi": MessageLookupByLibrary.simpleMessage("印地文"),
    "hiddenLbl": MessageLookupByLibrary.simpleMessage("已隱藏"),
    "highLatencyReason": MessageLookupByLibrary.simpleMessage("延遲高"),
    "highSpeed": MessageLookupByLibrary.simpleMessage("資料中心"),
    "homeLbl": MessageLookupByLibrary.simpleMessage("首頁"),
    "id": MessageLookupByLibrary.simpleMessage("印尼文"),
    "incorrectLocationReason": MessageLookupByLibrary.simpleMessage("地點不正確"),
    "incorrectMagicLink": MessageLookupByLibrary.simpleMessage("登入連結有誤，請再試一次。"),
    "ipAddressLbl": MessageLookupByLibrary.simpleMessage("IP 位址"),
    "ipDetails": MessageLookupByLibrary.simpleMessage("IP 詳細資料"),
    "ipPool": MessageLookupByLibrary.simpleMessage("IP 池"),
    "ipPoolLabel": m21,
    "ipRefreshExhaustedCity": m22,
    "ipRefreshExhaustedCountry": m23,
    "ipRefreshLimitReached": m24,
    "ipType": MessageLookupByLibrary.simpleMessage("IP 類型"),
    "ipTypeDataCenter": MessageLookupByLibrary.simpleMessage("資料中心 IP"),
    "ipTypeDataCenterDisclaimer": MessageLookupByLibrary.simpleMessage("資料中心 IP，針對速度與效能最佳化。"),
    "ipTypeDataCenterTab": MessageLookupByLibrary.simpleMessage("資料中心"),
    "ipTypeResidential": MessageLookupByLibrary.simpleMessage("住宅 IP"),
    "ipTypeResidentialDisclaimer": MessageLookupByLibrary.simpleMessage("由真實家庭提供。幾乎無法被偵測，但穩定性較低。"),
    "ipTypeResidentialTab": MessageLookupByLibrary.simpleMessage("住宅"),
    "ipTypeResidentialTooltipBody": MessageLookupByLibrary.simpleMessage(
      "住宅 IP 由真實的家用裝置提供，因此可用狀態可能隨時間改變。\n\n如果某個節點離線，App 會為你重新連線至最近的可用住宅 IP。",
    ),
    "ipTypeResidentialTooltipTitle": MessageLookupByLibrary.simpleMessage("為什麼我的 IP 會改變？"),
    "it": MessageLookupByLibrary.simpleMessage("義大利文"),
    "italy": MessageLookupByLibrary.simpleMessage("義大利"),
    "ja": MessageLookupByLibrary.simpleMessage("日文"),
    "keepSubscriptionBtn": MessageLookupByLibrary.simpleMessage("保留訂閱"),
    "killSwitch": MessageLookupByLibrary.simpleMessage("Kill switch"),
    "killSwitchDesc": MessageLookupByLibrary.simpleMessage("VPN 連線中斷時封鎖網路流量"),
    "languageSettingLbl": MessageLookupByLibrary.simpleMessage("語言"),
    "light": MessageLookupByLibrary.simpleMessage("淺色"),
    "linkCopied": MessageLookupByLibrary.simpleMessage("已將連結複製到剪貼簿！"),
    "linkExpires": MessageLookupByLibrary.simpleMessage("此連結會在 30 分鐘後失效，且只能使用一次。"),
    "location": MessageLookupByLibrary.simpleMessage("地點"),
    "locationItemCityCount": m25,
    "locationItemNodeCount": m26,
    "locationItemStatesCount": m27,
    "locationLbl": MessageLookupByLibrary.simpleMessage("地點"),
    "locationUnavailableAction": MessageLookupByLibrary.simpleMessage("連線至最近的 IP"),
    "locationUnavailableSubtitle": MessageLookupByLibrary.simpleMessage("連線至最近的 IP，或手動選擇"),
    "locationUnavailableTitle": m28,
    "locationsUpdateFailed": m29,
    "locationsUpdated": m30,
    "loginSessionExpired": MessageLookupByLibrary.simpleMessage("你的登入已逾時，請重新登入。"),
    "loginSignupLabel": MessageLookupByLibrary.simpleMessage("登入或註冊"),
    "logout": MessageLookupByLibrary.simpleMessage("登出"),
    "logoutConfirmationDesc": MessageLookupByLibrary.simpleMessage("你即將登出，確定嗎？"),
    "logoutConfirmationTitle": MessageLookupByLibrary.simpleMessage("登出"),
    "logoutVPNConnectedDesc": MessageLookupByLibrary.simpleMessage(
      "VPN 已開啟。如果繼續登出，你與 VPN 伺服器的連線將會中斷。",
    ),
    "lowLatencyReason": MessageLookupByLibrary.simpleMessage("延遲低"),
    "madridLbl": MessageLookupByLibrary.simpleMessage("西班牙馬德里 🇪🇸"),
    "malwareLbl": MessageLookupByLibrary.simpleMessage("惡意軟體"),
    "manageFavoriteIpsBtn": MessageLookupByLibrary.simpleMessage("管理"),
    "manageOnWebBtn": MessageLookupByLibrary.simpleMessage("到網站上管理"),
    "marketingConsentPopupDesc": MessageLookupByLibrary.simpleMessage(
      "想收到 Mysterium Network 寄送的最新消息、隱私小技巧和特別優惠電子郵件嗎？",
    ),
    "marketingConsentPopupTitle": MessageLookupByLibrary.simpleMessage("透過電子郵件掌握最新消息"),
    "month": MessageLookupByLibrary.simpleMessage("月"),
    "monthly": MessageLookupByLibrary.simpleMessage("每月"),
    "myIp": MessageLookupByLibrary.simpleMessage("我的 IP"),
    "navLocations": MessageLookupByLibrary.simpleMessage("地點"),
    "navMap": MessageLookupByLibrary.simpleMessage("地圖"),
    "navProducts": MessageLookupByLibrary.simpleMessage("產品"),
    "nextBilling": m31,
    "nextBillingDateLbl": MessageLookupByLibrary.simpleMessage("下次扣款日期："),
    "no": MessageLookupByLibrary.simpleMessage("否"),
    "noActiveSubsDesc": MessageLookupByLibrary.simpleMessage("你目前沒有有效的訂閱"),
    "noEmailApp": MessageLookupByLibrary.simpleMessage("你的裝置上沒有電子郵件 App。"),
    "noLocationsFound": MessageLookupByLibrary.simpleMessage("找不到地點"),
    "noServersAvailable": MessageLookupByLibrary.simpleMessage("沒有可用的伺服器"),
    "noServersAvailableSub": MessageLookupByLibrary.simpleMessage("網路連線發生問題，沒有可用的伺服器。請稍後再試。"),
    "noSubscriptionAction": MessageLookupByLibrary.simpleMessage("選購方案"),
    "noSubscriptionTitle": MessageLookupByLibrary.simpleMessage("目前沒有有效的方案"),
    "noneLbl": MessageLookupByLibrary.simpleMessage("無"),
    "notAvailableMsg": MessageLookupByLibrary.simpleMessage("無法使用"),
    "notNowBtn": MessageLookupByLibrary.simpleMessage("以後再說"),
    "notReadyToCancelTitle": MessageLookupByLibrary.simpleMessage("還沒準備好取消嗎？"),
    "nsfwLbl": MessageLookupByLibrary.simpleMessage("NSFW 與惡意軟體"),
    "onboardingStep1Desc": MessageLookupByLibrary.simpleMessage(
      "網站、追蹤器和公共 Wi-Fi 網路都看得到你的 IP 和所在位置。",
    ),
    "onboardingStep1Title": MessageLookupByLibrary.simpleMessage("你的連線毫無保護"),
    "onboardingStep2Desc": MessageLookupByLibrary.simpleMessage(
      "Mysterium VPN 會隱藏你的 IP、ISP 和所在位置，讓你真正私密地瀏覽。",
    ),
    "onboardingStep2Title": MessageLookupByLibrary.simpleMessage("一鍵隱藏你的真實身分"),
    "onboardingStep3Desc": MessageLookupByLibrary.simpleMessage(
      "使用住宅 IP，你的連線看起來很自然——不像一般的 VPN 流量。",
    ),
    "onboardingStep3Title": MessageLookupByLibrary.simpleMessage("VPN 不是每家都一樣"),
    "openEmailApp": MessageLookupByLibrary.simpleMessage("開啟電子郵件 App"),
    "openSystemSettingsBtn": MessageLookupByLibrary.simpleMessage("開啟系統設定"),
    "optional": MessageLookupByLibrary.simpleMessage("選填"),
    "or": MessageLookupByLibrary.simpleMessage("或"),
    "orSelectCountryManually": MessageLookupByLibrary.simpleMessage(
      "我們會為你連線至最佳伺服器——你也可以手動選擇國家/地區。",
    ),
    "otherReason": MessageLookupByLibrary.simpleMessage("其他…"),
    "pauseDurationRequiredError": MessageLookupByLibrary.simpleMessage("請選擇暫停期間。"),
    "pauseForMonths": m32,
    "pauseSubscriptionBtn": MessageLookupByLibrary.simpleMessage("暫停訂閱"),
    "pauseSubscriptionFailed": MessageLookupByLibrary.simpleMessage("無法暫停你的訂閱，請再試一次。"),
    "pauseSubscriptionInfoDesc": MessageLookupByLibrary.simpleMessage("每個計費週期只能暫停方案一次。"),
    "paused": MessageLookupByLibrary.simpleMessage("已暫停"),
    "pausedUntil": m33,
    "pendingTransactionMessage": MessageLookupByLibrary.simpleMessage(
      "你有一筆付款交易正在進行中。請先完成後再開始新的交易。",
    ),
    "perMonth": MessageLookupByLibrary.simpleMessage("月"),
    "pl": MessageLookupByLibrary.simpleMessage("波蘭文"),
    "planAlreadyPurchasedMsg": MessageLookupByLibrary.simpleMessage("一切就緒！你已啟用這個方案。"),
    "plan_2_years": MessageLookupByLibrary.simpleMessage("2 年方案"),
    "plan_2_years_basic": MessageLookupByLibrary.simpleMessage("Basic 2 年"),
    "plan_2_years_plus": MessageLookupByLibrary.simpleMessage("Plus 2 年"),
    "plan_2_years_pro": MessageLookupByLibrary.simpleMessage("Pro 2 年"),
    "plan_6_months": MessageLookupByLibrary.simpleMessage("6 個月方案"),
    "plan_monthly": MessageLookupByLibrary.simpleMessage("月繳方案"),
    "plan_monthly_basic": MessageLookupByLibrary.simpleMessage("Basic 月繳"),
    "plan_monthly_plus": MessageLookupByLibrary.simpleMessage("Plus 月繳"),
    "plan_monthly_pro": MessageLookupByLibrary.simpleMessage("Pro 月繳"),
    "plan_yearly": MessageLookupByLibrary.simpleMessage("年繳方案"),
    "plan_yearly_basic": MessageLookupByLibrary.simpleMessage("Basic 年繳"),
    "plan_yearly_plus": MessageLookupByLibrary.simpleMessage("Plus 年繳"),
    "plan_yearly_pro": MessageLookupByLibrary.simpleMessage("Pro 年繳"),
    "poland": MessageLookupByLibrary.simpleMessage("波蘭"),
    "preferences": MessageLookupByLibrary.simpleMessage("偏好設定"),
    "priceIncludesVat": MessageLookupByLibrary.simpleMessage("價格已含適用的加值稅（VAT）。"),
    "pricingPlanSeePlansBtn": MessageLookupByLibrary.simpleMessage("查看所有方案"),
    "privacyPolicy": MessageLookupByLibrary.simpleMessage("隱私權政策"),
    "processingPayment": MessageLookupByLibrary.simpleMessage("我們正在處理你的付款，馬上就好…"),
    "productsActivePlanWebSyncAlert": MessageLookupByLibrary.simpleMessage(
      "你已有有效的方案。請到網站上升級——變更會自動同步。",
    ),
    "productsAllPlansLbl": MessageLookupByLibrary.simpleMessage("所有方案："),
    "productsBasicDescription": MessageLookupByLibrary.simpleMessage("日常隱私必備"),
    "productsDuration1Month": MessageLookupByLibrary.simpleMessage("1 個月"),
    "productsDuration1Year": MessageLookupByLibrary.simpleMessage("1 年"),
    "productsDuration2Year": MessageLookupByLibrary.simpleMessage("2 年"),
    "productsExploreSubtitle": MessageLookupByLibrary.simpleMessage("探索方案與功能"),
    "productsManageSubtitle": MessageLookupByLibrary.simpleMessage("到網站上管理與升級"),
    "productsMaxPlanAlert": MessageLookupByLibrary.simpleMessage("你已在使用最高等級的方案。"),
    "productsNotAvailable": MessageLookupByLibrary.simpleMessage("目前沒有可用的產品，請稍後再試。"),
    "productsPlusDescription": MessageLookupByLibrary.simpleMessage("更多裝置、更多地點"),
    "productsProDescription": MessageLookupByLibrary.simpleMessage("為重度使用者提供最強防護"),
    "productsSubscribeWebAlert": MessageLookupByLibrary.simpleMessage("訂閱需在網站上管理。你的方案會自動同步到 App。"),
    "productsSubscribeWebSubtitle": MessageLookupByLibrary.simpleMessage("到網站上訂閱"),
    "productsTitle": MessageLookupByLibrary.simpleMessage("VPN 產品"),
    "protectedLbl": MessageLookupByLibrary.simpleMessage("已受保護"),
    "protocol": MessageLookupByLibrary.simpleMessage("通訊協定"),
    "protocolPickerSettingDesc": MessageLookupByLibrary.simpleMessage(
      "切換 VPN 通訊協定會中斷你的連線，之後需要重新連線。",
    ),
    "protocolPickerSettingTitle": MessageLookupByLibrary.simpleMessage("切換 VPN 通訊協定"),
    "pt": MessageLookupByLibrary.simpleMessage("葡萄牙文"),
    "ptBR": MessageLookupByLibrary.simpleMessage("巴西葡萄牙文"),
    "pushNotificationsConsentPopupDesc": MessageLookupByLibrary.simpleMessage(
      "接收新功能、實用小技巧和專屬優惠的通知——只送有用的消息。",
    ),
    "pushNotificationsConsentPopupTitle": MessageLookupByLibrary.simpleMessage("透過推播通知掌握最新消息"),
    "pushNotificationsSetting": MessageLookupByLibrary.simpleMessage("推播通知"),
    "pushNotificationsSettingDesc": MessageLookupByLibrary.simpleMessage("產品更新、小技巧和特別優惠"),
    "qaToolboxLbl": MessageLookupByLibrary.simpleMessage("QA Toolbox"),
    "quitAppConnectedDesc": MessageLookupByLibrary.simpleMessage(
      "你目前已連線。結束後會關閉 Mysterium VPN 並中斷 VPN 連線。",
    ),
    "quitAppDesc": MessageLookupByLibrary.simpleMessage("Mysterium VPN 將會關閉，並停止在背景執行。"),
    "quitAppTitle": MessageLookupByLibrary.simpleMessage("要結束 Mysterium VPN 嗎？"),
    "quitBtn": MessageLookupByLibrary.simpleMessage("結束"),
    "rateConnection": MessageLookupByLibrary.simpleMessage("你的連線狀況如何？"),
    "rateConnectionDislike": MessageLookupByLibrary.simpleMessage("哪裡不滿意？"),
    "rateConnectionLike": MessageLookupByLibrary.simpleMessage("哪裡滿意？"),
    "recentLocations": MessageLookupByLibrary.simpleMessage("最近使用的地點"),
    "redeemDiscountCode": MessageLookupByLibrary.simpleMessage("兌換折扣碼"),
    "redirectToLoginPage": MessageLookupByLibrary.simpleMessage("你的帳戶已成功刪除。系統會將你導向登入畫面。"),
    "refresh": MessageLookupByLibrary.simpleMessage("重新整理"),
    "refreshIP": MessageLookupByLibrary.simpleMessage("更換 IP"),
    "refreshIPAddress": MessageLookupByLibrary.simpleMessage("更換 IP 位址"),
    "refreshIn": m34,
    "refreshLocationsTooltip": m35,
    "renewsOn": m36,
    "resetAppDesc": MessageLookupByLibrary.simpleMessage("App 運作異常時可重設"),
    "resetAppDialogContent": MessageLookupByLibrary.simpleMessage(
      "如果繼續重設 App，你與 Mysterium VPN 的連線將會中斷。",
    ),
    "resetAppDialogTitle": MessageLookupByLibrary.simpleMessage("VPN 目前連線中"),
    "resetAppFailed": MessageLookupByLibrary.simpleMessage("無法重設 App，請再試一次。"),
    "resetAppSuccess": MessageLookupByLibrary.simpleMessage("App 已成功重設。"),
    "resetAppTitle": MessageLookupByLibrary.simpleMessage("重設 App"),
    "resetBtn": MessageLookupByLibrary.simpleMessage("重設"),
    "residential": MessageLookupByLibrary.simpleMessage("住宅"),
    "residentialCentreComparisonCardItem1": MessageLookupByLibrary.simpleMessage("看起來像真實使用者"),
    "residentialCentreComparisonCardItem2": MessageLookupByLibrary.simpleMessage("較難被偵測"),
    "residentialCentreComparisonCardItem3": MessageLookupByLibrary.simpleMessage("較少被封鎖"),
    "residentialCentreComparisonCardLbl": MessageLookupByLibrary.simpleMessage("住宅 IP"),
    "residentialEducationBlock1Body": MessageLookupByLibrary.simpleMessage(
      "住宅 IP 來自真實的家用裝置，讓你的流量看起來就像一般的上網活動。",
    ),
    "residentialEducationBlock1Title": MessageLookupByLibrary.simpleMessage("真實的家用裝置"),
    "residentialEducationBlock2Body": MessageLookupByLibrary.simpleMessage(
      "由於這些 IP 由真實裝置提供，部分節點偶爾可能會離線。",
    ),
    "residentialEducationBlock2Title": MessageLookupByLibrary.simpleMessage("可用狀態可能改變"),
    "residentialEducationBlock3Body": MessageLookupByLibrary.simpleMessage(
      "如果你目前的 IP 無法使用，App 會為你重新連線至最近的可用住宅 IP。",
    ),
    "residentialEducationBlock3Title": MessageLookupByLibrary.simpleMessage("自動重新連線"),
    "residentialEducationGotIt": MessageLookupByLibrary.simpleMessage("知道了"),
    "residentialEducationSubtitle": MessageLookupByLibrary.simpleMessage(
      "住宅 IP 和資料中心 IP 不一樣。以下是你需要知道的事。",
    ),
    "residentialEducationTitle": MessageLookupByLibrary.simpleMessage("住宅 IP 如何運作"),
    "residentialIpBadge": MessageLookupByLibrary.simpleMessage("住宅 IP"),
    "residentialIpsNotAvailableOnPlan": MessageLookupByLibrary.simpleMessage("目前的方案不支援住宅 IP。"),
    "resumeBtn": MessageLookupByLibrary.simpleMessage("恢復"),
    "resumeSubscriptionFailed": MessageLookupByLibrary.simpleMessage("無法恢復你的訂閱，請再試一次。"),
    "resumeSubscriptionPromptDesc": MessageLookupByLibrary.simpleMessage("你的訂閱會立即恢復。"),
    "resumeSubscriptionTitle": MessageLookupByLibrary.simpleMessage("要恢復訂閱嗎？"),
    "resumesOn": m37,
    "retryBtn": MessageLookupByLibrary.simpleMessage("重試"),
    "reviewLeaveReviewBtn": MessageLookupByLibrary.simpleMessage("留下評論"),
    "reviewPositiveTitle": MessageLookupByLibrary.simpleMessage("太好了！方便幫我們留個評論嗎？"),
    "reviewSatisfactionTitle": MessageLookupByLibrary.simpleMessage("你會推薦這個 App 給別人嗎？"),
    "searchForLocations": MessageLookupByLibrary.simpleMessage("搜尋地點"),
    "seePlansBtn": MessageLookupByLibrary.simpleMessage("查看方案"),
    "selectEmailApp": MessageLookupByLibrary.simpleMessage("選擇電子郵件 App 以繼續"),
    "semiAnnual": MessageLookupByLibrary.simpleMessage("每半年"),
    "sendAgain": m38,
    "serviceUnavailableError": MessageLookupByLibrary.simpleMessage("我們遇到暫時性的網路問題，請稍後再試。"),
    "settingManageBtn": MessageLookupByLibrary.simpleMessage("管理"),
    "settings": MessageLookupByLibrary.simpleMessage("設定"),
    "setupTunnerPermissionsDialogDesc": MessageLookupByLibrary.simpleMessage(
      "為了使用 Mysterium VPN，我們需要你允許安裝 VPN 設定檔。",
    ),
    "setupTunnerPermissionsDialogDisclaimer": MessageLookupByLibrary.simpleMessage(
      "你的匿名性受到保障。我們不會查看、收集或儲存你的任何瀏覽活動。",
    ),
    "setupTunnerPermissionsDialogTitle": MessageLookupByLibrary.simpleMessage("我們需要你的許可"),
    "signIn": MessageLookupByLibrary.simpleMessage("登入 Mysterium VPN"),
    "signInAbortedMsg": MessageLookupByLibrary.simpleMessage("已中止登入"),
    "signInBtn": MessageLookupByLibrary.simpleMessage("登入"),
    "signInDisclaimer": MessageLookupByLibrary.simpleMessage(
      "Mysterium VPN 不會記錄你的線上活動，也不會有任何紀錄與你、你的裝置、IP 位址或電子郵件相關聯。登入即表示你同意我們的",
    ),
    "sixMonths": MessageLookupByLibrary.simpleMessage("6 個月"),
    "skipBtn": MessageLookupByLibrary.simpleMessage("略過"),
    "somethingWentWrong": MessageLookupByLibrary.simpleMessage("發生錯誤，請再試一次！"),
    "stableConnectionReason": MessageLookupByLibrary.simpleMessage("連線穩定"),
    "status": MessageLookupByLibrary.simpleMessage("狀態"),
    "stayButton": MessageLookupByLibrary.simpleMessage("留下"),
    "stayOnAppBtn": MessageLookupByLibrary.simpleMessage("留在 App"),
    "submitBtn": MessageLookupByLibrary.simpleMessage("送出"),
    "subscribeOnWebBtn": MessageLookupByLibrary.simpleMessage("到網站上訂閱"),
    "subscriptionActive": MessageLookupByLibrary.simpleMessage("好消息！你的訂閱已經啟用。"),
    "subscriptionAllPlansBackToPlans": MessageLookupByLibrary.simpleMessage("返回方案"),
    "subscriptionAllPlansCompareAll": MessageLookupByLibrary.simpleMessage("比較所有功能"),
    "subscriptionAllPlansCurrentPlan": MessageLookupByLibrary.simpleMessage("目前方案"),
    "subscriptionAllPlansPurchase": MessageLookupByLibrary.simpleMessage("選購方案"),
    "subscriptionAllPlansTabMonth": MessageLookupByLibrary.simpleMessage("月繳"),
    "subscriptionAllPlansTabYear": MessageLookupByLibrary.simpleMessage("1 年"),
    "subscriptionAllPlansTitle": MessageLookupByLibrary.simpleMessage("所有方案"),
    "subscriptionAllPlansUpgrade": MessageLookupByLibrary.simpleMessage("升級你的方案"),
    "subscriptionOnboardingBoostProtectionDescription": MessageLookupByLibrary.simpleMessage(
      "探索 VPN 通訊協定、惡意軟體攔截等進階功能。",
    ),
    "subscriptionOnboardingBoostProtectionTitle": MessageLookupByLibrary.simpleMessage("強化你的防護"),
    "subscriptionOnboardingCancelTourLabel": MessageLookupByLibrary.simpleMessage("先略過"),
    "subscriptionOnboardingConnectDescription": MessageLookupByLibrary.simpleMessage(
      "我們會為你連線至最佳伺服器。",
    ),
    "subscriptionOnboardingConnectTitle": MessageLookupByLibrary.simpleMessage("連線以保護隱私"),
    "subscriptionOnboardingManagePlanDescription": MessageLookupByLibrary.simpleMessage(
      "依你的帳戶權限購買、升級或查看可用方案。",
    ),
    "subscriptionOnboardingManagePlanTitle": MessageLookupByLibrary.simpleMessage("管理你的方案"),
    "subscriptionOnboardingMapDesktopDescription": MessageLookupByLibrary.simpleMessage(
      "瀏覽地圖，或從側邊欄探索地點。",
    ),
    "subscriptionOnboardingMapDesktopTitle": MessageLookupByLibrary.simpleMessage("用你的方式探索地點"),
    "subscriptionOnboardingMapMobileDescription": MessageLookupByLibrary.simpleMessage(
      "瀏覽地圖選擇國家/地區，立即連線。",
    ),
    "subscriptionOnboardingMapMobileTitle": MessageLookupByLibrary.simpleMessage("從地圖連線"),
    "subscriptionOnboardingPromptDescription": MessageLookupByLibrary.simpleMessage(
      "熟悉改版後的 App，看看主要功能現在在哪裡。",
    ),
    "subscriptionOnboardingPromptTitle": MessageLookupByLibrary.simpleMessage("快速導覽"),
    "subscriptionOnboardingSearchDescription": MessageLookupByLibrary.simpleMessage(
      "用搜尋快速找到國家/地區、城市和伺服器。",
    ),
    "subscriptionOnboardingSearchTitle": MessageLookupByLibrary.simpleMessage("搜尋並更快連線"),
    "subscriptionOnboardingSetupCompleteDescription": MessageLookupByLibrary.simpleMessage(
      "選擇一個地點，開始更私密地瀏覽。",
    ),
    "subscriptionOnboardingSetupCompleteTitle": MessageLookupByLibrary.simpleMessage("設定完成"),
    "subscriptionOnboardingStartTourLabel": MessageLookupByLibrary.simpleMessage("開始導覽"),
    "subscriptionOnboardingVPNLocationsDesktopDescription": MessageLookupByLibrary.simpleMessage(
      "在同一處探索各個國家/地區和城市。",
    ),
    "subscriptionOnboardingVPNLocationsMobileDescription": MessageLookupByLibrary.simpleMessage(
      "在同一處探索國家/地區、城市、最近的連線和專用伺服器。",
    ),
    "subscriptionOnboardingVPNLocationsTitle": MessageLookupByLibrary.simpleMessage("瀏覽 VPN 地點"),
    "subscriptionPlanBestValue": MessageLookupByLibrary.simpleMessage("最划算"),
    "subscriptionPlanCityLevel": MessageLookupByLibrary.simpleMessage("可選擇城市"),
    "subscriptionPlanCityLevelDesc": MessageLookupByLibrary.simpleMessage(
      "地點控制比多數 VPN 更精確；多數 VPN 通常只能選擇整個國家或州。",
    ),
    "subscriptionPlanDevicesSecured": MessageLookupByLibrary.simpleMessage("可同時保護的裝置"),
    "subscriptionPlanDoubleVPN": MessageLookupByLibrary.simpleMessage("雙重 VPN"),
    "subscriptionPlanDoubleVPNDesc": MessageLookupByLibrary.simpleMessage(
      "多一層安全防護。讓你的網路流量經過兩台不同的 VPN 伺服器，資料加密兩次，並將你的 IP 位址隱藏在第二台伺服器之後",
    ),
    "subscriptionPlanMalwareBlocker": MessageLookupByLibrary.simpleMessage("惡意軟體攔截"),
    "subscriptionPlanMalwareBlockerDesc": MessageLookupByLibrary.simpleMessage(
      "在威脅接觸到你的裝置前加以攔截，在背景安靜運作，不會打擾你。",
    ),
    "subscriptionPlanMoneyBack": MessageLookupByLibrary.simpleMessage("7 天退款保證"),
    "subscriptionPlanNameBasic": MessageLookupByLibrary.simpleMessage("Basic"),
    "subscriptionPlanNamePlus": MessageLookupByLibrary.simpleMessage("Plus"),
    "subscriptionPlanNamePro": MessageLookupByLibrary.simpleMessage("Pro"),
    "subscriptionPlanPF1Basic": MessageLookupByLibrary.simpleMessage("同時保護 6 台裝置"),
    "subscriptionPlanPF1Plus": MessageLookupByLibrary.simpleMessage("同時保護 10 台裝置"),
    "subscriptionPlanPF2Basic": MessageLookupByLibrary.simpleMessage("支援 57 個國家/地區"),
    "subscriptionPlanPF2Plus": MessageLookupByLibrary.simpleMessage("支援 100 多個國家/地區"),
    "subscriptionPlanPF3Basic": MessageLookupByLibrary.simpleMessage("10 台伺服器"),
    "subscriptionPlanPF3Plus": MessageLookupByLibrary.simpleMessage("100 台伺服器"),
    "subscriptionPlanPF4Basic": MessageLookupByLibrary.simpleMessage("VPN 通訊協定"),
    "subscriptionPlanPF4Plus": MessageLookupByLibrary.simpleMessage("7,500 多個住宅 IP"),
    "subscriptionPlanPF5Plus": MessageLookupByLibrary.simpleMessage("VPN 通訊協定"),
    "subscriptionPlanPF6Plus": MessageLookupByLibrary.simpleMessage("可選擇城市"),
    "subscriptionPlanResidentialIPs": MessageLookupByLibrary.simpleMessage("住宅 IP"),
    "subscriptionPlanResidentialIPsDesc": MessageLookupByLibrary.simpleMessage(
      "讓你看起來像一般家庭使用者，可存取串流服務並避免被偵測為 VPN。",
    ),
    "subscriptionPlanSavePercent": m39,
    "subscriptionPlanSaveWith": m40,
    "subscriptionPlanServers": MessageLookupByLibrary.simpleMessage("伺服器"),
    "subscriptionPlanSupportedCountries": MessageLookupByLibrary.simpleMessage("支援的國家/地區"),
    "subscriptionPlanWireGuard": MessageLookupByLibrary.simpleMessage("VPN 通訊協定"),
    "subscriptionPlanWireGuardDesc": MessageLookupByLibrary.simpleMessage(
      "WireGuard - 速度快，最適合遊戲和串流\nOpenVPN - 可高度自訂，在其他通訊協定無法運作時仍可使用（Android 不支援）",
    ),
    "subscriptionProcessCanceled": MessageLookupByLibrary.simpleMessage("你尚未完成訂閱變更。"),
    "subscriptionResumed": MessageLookupByLibrary.simpleMessage("你的訂閱已重新啟用。"),
    "subscriptionUpgrade": MessageLookupByLibrary.simpleMessage("升級"),
    "subscriptionUpgradeCTA": m41,
    "subscriptionUpgradeModalDescription": MessageLookupByLibrary.simpleMessage(
      "即可使用 7,500 多個住宅 IP",
    ),
    "subscriptionUpgradeModalTitle": m42,
    "subscriptionUpgradeSeeAllPlans": MessageLookupByLibrary.simpleMessage("查看所有方案"),
    "subscriptionVerificationFailed": MessageLookupByLibrary.simpleMessage("重新驗證"),
    "subscripton": MessageLookupByLibrary.simpleMessage("訂閱"),
    "switchToLocationBtn": m43,
    "system": MessageLookupByLibrary.simpleMessage("系統"),
    "takeBackTheInternetLbl": MessageLookupByLibrary.simpleMessage("奪回網路主導權。"),
    "termsAndConditions": MessageLookupByLibrary.simpleMessage("條款與細則"),
    "termsConditionsAcceptBtn": MessageLookupByLibrary.simpleMessage("接受"),
    "termsConditionsAcceptingBtn": MessageLookupByLibrary.simpleMessage("正在接受"),
    "termsConditionsCheckingBtn": MessageLookupByLibrary.simpleMessage("正在檢查更新"),
    "termsConditionsLoadFailureContent": MessageLookupByLibrary.simpleMessage(
      "必須先載入更新後的條款與細則供你閱讀，才能接受。請再試一次。",
    ),
    "termsConditionsLoadFailureTitle": MessageLookupByLibrary.simpleMessage("無法載入條款與細則"),
    "termsConditionsLoading": MessageLookupByLibrary.simpleMessage("正在載入條款與細則"),
    "termsConditionsLoadingBtn": MessageLookupByLibrary.simpleMessage("正在載入內容"),
    "termsConditionsSaveFailureContent": MessageLookupByLibrary.simpleMessage(
      "接受更新後的條款與細則時發生問題。請再試一次，才能繼續使用 Mysterium VPN。",
    ),
    "termsConditionsSaveFailureTitle": MessageLookupByLibrary.simpleMessage("無法儲存你的同意"),
    "termsConditionsUpdatedSubtitle": MessageLookupByLibrary.simpleMessage(
      "我們更新了條款與細則。請閱讀並接受更新後的條款，以繼續使用 Mysterium VPN。",
    ),
    "termsConditionsUpdatedTitle": MessageLookupByLibrary.simpleMessage("我們的條款與細則已變更"),
    "title": MessageLookupByLibrary.simpleMessage("先生，你好"),
    "toManyRequestsErrorMsg": MessageLookupByLibrary.simpleMessage("要求次數過多，請稍後再試。"),
    "tokenAlreadyUsed": MessageLookupByLibrary.simpleMessage("權杖已使用過，請再試一次。\n"),
    "tooManyConnectionsBannerCTADisconnect": MessageLookupByLibrary.simpleMessage("中斷連線"),
    "tooManyConnectionsBannerCTAReconnect": MessageLookupByLibrary.simpleMessage("重新連線"),
    "tooManyConnectionsBannerDesc": MessageLookupByLibrary.simpleMessage(
      "你的帳戶已達 6 台連線裝置的上限。如要繼續使用 VPN，請點選重新連線。",
    ),
    "tooManyConnectionsBannerDescConnected": MessageLookupByLibrary.simpleMessage(
      "你的帳戶已達 6 台連線裝置的上限。如要繼續使用 VPN，請點選中斷連線後再試一次。",
    ),
    "tooManyConnectionsBannerTitle": MessageLookupByLibrary.simpleMessage("你的連線已中斷"),
    "topLocations": MessageLookupByLibrary.simpleMessage("熱門地點"),
    "tr": MessageLookupByLibrary.simpleMessage("土耳其文"),
    "tryAgainBtn": MessageLookupByLibrary.simpleMessage("再試一次"),
    "tryAnotherLocation": MessageLookupByLibrary.simpleMessage("試著搜尋其他地點"),
    "tunnelDegradedDesc": MessageLookupByLibrary.simpleMessage(
      "你目前連線的 IP 可能有問題。可以試著更換 IP，或關閉此視窗並選擇其他國家/地區。",
    ),
    "tunnelDegradedDescNoRefresh": MessageLookupByLibrary.simpleMessage(
      "你目前連線的 IP 可能有問題。這個地點沒有其他可用的 IP——請關閉此視窗並選擇其他國家/地區。",
    ),
    "tunnelDegradedRefresh": MessageLookupByLibrary.simpleMessage("更換 IP"),
    "tunnelDegradedTitle": MessageLookupByLibrary.simpleMessage("連線品質可能下降"),
    "tunnelNoNetwork": MessageLookupByLibrary.simpleMessage("偵測不到網路連線。"),
    "tunnelPermissionRequired": MessageLookupByLibrary.simpleMessage("你必須授予權限，才能啟動 VPN 通道。"),
    "tunnelSetupError": MessageLookupByLibrary.simpleMessage("設定通道時發生錯誤"),
    "typeDelete": m44,
    "typeFeedback": MessageLookupByLibrary.simpleMessage("在這裡輸入你的意見…"),
    "udpBlockedConfirm": MessageLookupByLibrary.simpleMessage("切換至 OpenVPN"),
    "udpBlockedDesc": MessageLookupByLibrary.simpleMessage(
      "這個網路似乎封鎖了 WireGuard。OpenVPN 使用不同的連線方式，通常可以在這裡使用。要立即切換嗎？",
    ),
    "udpBlockedSwitched": MessageLookupByLibrary.simpleMessage("已切換至 OpenVPN。你隨時可以在「設定」中變更。"),
    "udpBlockedTitle": MessageLookupByLibrary.simpleMessage("WireGuard 連線遭到封鎖"),
    "ukraine": MessageLookupByLibrary.simpleMessage("烏克蘭"),
    "unableToConnectToPaymentProcesor": MessageLookupByLibrary.simpleMessage("無法連線至付款處理服務！請再試一次。"),
    "unauthenticatedBannerTitle": MessageLookupByLibrary.simpleMessage("你尚未登入"),
    "unauthenticatedSettingSubtitle": MessageLookupByLibrary.simpleMessage("登入以存取你的帳戶並解鎖所有功能"),
    "unauthenticatedSettingTitle": MessageLookupByLibrary.simpleMessage("你尚未登入"),
    "undo": MessageLookupByLibrary.simpleMessage("復原"),
    "unprotectedLbl": MessageLookupByLibrary.simpleMessage("未受保護"),
    "unstableSpeedReason": MessageLookupByLibrary.simpleMessage("速度不穩定"),
    "updateBtn": MessageLookupByLibrary.simpleMessage("更新"),
    "updateCurrentVersionLbl": MessageLookupByLibrary.simpleMessage("你的版本"),
    "updateDownloadStarted": MessageLookupByLibrary.simpleMessage("已開始下載。開啟檔案即可安裝更新。"),
    "updateRequiredTitle": MessageLookupByLibrary.simpleMessage("需要更新"),
    "updateRequiredVersionLbl": MessageLookupByLibrary.simpleMessage("必要版本"),
    "userIntentBestSpeed": MessageLookupByLibrary.simpleMessage("最佳速度"),
    "userIntentBestSpeedDesc": MessageLookupByLibrary.simpleMessage("連線至速度最快的可用伺服器，取得最佳效能"),
    "userIntentLabel": MessageLookupByLibrary.simpleMessage("專用伺服器"),
    "userIntentLowLatency": MessageLookupByLibrary.simpleMessage("低延遲"),
    "userIntentLowLatencyDesc": MessageLookupByLibrary.simpleMessage("自動為你連線至最近的伺服器，存取穩定可靠"),
    "userIntentMaxPrivacy": MessageLookupByLibrary.simpleMessage("最高隱私"),
    "userIntentMaxPrivacyDesc": MessageLookupByLibrary.simpleMessage("依國家/地區取得言論自由與速度條件最佳的伺服器"),
    "userIntentNearestLocation": MessageLookupByLibrary.simpleMessage("最近的地點"),
    "userIntentNearestLocationDesc": MessageLookupByLibrary.simpleMessage(
      "依你目前的位置，為你連線至最近的可用 VPN IP，取得最佳速度與效能",
    ),
    "userIntentP2P": MessageLookupByLibrary.simpleMessage("P2P"),
    "userIntentP2PDesc": MessageLookupByLibrary.simpleMessage("為安全的加密貨幣交易、檔案分享、遊戲伺服器架設和通訊挑選最佳伺服器"),
    "userIntentStreaming": MessageLookupByLibrary.simpleMessage("Streaming"),
    "userIntentStreamingDesc": MessageLookupByLibrary.simpleMessage("觀看各地區平台上你喜愛的節目和電影"),
    "viewAllFeaturesBtn": MessageLookupByLibrary.simpleMessage("查看所有功能"),
    "viewLessBtn": MessageLookupByLibrary.simpleMessage("收合"),
    "vodafoneLbl": MessageLookupByLibrary.simpleMessage("Vodafone Iberia"),
    "vpnDetails": MessageLookupByLibrary.simpleMessage("VPN 詳細資料"),
    "vpnIp": MessageLookupByLibrary.simpleMessage("VPN IP"),
    "vpnProtocolSettingLbl": MessageLookupByLibrary.simpleMessage("VPN 通訊協定"),
    "year": MessageLookupByLibrary.simpleMessage("年"),
    "yearly": MessageLookupByLibrary.simpleMessage("每年"),
    "yes": MessageLookupByLibrary.simpleMessage("是"),
    "zh": MessageLookupByLibrary.simpleMessage("簡體中文"),
    "zhTW": MessageLookupByLibrary.simpleMessage("繁體中文"),
  };
}
