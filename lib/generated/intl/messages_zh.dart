// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a zh locale. All the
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
  String get localeName => 'zh';

  static String m0(date) => "可用至 ${date}";

  static String m1(store) => "你已通过 ${store} 付费订阅。请在 ${store} 中管理。";

  static String m2(amount, period) => "${amount} /${period}";

  static String m3(amount, period) => "${amount}/月 — 按${period}计费";

  static String m4(duration) => "+${duration}";

  static String m5(count) => "${Intl.plural(count, zero: '赠送 ${count} 天', other: '赠送 ${count} 天')}";

  static String m6(duration, interval) => "你的首个订阅周期包含${duration}。之后，套餐将每 ${interval} 按标准价格续订。";

  static String m7(duration) => "你的首个订阅周期包含${duration}。之后，套餐将按标准价格续订。";

  static String m8(duration) => "你的订阅周期包含${duration}。";

  static String m9(count) =>
      "${Intl.plural(count, zero: '赠送 ${count} 个月', other: '赠送 ${count} 个月')}";

  static String m10(count) =>
      "${Intl.plural(count, zero: '赠送 ${count} 周', other: '赠送 ${count} 周')}";

  static String m11(count) =>
      "${Intl.plural(count, zero: '赠送 ${count} 年', other: '赠送 ${count} 年')}";

  static String m12(count) => "${Intl.plural(count, zero: '${count} 个月', other: '${count} 个月')}";

  static String m13(location) => "连接到 ${location}";

  static String m14(couponCode) => "${couponCode} 已复制到剪贴板！";

  static String m15(version) => "${version} 是最新版本";

  static String m16(version) => "已安装 ${version}，有新版本可用";

  static String m17(ms) => "${ms} 毫秒";

  static String m18(email) => "我们已向 ${email} 发送了一封电子邮件";

  static String m19(email) => "你可能已使用“${email}”购买了付费订阅";

  static String m20(count, price) =>
      "${Intl.plural(count, zero: '支付 ${price}，将套餐延长 ${count} 天', other: '支付 ${price}，将套餐延长 ${count} 天')}";

  static String m21(errorCode) => "连接失败。请重试 [错误：${errorCode}]";

  static String m22(plan) => "获取 ${plan}";

  static String m23(plan) => "获取 ${plan} 套餐";

  static String m24(count) => "IP 池：${count}";

  static String m25(location) => "${location} 没有其他可用的 IP。请选择其他国家/地区或城市，下次即可获得不同的 IP。";

  static String m26(location) => "${location} 没有其他可用的 IP。请选择其他国家/地区，下次即可获得不同的 IP。";

  static String m27(time) => "你已达到 IP 刷新上限。${time} 后可再次请求新的 IP。";

  static String m28(count) => "${Intl.plural(count, zero: '${count} 个城市', other: '${count} 个城市')}";

  static String m29(count) =>
      "${Intl.plural(count, zero: '${count} 个 IP', other: '${count} 个 IP')}";

  static String m30(count) => "${Intl.plural(count, zero: '${count} 个州', other: '${count} 个州')}";

  static String m31(location) => "${location} 当前不可用";

  static String m32(location) => "无法更新 ${location}";

  static String m33(location) => "${location} 已更新";

  static String m34(date) => "下次计费：${date}";

  static String m35(count) =>
      "${Intl.plural(count, zero: '暂停 ${count} 个月', other: '暂停 ${count} 个月')}";

  static String m36(date) => "已暂停至 ${date}";

  static String m37(time) => "${time} 后可刷新";

  static String m38(location) => "刷新 ${location}";

  static String m39(date) => "${date} 续订";

  static String m40(date) => "${date} 恢复";

  static String m41(count) => "${Intl.plural(count, zero: '重新发送', other: '重新发送 (${count})')}";

  static String m42(percent) => "节省 ${percent}%";

  static String m43(percent, planId) => "选择 ${planId} 套餐可节省 ${percent}%";

  static String m44(plan) => "升级到 ${plan}";

  static String m45(plan) => "升级到 ${plan} 套餐";

  static String m46(location) => "切换到 ${location}";

  static String m47(word) => "输入 ${word}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "LoggingYouIn": MessageLookupByLibrary.simpleMessage("正在为你登录…"),
    "acceptOfferBtn": MessageLookupByLibrary.simpleMessage("接受优惠"),
    "accessAvailableUntilLbl": MessageLookupByLibrary.simpleMessage("可用至："),
    "accessBlockedSitesReason": MessageLookupByLibrary.simpleMessage("无法访问被屏蔽的网站"),
    "accessUntil": m0,
    "account": MessageLookupByLibrary.simpleMessage("账户"),
    "accountSuccessfullyDeleted": MessageLookupByLibrary.simpleMessage("账户已删除"),
    "activeSubsPaidVia": m1,
    "allLocations": MessageLookupByLibrary.simpleMessage("所有地点"),
    "allowBtn": MessageLookupByLibrary.simpleMessage("允许"),
    "allowNotificationsBtn": MessageLookupByLibrary.simpleMessage("允许通知"),
    "allowPushNotificationsBtn": MessageLookupByLibrary.simpleMessage("允许通知"),
    "and": MessageLookupByLibrary.simpleMessage(" 和 "),
    "appUpdateAvailableDesc": MessageLookupByLibrary.simpleMessage("新版本已上线！立即更新，获取最新功能和改进。"),
    "appUpdateAvailableSetting": MessageLookupByLibrary.simpleMessage("有可用更新！"),
    "appUpdateAvailableTitle": MessageLookupByLibrary.simpleMessage("有可用更新"),
    "appearanceSettingLbl": MessageLookupByLibrary.simpleMessage("外观"),
    "ar": MessageLookupByLibrary.simpleMessage("阿拉伯语"),
    "austria": MessageLookupByLibrary.simpleMessage("奥地利"),
    "authenticationFailed": MessageLookupByLibrary.simpleMessage("无法登录。请重试。"),
    "back": MessageLookupByLibrary.simpleMessage("返回"),
    "backToSettingsLbl": MessageLookupByLibrary.simpleMessage("返回设置"),
    "berlinLbl": MessageLookupByLibrary.simpleMessage("德国柏林 🇩🇪"),
    "billedInTotal": m2,
    "billedPerMonth": m3,
    "blockerSettingLbl": MessageLookupByLibrary.simpleMessage("拦截器"),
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
    "bypassRestrictionsReason": MessageLookupByLibrary.simpleMessage("绕过限制"),
    "cancelBtn": MessageLookupByLibrary.simpleMessage("取消"),
    "cancelDisconnects": MessageLookupByLibrary.simpleMessage("断开连接"),
    "cancelDowntimes": MessageLookupByLibrary.simpleMessage("停机时间"),
    "cancelError7040": MessageLookupByLibrary.simpleMessage("错误 7040"),
    "cancelLatency": MessageLookupByLibrary.simpleMessage("延迟"),
    "cancelMissingFeatures": MessageLookupByLibrary.simpleMessage("缺失功能"),
    "cancelSpeed": MessageLookupByLibrary.simpleMessage("速度"),
    "cancelSubscriptionPromptDesc": MessageLookupByLibrary.simpleMessage("确定要取消订阅吗？"),
    "cancelSubscriptionTitle": MessageLookupByLibrary.simpleMessage("取消订阅"),
    "cancelSubscriptionWarningDesc": MessageLookupByLibrary.simpleMessage(
      "你的订阅将被取消。在访问到期前，你仍可继续使用 Mysterium VPN。",
    ),
    "cancelSurveyTellUsMoreHint": MessageLookupByLibrary.simpleMessage("告诉我们更多（可选）"),
    "cancelSurveyTitle": MessageLookupByLibrary.simpleMessage("取消原因"),
    "cancelTooExpensive": MessageLookupByLibrary.simpleMessage("太贵了"),
    "cancelUnableToAccessBlockedSites": MessageLookupByLibrary.simpleMessage("无法访问被屏蔽的网站"),
    "cancelUsabilityIssues": MessageLookupByLibrary.simpleMessage("可用性问题"),
    "cancelYourSubsMess": MessageLookupByLibrary.simpleMessage("删除账户前，请先在 App Store 订阅中取消你的订阅。"),
    "cancellationDateLbl": MessageLookupByLibrary.simpleMessage("取消日期："),
    "cancelled": MessageLookupByLibrary.simpleMessage("已取消"),
    "changeIpOnReconnect": MessageLookupByLibrary.simpleMessage("重新连接时更换 IP"),
    "changeIpOnReconnectDesc": MessageLookupByLibrary.simpleMessage("每次连接时使用不同的 IP"),
    "checkSubsStatusFailedDesc": MessageLookupByLibrary.simpleMessage("我们无法获取你的套餐信息。"),
    "checkSubsStatusFailedTitle": MessageLookupByLibrary.simpleMessage("套餐信息不可用"),
    "checkSubsStatusTitle": MessageLookupByLibrary.simpleMessage("正在获取套餐信息…"),
    "checkYourEmail": MessageLookupByLibrary.simpleMessage("查看你的电子邮件"),
    "cityIpsNotAvailableOnPlan": MessageLookupByLibrary.simpleMessage("当前套餐不支持城市级 IP。"),
    "clearSearchBtn": MessageLookupByLibrary.simpleMessage("清除搜索"),
    "closeBtn": MessageLookupByLibrary.simpleMessage("关闭"),
    "communicationLbl": MessageLookupByLibrary.simpleMessage("通讯"),
    "communicationLblDesktop": MessageLookupByLibrary.simpleMessage("通讯"),
    "completeBtn": MessageLookupByLibrary.simpleMessage("完成"),
    "confirm": MessageLookupByLibrary.simpleMessage("确认"),
    "connect": MessageLookupByLibrary.simpleMessage("连接"),
    "connectBestServer": MessageLookupByLibrary.simpleMessage("最佳服务器"),
    "connectToLocationBtn": m13,
    "connected": MessageLookupByLibrary.simpleMessage("已连接"),
    "connectedSince": MessageLookupByLibrary.simpleMessage("已连接时长"),
    "connecting": MessageLookupByLibrary.simpleMessage("正在连接"),
    "connectingToPaymentProcesor": MessageLookupByLibrary.simpleMessage("正在连接支付处理器…"),
    "connection": MessageLookupByLibrary.simpleMessage("连接"),
    "connectionDetails": MessageLookupByLibrary.simpleMessage("连接详情"),
    "connectionSettingLbl": MessageLookupByLibrary.simpleMessage("连接与保护"),
    "connectionTimeout": MessageLookupByLibrary.simpleMessage("连接超时。请稍后重试。若问题持续，请联系支持团队"),
    "consistentSpeedReason": MessageLookupByLibrary.simpleMessage("速度稳定"),
    "consumeLink": MessageLookupByLibrary.simpleMessage("它只能在发出请求的设备上使用——请点击电子邮件中的链接继续。"),
    "continueBtn": MessageLookupByLibrary.simpleMessage("继续"),
    "continueCancellationOnWebDesc": MessageLookupByLibrary.simpleMessage(
      "你将被跳转到 Mysterium VPN 网站以完成取消。",
    ),
    "continueCancellationOnWebTitle": MessageLookupByLibrary.simpleMessage("在网页上继续取消"),
    "continueToCancelBtn": MessageLookupByLibrary.simpleMessage("继续取消"),
    "continueToWebBtn": MessageLookupByLibrary.simpleMessage("前往网站"),
    "continueWithApple": MessageLookupByLibrary.simpleMessage("使用 Apple 继续"),
    "continueWithEmail": MessageLookupByLibrary.simpleMessage("使用电子邮件继续"),
    "continueWithGoogle": MessageLookupByLibrary.simpleMessage("使用 Google 继续"),
    "copyLink": MessageLookupByLibrary.simpleMessage("复制链接并粘贴到浏览器中"),
    "couponCodeCopied": m14,
    "dark": MessageLookupByLibrary.simpleMessage("深色"),
    "dataCentreComparisonCardItem1": MessageLookupByLibrary.simpleMessage("易被检测"),
    "dataCentreComparisonCardItem2": MessageLookupByLibrary.simpleMessage("常被网站屏蔽"),
    "dataCentreComparisonCardItem3": MessageLookupByLibrary.simpleMessage("隐私性较低"),
    "dataCentreComparisonCardLbl": MessageLookupByLibrary.simpleMessage("数据中心 IP"),
    "dataCentreComparisonCardTitle": MessageLookupByLibrary.simpleMessage("大多数 VPN"),
    "datacenterIpBadge": MessageLookupByLibrary.simpleMessage("数据中心 IP"),
    "de": MessageLookupByLibrary.simpleMessage("德语"),
    "deleteAccount": MessageLookupByLibrary.simpleMessage("删除账户"),
    "deleteAccountQuestion": MessageLookupByLibrary.simpleMessage("删除账户？"),
    "deleteBtn": MessageLookupByLibrary.simpleMessage("删除"),
    "deviceLimitReachedDesc": MessageLookupByLibrary.simpleMessage(
      "你已达到连接设备数量上限。要添加新设备，请先从账户中移除现有设备。",
    ),
    "deviceLimitReachedOpenDashboard": MessageLookupByLibrary.simpleMessage("打开控制台"),
    "deviceLimitReachedTitle": MessageLookupByLibrary.simpleMessage("已达设备上限"),
    "diagnosticsAllGood": MessageLookupByLibrary.simpleMessage("一切正常"),
    "diagnosticsAllowed": MessageLookupByLibrary.simpleMessage("已允许"),
    "diagnosticsApi": MessageLookupByLibrary.simpleMessage("Mysterium VPN 服务"),
    "diagnosticsApiError": MessageLookupByLibrary.simpleMessage("返回了错误。请稍后重试。"),
    "diagnosticsApiUnreachable": MessageLookupByLibrary.simpleMessage("无法访问。请稍后重试或换个网络。"),
    "diagnosticsAppSection": MessageLookupByLibrary.simpleMessage("应用与账户"),
    "diagnosticsAppVersion": MessageLookupByLibrary.simpleMessage("应用版本"),
    "diagnosticsAppVersionLatest": m15,
    "diagnosticsAppVersionOutdated": m16,
    "diagnosticsClock": MessageLookupByLibrary.simpleMessage("日期和时间"),
    "diagnosticsClockRight": MessageLookupByLibrary.simpleMessage("正确"),
    "diagnosticsClockWrong": MessageLookupByLibrary.simpleMessage("设备时间不正确。请开启自动设置日期和时间。"),
    "diagnosticsContactSupportBtn": MessageLookupByLibrary.simpleMessage("联系支持"),
    "diagnosticsCopyReportBtn": MessageLookupByLibrary.simpleMessage("复制报告"),
    "diagnosticsDns": MessageLookupByLibrary.simpleMessage("域名解析 (DNS)"),
    "diagnosticsDnsDown": MessageLookupByLibrary.simpleMessage("无法解析我们的地址。请尝试其他网络或 DNS 服务器。"),
    "diagnosticsInternet": MessageLookupByLibrary.simpleMessage("互联网连接"),
    "diagnosticsInternetDown": MessageLookupByLibrary.simpleMessage("没有连接。请检查 Wi-Fi 或移动数据。"),
    "diagnosticsIssuesFound": MessageLookupByLibrary.simpleMessage("有些项目需要你留意"),
    "diagnosticsLatency": m17,
    "diagnosticsLbl": MessageLookupByLibrary.simpleMessage("诊断"),
    "diagnosticsLiveUpdates": MessageLookupByLibrary.simpleMessage("实时更新"),
    "diagnosticsLiveUpdatesDown": MessageLookupByLibrary.simpleMessage("未连接。应用仍可使用，但更改可能会延迟显示。"),
    "diagnosticsNetworkSection": MessageLookupByLibrary.simpleMessage("网络"),
    "diagnosticsNotChecked": MessageLookupByLibrary.simpleMessage("无法检查"),
    "diagnosticsNotificationsOff": MessageLookupByLibrary.simpleMessage("已在系统设置中关闭"),
    "diagnosticsOtherVpn": MessageLookupByLibrary.simpleMessage("其他 VPN 应用"),
    "diagnosticsOtherVpnOn": MessageLookupByLibrary.simpleMessage("似乎有其他 VPN 正在运行。请先将其关闭再连接。"),
    "diagnosticsReportCopied": MessageLookupByLibrary.simpleMessage("报告已复制。请粘贴到发给支持团队的消息中。"),
    "diagnosticsReportNote": MessageLookupByLibrary.simpleMessage("报告不包含你的 IP 地址和邮箱。"),
    "diagnosticsRunAgainBtn": MessageLookupByLibrary.simpleMessage("重新检查"),
    "diagnosticsRunning": MessageLookupByLibrary.simpleMessage("正在检查…"),
    "diagnosticsSignedIn": MessageLookupByLibrary.simpleMessage("已登录"),
    "diagnosticsSignedOut": MessageLookupByLibrary.simpleMessage("未登录"),
    "diagnosticsSubscriptionActive": MessageLookupByLibrary.simpleMessage("有效"),
    "diagnosticsTunnel": MessageLookupByLibrary.simpleMessage("VPN 连接"),
    "diagnosticsTunnelBypassed": MessageLookupByLibrary.simpleMessage("部分流量可能未经过 VPN。请断开后重新连接。"),
    "diagnosticsTunnelNoTraffic": MessageLookupByLibrary.simpleMessage(
      "已连接，但没有流量通过。请刷新 IP 或选择其他地点。",
    ),
    "diagnosticsTunnelOff": MessageLookupByLibrary.simpleMessage("未连接"),
    "diagnosticsUdp": MessageLookupByLibrary.simpleMessage("UDP 流量"),
    "diagnosticsUdpBlocked": MessageLookupByLibrary.simpleMessage(
      "UDP 没有响应。WireGuard 需要 UDP，请尝试其他协议或网络。",
    ),
    "diagnosticsUdpBlockedUnused": MessageLookupByLibrary.simpleMessage("UDP 没有响应。你当前的协议不需要它。"),
    "diagnosticsVpnPermission": MessageLookupByLibrary.simpleMessage("VPN 权限"),
    "diagnosticsVpnPermissionMissing": MessageLookupByLibrary.simpleMessage("缺少权限。请点按“连接”并同意系统请求。"),
    "diagnosticsVpnSection": MessageLookupByLibrary.simpleMessage("VPN"),
    "diagnosticsWorking": MessageLookupByLibrary.simpleMessage("正常"),
    "disconnect": MessageLookupByLibrary.simpleMessage("断开连接"),
    "disconnected": MessageLookupByLibrary.simpleMessage("已断开连接"),
    "disconnecting": MessageLookupByLibrary.simpleMessage("正在断开连接"),
    "discountedPriceLabel": MessageLookupByLibrary.simpleMessage("仅需"),
    "dismissNewIpPreview": MessageLookupByLibrary.simpleMessage("关闭新 IP 预览"),
    "dns": MessageLookupByLibrary.simpleMessage("DNS 保护"),
    "dnsDesc": MessageLookupByLibrary.simpleMessage("防止 DNS 泄漏"),
    "doneBtn": MessageLookupByLibrary.simpleMessage("完成"),
    "duration": MessageLookupByLibrary.simpleMessage("时长"),
    "email": MessageLookupByLibrary.simpleMessage("电子邮件地址"),
    "emailIsNotValid": MessageLookupByLibrary.simpleMessage("电子邮件地址无效"),
    "emailIsRequired": MessageLookupByLibrary.simpleMessage("电子邮件地址为必填项"),
    "emailNotificationsSetting": MessageLookupByLibrary.simpleMessage("电子邮件通知"),
    "emailSentTo": m18,
    "en": MessageLookupByLibrary.simpleMessage("英语"),
    "es": MessageLookupByLibrary.simpleMessage("西班牙语"),
    "existingSubscriptionDesc": m19,
    "existingSubscriptionTitle": MessageLookupByLibrary.simpleMessage("你可以登出并改用你的电子邮件，或忽略此警告"),
    "extendPlanOffer": m20,
    "failedToConnectError": m21,
    "failedToSubmitFeedback": MessageLookupByLibrary.simpleMessage("反馈提交失败。请重试。"),
    "failedToSubscribe": MessageLookupByLibrary.simpleMessage("你的订阅出现问题。请重试！"),
    "failedToVerifySubs": MessageLookupByLibrary.simpleMessage("我们无法验证你上次的订阅购买。请点击下方按钮重试。"),
    "favoriteIpAddAction": MessageLookupByLibrary.simpleMessage("加入收藏的 IP"),
    "favoriteIpAddedToast": MessageLookupByLibrary.simpleMessage("已将 IP 加入收藏"),
    "favoriteIpLimitReached": MessageLookupByLibrary.simpleMessage("收藏 IP 已达上限。请移除一个 IP 后再保存新的。"),
    "favoriteIpRemoveAction": MessageLookupByLibrary.simpleMessage("从收藏的 IP 中移除"),
    "favoriteIpRemovedToast": MessageLookupByLibrary.simpleMessage("已将 IP 从收藏中移除"),
    "favoriteIpUnavailableError": MessageLookupByLibrary.simpleMessage("此收藏 IP 已不可用。"),
    "favoriteIpsDisclaimer": MessageLookupByLibrary.simpleMessage(
      "已保存 IP 的可用性可能会随时间变化。你的收藏 IP 已不可用，因此我们为你连接了最近的可用位置。",
    ),
    "favoriteIpsEmptyBody": MessageLookupByLibrary.simpleMessage("连接后点按连接卡片上的爱心，即可保存 IP 以便快速访问。"),
    "favoriteIpsEmptyTitle": MessageLookupByLibrary.simpleMessage("暂无收藏的 IP"),
    "favoriteIpsLabel": MessageLookupByLibrary.simpleMessage("收藏的 IP"),
    "favoriteIpsLockedBody": MessageLookupByLibrary.simpleMessage(
      "升级到 Plus 或 Pro，即可保存适合你的 IP，随时快速使用。",
    ),
    "favoriteIpsLockedTitle": MessageLookupByLibrary.simpleMessage("收藏常用 IP"),
    "favoriteIpsNotAvailableOnPlan": MessageLookupByLibrary.simpleMessage("当前套餐不支持已保存的 IP。"),
    "favoriteIpsTab": MessageLookupByLibrary.simpleMessage("收藏"),
    "favoriteIpsUnavailableHeading": MessageLookupByLibrary.simpleMessage("不可用的 IP"),
    "favoriteIpsUpgradePlan": MessageLookupByLibrary.simpleMessage("升级套餐"),
    "featureToggleMinVersionNotSatisfied": MessageLookupByLibrary.simpleMessage(
      "你的应用版本过旧。请更新应用后继续使用。",
    ),
    "formValidationError": MessageLookupByLibrary.simpleMessage("表单数据无效。请检查各字段后重试。"),
    "fr": MessageLookupByLibrary.simpleMessage("法语"),
    "france": MessageLookupByLibrary.simpleMessage("法国"),
    "frequentDisconnectsReason": MessageLookupByLibrary.simpleMessage("频繁断开连接"),
    "fullPriceLabel": MessageLookupByLibrary.simpleMessage("原价："),
    "germany": MessageLookupByLibrary.simpleMessage("德国"),
    "getAPlanBtn": MessageLookupByLibrary.simpleMessage("获取套餐"),
    "getNewIPAddress": MessageLookupByLibrary.simpleMessage("刷新时获取新的 IP 地址"),
    "getSubscriptionModalDesc": MessageLookupByLibrary.simpleMessage("保护你的连接，立即享受私密浏览"),
    "getSubscriptionModalTitle": m22,
    "getSubscriptionPlanBtn": m23,
    "gettingIPAddress": MessageLookupByLibrary.simpleMessage("正在获取 IP 地址…"),
    "goBackButton": MessageLookupByLibrary.simpleMessage("返回"),
    "goToLoginBtn": MessageLookupByLibrary.simpleMessage("前往登录"),
    "hapticFeedbackSettingDesc": MessageLookupByLibrary.simpleMessage("连接、断开连接和选择时振动"),
    "hapticFeedbackSettingLbl": MessageLookupByLibrary.simpleMessage("触感反馈"),
    "helpSupportLbl": MessageLookupByLibrary.simpleMessage("帮助与支持"),
    "hi": MessageLookupByLibrary.simpleMessage("印地语"),
    "hiddenLbl": MessageLookupByLibrary.simpleMessage("已隐藏"),
    "highLatencyReason": MessageLookupByLibrary.simpleMessage("延迟高"),
    "highSpeed": MessageLookupByLibrary.simpleMessage("数据中心"),
    "homeLbl": MessageLookupByLibrary.simpleMessage("首页"),
    "id": MessageLookupByLibrary.simpleMessage("印度尼西亚语"),
    "incorrectLocationReason": MessageLookupByLibrary.simpleMessage("位置不正确"),
    "incorrectMagicLink": MessageLookupByLibrary.simpleMessage("魔法链接错误。请重试。"),
    "ipAddressLbl": MessageLookupByLibrary.simpleMessage("IP 地址"),
    "ipDetails": MessageLookupByLibrary.simpleMessage("IP 详情"),
    "ipPool": MessageLookupByLibrary.simpleMessage("IP 池"),
    "ipPoolLabel": m24,
    "ipRefreshExhaustedCity": m25,
    "ipRefreshExhaustedCountry": m26,
    "ipRefreshLimitReached": m27,
    "ipType": MessageLookupByLibrary.simpleMessage("IP 类型"),
    "ipTypeDataCenter": MessageLookupByLibrary.simpleMessage("数据中心 IP"),
    "ipTypeDataCenterDisclaimer": MessageLookupByLibrary.simpleMessage("数据中心 IP，针对速度和性能进行了优化。"),
    "ipTypeDataCenterTab": MessageLookupByLibrary.simpleMessage("数据中心"),
    "ipTypeResidential": MessageLookupByLibrary.simpleMessage("住宅 IP"),
    "ipTypeResidentialDisclaimer": MessageLookupByLibrary.simpleMessage("由真实家庭提供。几乎无法被检测，但稳定性较差。"),
    "ipTypeResidentialTab": MessageLookupByLibrary.simpleMessage("住宅"),
    "ipTypeResidentialTooltipBody": MessageLookupByLibrary.simpleMessage(
      "住宅 IP 由真实家用设备提供，因此可用性可能随时间变化。\n\n若某个节点离线，应用会将你重新连接到最近的可用住宅 IP。",
    ),
    "ipTypeResidentialTooltipTitle": MessageLookupByLibrary.simpleMessage("为什么我的 IP 会变化？"),
    "it": MessageLookupByLibrary.simpleMessage("意大利语"),
    "italy": MessageLookupByLibrary.simpleMessage("意大利"),
    "ja": MessageLookupByLibrary.simpleMessage("日语"),
    "keepSubscriptionBtn": MessageLookupByLibrary.simpleMessage("保留订阅"),
    "killSwitch": MessageLookupByLibrary.simpleMessage("Kill switch"),
    "killSwitchDesc": MessageLookupByLibrary.simpleMessage("VPN 连接断开时阻断互联网流量"),
    "languageSettingLbl": MessageLookupByLibrary.simpleMessage("语言"),
    "light": MessageLookupByLibrary.simpleMessage("浅色"),
    "linkCopied": MessageLookupByLibrary.simpleMessage("链接已复制到剪贴板！"),
    "linkExpires": MessageLookupByLibrary.simpleMessage("该链接将在 30 分钟后失效，且只能使用一次。"),
    "location": MessageLookupByLibrary.simpleMessage("地点"),
    "locationItemCityCount": m28,
    "locationItemNodeCount": m29,
    "locationItemStatesCount": m30,
    "locationLbl": MessageLookupByLibrary.simpleMessage("地点"),
    "locationUnavailableAction": MessageLookupByLibrary.simpleMessage("连接到最近的 IP"),
    "locationUnavailableSubtitle": MessageLookupByLibrary.simpleMessage("连接到最近的 IP，或手动选择"),
    "locationUnavailableTitle": m31,
    "locationsUpdateFailed": m32,
    "locationsUpdated": m33,
    "loginSessionExpired": MessageLookupByLibrary.simpleMessage("你的会话已过期。请重新登录。"),
    "loginSignupLabel": MessageLookupByLibrary.simpleMessage("登录或注册"),
    "logout": MessageLookupByLibrary.simpleMessage("登出"),
    "logoutConfirmationDesc": MessageLookupByLibrary.simpleMessage("你即将登出。确定吗？"),
    "logoutConfirmationTitle": MessageLookupByLibrary.simpleMessage("登出"),
    "logoutVPNConnectedDesc": MessageLookupByLibrary.simpleMessage(
      "VPN 已开启。如果继续退出登录，你将与 VPN 服务器断开连接。",
    ),
    "lowLatencyReason": MessageLookupByLibrary.simpleMessage("延迟低"),
    "madridLbl": MessageLookupByLibrary.simpleMessage("西班牙马德里 🇪🇸"),
    "malwareLbl": MessageLookupByLibrary.simpleMessage("恶意软件"),
    "manageFavoriteIpsBtn": MessageLookupByLibrary.simpleMessage("管理"),
    "manageOnWebBtn": MessageLookupByLibrary.simpleMessage("在网页上管理"),
    "marketingConsentPopupDesc": MessageLookupByLibrary.simpleMessage(
      "你是否愿意接收来自 Mysterium Network 的电子邮件更新、隐私技巧和特别优惠？",
    ),
    "marketingConsentPopupTitle": MessageLookupByLibrary.simpleMessage("通过电子邮件了解最新动态"),
    "month": MessageLookupByLibrary.simpleMessage("月"),
    "monthly": MessageLookupByLibrary.simpleMessage("每月"),
    "myIp": MessageLookupByLibrary.simpleMessage("我的 IP"),
    "navLocations": MessageLookupByLibrary.simpleMessage("地点"),
    "navMap": MessageLookupByLibrary.simpleMessage("地图"),
    "navProducts": MessageLookupByLibrary.simpleMessage("产品"),
    "nextBilling": m34,
    "nextBillingDateLbl": MessageLookupByLibrary.simpleMessage("下次账单日期："),
    "no": MessageLookupByLibrary.simpleMessage("否"),
    "noActiveSubsDesc": MessageLookupByLibrary.simpleMessage("你没有有效的订阅"),
    "noEmailApp": MessageLookupByLibrary.simpleMessage("你的设备上没有电子邮件应用。"),
    "noLocationsFound": MessageLookupByLibrary.simpleMessage("未找到地点"),
    "noServersAvailable": MessageLookupByLibrary.simpleMessage("没有可用的服务器"),
    "noServersAvailableSub": MessageLookupByLibrary.simpleMessage("网络连接出现问题，没有可用的服务器。请稍后重试。"),
    "noSubscriptionAction": MessageLookupByLibrary.simpleMessage("获取套餐"),
    "noSubscriptionTitle": MessageLookupByLibrary.simpleMessage("暂无有效套餐"),
    "noneLbl": MessageLookupByLibrary.simpleMessage("无"),
    "notAvailableMsg": MessageLookupByLibrary.simpleMessage("不可用"),
    "notNowBtn": MessageLookupByLibrary.simpleMessage("暂不"),
    "notReadyToCancelTitle": MessageLookupByLibrary.simpleMessage("还没准备好取消？"),
    "nsfwLbl": MessageLookupByLibrary.simpleMessage("NSFW 与恶意软件"),
    "onboardingStep1Desc": MessageLookupByLibrary.simpleMessage("网站、追踪器和公共 Wi-Fi 网络都能看到你的 IP 和位置。"),
    "onboardingStep1Title": MessageLookupByLibrary.simpleMessage("你的连接已暴露"),
    "onboardingStep2Desc": MessageLookupByLibrary.simpleMessage(
      "Mysterium VPN 会隐藏你的 IP、ISP 和位置，让你真正私密地浏览。",
    ),
    "onboardingStep2Title": MessageLookupByLibrary.simpleMessage("一键隐藏你的真实身份"),
    "onboardingStep3Desc": MessageLookupByLibrary.simpleMessage("使用住宅 IP，你的连接看起来自然——不像典型的 VPN 流量。"),
    "onboardingStep3Title": MessageLookupByLibrary.simpleMessage("并非所有 VPN 都一样"),
    "openEmailApp": MessageLookupByLibrary.simpleMessage("打开电子邮件应用"),
    "openSystemSettingsBtn": MessageLookupByLibrary.simpleMessage("打开系统设置"),
    "optional": MessageLookupByLibrary.simpleMessage("可选"),
    "or": MessageLookupByLibrary.simpleMessage("或"),
    "orSelectCountryManually": MessageLookupByLibrary.simpleMessage(
      "我们会为你连接到最佳服务器——或者你可以手动选择国家/地区。",
    ),
    "otherReason": MessageLookupByLibrary.simpleMessage("其他…"),
    "pauseDurationRequiredError": MessageLookupByLibrary.simpleMessage("请选择一个暂停时长。"),
    "pauseForMonths": m35,
    "pauseSubscriptionBtn": MessageLookupByLibrary.simpleMessage("暂停订阅"),
    "pauseSubscriptionFailed": MessageLookupByLibrary.simpleMessage("无法暂停订阅。请重试。"),
    "pauseSubscriptionInfoDesc": MessageLookupByLibrary.simpleMessage("每个账单周期只能暂停计划一次。"),
    "paused": MessageLookupByLibrary.simpleMessage("已暂停"),
    "pausedUntil": m36,
    "pendingTransactionMessage": MessageLookupByLibrary.simpleMessage("你已有一笔进行中的付款交易。请先完成后再发起新交易。"),
    "perMonth": MessageLookupByLibrary.simpleMessage("月"),
    "pl": MessageLookupByLibrary.simpleMessage("波兰语"),
    "planAlreadyPurchasedMsg": MessageLookupByLibrary.simpleMessage("一切就绪！你已激活此套餐。"),
    "plan_2_years": MessageLookupByLibrary.simpleMessage("2 年套餐"),
    "plan_2_years_basic": MessageLookupByLibrary.simpleMessage("Basic 2 年"),
    "plan_2_years_plus": MessageLookupByLibrary.simpleMessage("Plus 2 年"),
    "plan_2_years_pro": MessageLookupByLibrary.simpleMessage("Pro 2 年"),
    "plan_6_months": MessageLookupByLibrary.simpleMessage("6 个月套餐"),
    "plan_monthly": MessageLookupByLibrary.simpleMessage("月度套餐"),
    "plan_monthly_basic": MessageLookupByLibrary.simpleMessage("Basic 月度"),
    "plan_monthly_plus": MessageLookupByLibrary.simpleMessage("Plus 月度"),
    "plan_monthly_pro": MessageLookupByLibrary.simpleMessage("Pro 月度"),
    "plan_yearly": MessageLookupByLibrary.simpleMessage("年度套餐"),
    "plan_yearly_basic": MessageLookupByLibrary.simpleMessage("Basic 年度"),
    "plan_yearly_plus": MessageLookupByLibrary.simpleMessage("Plus 年度"),
    "plan_yearly_pro": MessageLookupByLibrary.simpleMessage("Pro 年度"),
    "poland": MessageLookupByLibrary.simpleMessage("波兰"),
    "preferences": MessageLookupByLibrary.simpleMessage("偏好设置"),
    "priceIncludesVat": MessageLookupByLibrary.simpleMessage("价格已包含适用的增值税（VAT）。"),
    "pricingPlanSeePlansBtn": MessageLookupByLibrary.simpleMessage("查看所有套餐"),
    "privacyPolicy": MessageLookupByLibrary.simpleMessage("隐私政策"),
    "processingPayment": MessageLookupByLibrary.simpleMessage("我们正在处理你的付款。很快就好…"),
    "productsActivePlanWebSyncAlert": MessageLookupByLibrary.simpleMessage(
      "你已有有效套餐。请在网页上升级——更改会自动同步",
    ),
    "productsAllPlansLbl": MessageLookupByLibrary.simpleMessage("所有套餐："),
    "productsBasicDescription": MessageLookupByLibrary.simpleMessage("日常隐私必备"),
    "productsDuration1Month": MessageLookupByLibrary.simpleMessage("1 个月"),
    "productsDuration1Year": MessageLookupByLibrary.simpleMessage("1 年"),
    "productsDuration2Year": MessageLookupByLibrary.simpleMessage("2 年"),
    "productsExploreSubtitle": MessageLookupByLibrary.simpleMessage("探索套餐和功能"),
    "productsManageSubtitle": MessageLookupByLibrary.simpleMessage("在网页上管理和升级"),
    "productsMaxPlanAlert": MessageLookupByLibrary.simpleMessage("你已是最高级别的套餐。"),
    "productsNotAvailable": MessageLookupByLibrary.simpleMessage("当前没有可用的产品。请稍后重试。"),
    "productsPlusDescription": MessageLookupByLibrary.simpleMessage("更多设备，更多地点"),
    "productsProDescription": MessageLookupByLibrary.simpleMessage("为重度用户提供最强保护"),
    "productsSubscribeWebAlert": MessageLookupByLibrary.simpleMessage("订阅在网页上管理。你的套餐将自动同步到应用。"),
    "productsSubscribeWebSubtitle": MessageLookupByLibrary.simpleMessage("在网页上订阅"),
    "productsTitle": MessageLookupByLibrary.simpleMessage("VPN 产品"),
    "protectedLbl": MessageLookupByLibrary.simpleMessage("受保护"),
    "protocol": MessageLookupByLibrary.simpleMessage("协议"),
    "protocolPickerSettingDesc": MessageLookupByLibrary.simpleMessage("切换 VPN 协议会断开你的连接。之后需要重新连接。"),
    "protocolPickerSettingTitle": MessageLookupByLibrary.simpleMessage("切换 VPN 协议"),
    "pt": MessageLookupByLibrary.simpleMessage("葡萄牙语"),
    "ptBR": MessageLookupByLibrary.simpleMessage("巴西葡萄牙语"),
    "pushNotificationsConsentPopupDesc": MessageLookupByLibrary.simpleMessage(
      "获取新功能、实用技巧和专属优惠的通知——只发有用的更新。",
    ),
    "pushNotificationsConsentPopupTitle": MessageLookupByLibrary.simpleMessage("通过推送通知随时了解最新动态"),
    "pushNotificationsSetting": MessageLookupByLibrary.simpleMessage("推送通知"),
    "pushNotificationsSettingDesc": MessageLookupByLibrary.simpleMessage("产品更新、技巧和特别优惠"),
    "qaToolboxLbl": MessageLookupByLibrary.simpleMessage("QA Toolbox"),
    "quitAppConnectedDesc": MessageLookupByLibrary.simpleMessage(
      "你已连接。退出将关闭 Mysterium VPN 并断开你的 VPN 连接。",
    ),
    "quitAppDesc": MessageLookupByLibrary.simpleMessage("Mysterium VPN 将关闭并停止在后台运行。"),
    "quitAppTitle": MessageLookupByLibrary.simpleMessage("退出 Mysterium VPN？"),
    "quitBtn": MessageLookupByLibrary.simpleMessage("退出"),
    "rateConnection": MessageLookupByLibrary.simpleMessage("你的连接如何？"),
    "rateConnectionDislike": MessageLookupByLibrary.simpleMessage("你不喜欢什么？"),
    "rateConnectionLike": MessageLookupByLibrary.simpleMessage("你喜欢什么？"),
    "recentLocations": MessageLookupByLibrary.simpleMessage("最近的地点"),
    "redeemDiscountCode": MessageLookupByLibrary.simpleMessage("兑换折扣码"),
    "redirectToLoginPage": MessageLookupByLibrary.simpleMessage("你的账户已成功删除。你将被重定向到登录页面。"),
    "refresh": MessageLookupByLibrary.simpleMessage("刷新"),
    "refreshIP": MessageLookupByLibrary.simpleMessage("刷新 IP"),
    "refreshIPAddress": MessageLookupByLibrary.simpleMessage("刷新 IP 地址"),
    "refreshIn": m37,
    "refreshLocationsTooltip": m38,
    "renewsOn": m39,
    "resetAppDesc": MessageLookupByLibrary.simpleMessage("出现异常时进行重置"),
    "resetAppDialogContent": MessageLookupByLibrary.simpleMessage(
      "若继续重置应用，你将与 Mysterium VPN 断开连接。",
    ),
    "resetAppDialogTitle": MessageLookupByLibrary.simpleMessage("VPN 连接当前处于活动状态"),
    "resetAppFailed": MessageLookupByLibrary.simpleMessage("重置应用失败。请重试。"),
    "resetAppSuccess": MessageLookupByLibrary.simpleMessage("应用已成功重置。"),
    "resetAppTitle": MessageLookupByLibrary.simpleMessage("重置应用"),
    "resetBtn": MessageLookupByLibrary.simpleMessage("重置"),
    "residential": MessageLookupByLibrary.simpleMessage("住宅"),
    "residentialCentreComparisonCardItem1": MessageLookupByLibrary.simpleMessage("看起来像真实用户"),
    "residentialCentreComparisonCardItem2": MessageLookupByLibrary.simpleMessage("更难被检测"),
    "residentialCentreComparisonCardItem3": MessageLookupByLibrary.simpleMessage("更少被屏蔽"),
    "residentialCentreComparisonCardLbl": MessageLookupByLibrary.simpleMessage("住宅 IP"),
    "residentialEducationBlock1Body": MessageLookupByLibrary.simpleMessage(
      "住宅 IP 来自真实家用设备，使你的流量看起来像普通的互联网使用。",
    ),
    "residentialEducationBlock1Title": MessageLookupByLibrary.simpleMessage("真实家用设备"),
    "residentialEducationBlock2Body": MessageLookupByLibrary.simpleMessage(
      "由于这些 IP 来自真实设备，部分节点可能会不时离线。",
    ),
    "residentialEducationBlock2Title": MessageLookupByLibrary.simpleMessage("可用性可能变化"),
    "residentialEducationBlock3Body": MessageLookupByLibrary.simpleMessage(
      "若你当前的 IP 不可用，应用会将你重新连接到最近的可用住宅 IP。",
    ),
    "residentialEducationBlock3Title": MessageLookupByLibrary.simpleMessage("自动重新连接"),
    "residentialEducationGotIt": MessageLookupByLibrary.simpleMessage("知道了"),
    "residentialEducationSubtitle": MessageLookupByLibrary.simpleMessage(
      "住宅 IP 与数据中心 IP 不同。以下是你需要了解的内容。",
    ),
    "residentialEducationTitle": MessageLookupByLibrary.simpleMessage("住宅 IP 的工作原理"),
    "residentialIpBadge": MessageLookupByLibrary.simpleMessage("住宅 IP"),
    "residentialIpsNotAvailableOnPlan": MessageLookupByLibrary.simpleMessage("当前套餐不支持住宅 IP。"),
    "resumeBtn": MessageLookupByLibrary.simpleMessage("恢复"),
    "resumeSubscriptionFailed": MessageLookupByLibrary.simpleMessage("无法恢复订阅。请重试。"),
    "resumeSubscriptionPromptDesc": MessageLookupByLibrary.simpleMessage("你的订阅将立即恢复。"),
    "resumeSubscriptionTitle": MessageLookupByLibrary.simpleMessage("恢复订阅？"),
    "resumesOn": m40,
    "retryBtn": MessageLookupByLibrary.simpleMessage("重试"),
    "reviewLeaveReviewBtn": MessageLookupByLibrary.simpleMessage("留下评价"),
    "reviewPositiveTitle": MessageLookupByLibrary.simpleMessage("太好了！方便给我们留个评价吗？"),
    "reviewSatisfactionTitle": MessageLookupByLibrary.simpleMessage("你会向他人推荐这款应用吗？"),
    "searchForLocations": MessageLookupByLibrary.simpleMessage("搜索地点"),
    "seePlansBtn": MessageLookupByLibrary.simpleMessage("查看套餐"),
    "selectEmailApp": MessageLookupByLibrary.simpleMessage("选择电子邮件应用以继续"),
    "semiAnnual": MessageLookupByLibrary.simpleMessage("每半年"),
    "sendAgain": m41,
    "serverUnreachableError": MessageLookupByLibrary.simpleMessage("无法连接到服务器。请检查网络连接后重试。"),
    "serviceUnavailableError": MessageLookupByLibrary.simpleMessage("我们遇到临时网络问题。请稍后重试。"),
    "settingManageBtn": MessageLookupByLibrary.simpleMessage("管理"),
    "settings": MessageLookupByLibrary.simpleMessage("设置"),
    "setupTunnerPermissionsDialogDesc": MessageLookupByLibrary.simpleMessage(
      "要使用 Mysterium VPN，我们需要你的授权以安装 VPN 配置文件。",
    ),
    "setupTunnerPermissionsDialogDisclaimer": MessageLookupByLibrary.simpleMessage(
      "你的匿名性是安全的。我们不会查看、收集或存储你的任何浏览活动。",
    ),
    "setupTunnerPermissionsDialogTitle": MessageLookupByLibrary.simpleMessage("我们需要你的授权"),
    "signIn": MessageLookupByLibrary.simpleMessage("登录 Mysterium VPN"),
    "signInAbortedMsg": MessageLookupByLibrary.simpleMessage("登录已中止"),
    "signInBtn": MessageLookupByLibrary.simpleMessage("登录"),
    "signInDisclaimer": MessageLookupByLibrary.simpleMessage(
      "Mysterium VPN 不会记录你的在线活动，也不会将任何记录与你、你的设备、你的 IP 地址或电子邮件关联。登录即表示你同意我们的",
    ),
    "sixMonths": MessageLookupByLibrary.simpleMessage("6 个月"),
    "skipBtn": MessageLookupByLibrary.simpleMessage("跳过"),
    "somethingWentWrong": MessageLookupByLibrary.simpleMessage("出错了。请重试！"),
    "stableConnectionReason": MessageLookupByLibrary.simpleMessage("连接稳定"),
    "status": MessageLookupByLibrary.simpleMessage("状态"),
    "stayButton": MessageLookupByLibrary.simpleMessage("留下"),
    "stayOnAppBtn": MessageLookupByLibrary.simpleMessage("留在应用中"),
    "submitBtn": MessageLookupByLibrary.simpleMessage("提交"),
    "subscribeOnWebBtn": MessageLookupByLibrary.simpleMessage("在网页上订阅"),
    "subscriptionActive": MessageLookupByLibrary.simpleMessage("好消息！你的订阅现已激活。"),
    "subscriptionAllPlansBackToPlans": MessageLookupByLibrary.simpleMessage("返回套餐"),
    "subscriptionAllPlansCompareAll": MessageLookupByLibrary.simpleMessage("比较所有功能"),
    "subscriptionAllPlansCurrentPlan": MessageLookupByLibrary.simpleMessage("当前套餐"),
    "subscriptionAllPlansPurchase": MessageLookupByLibrary.simpleMessage("获取套餐"),
    "subscriptionAllPlansTabMonth": MessageLookupByLibrary.simpleMessage("每月"),
    "subscriptionAllPlansTabYear": MessageLookupByLibrary.simpleMessage("1 年"),
    "subscriptionAllPlansTitle": MessageLookupByLibrary.simpleMessage("所有套餐"),
    "subscriptionAllPlansUpgrade": MessageLookupByLibrary.simpleMessage("升级你的套餐"),
    "subscriptionOnboardingBoostProtectionDescription": MessageLookupByLibrary.simpleMessage(
      "探索 VPN 协议和恶意软件拦截等高级功能。",
    ),
    "subscriptionOnboardingBoostProtectionTitle": MessageLookupByLibrary.simpleMessage("增强你的防护"),
    "subscriptionOnboardingCancelTourLabel": MessageLookupByLibrary.simpleMessage("暂时跳过"),
    "subscriptionOnboardingConnectDescription": MessageLookupByLibrary.simpleMessage(
      "我们会为你连接到最佳服务器。",
    ),
    "subscriptionOnboardingConnectTitle": MessageLookupByLibrary.simpleMessage("连接以保持私密"),
    "subscriptionOnboardingManagePlanDescription": MessageLookupByLibrary.simpleMessage(
      "根据你的账户权限购买、升级或查看可用套餐。",
    ),
    "subscriptionOnboardingManagePlanTitle": MessageLookupByLibrary.simpleMessage("管理你的套餐"),
    "subscriptionOnboardingMapDesktopDescription": MessageLookupByLibrary.simpleMessage(
      "浏览地图，或从侧边栏探索地点。",
    ),
    "subscriptionOnboardingMapDesktopTitle": MessageLookupByLibrary.simpleMessage("以你的方式探索地点"),
    "subscriptionOnboardingMapMobileDescription": MessageLookupByLibrary.simpleMessage(
      "浏览地图选择国家/地区，即刻连接。",
    ),
    "subscriptionOnboardingMapMobileTitle": MessageLookupByLibrary.simpleMessage("从地图连接"),
    "subscriptionOnboardingPromptDescription": MessageLookupByLibrary.simpleMessage(
      "熟悉更新后的应用，了解主要功能现在的位置。",
    ),
    "subscriptionOnboardingPromptTitle": MessageLookupByLibrary.simpleMessage("快速浏览一下"),
    "subscriptionOnboardingSearchDescription": MessageLookupByLibrary.simpleMessage(
      "通过搜索快速查找国家/地区、城市和服务器。",
    ),
    "subscriptionOnboardingSearchTitle": MessageLookupByLibrary.simpleMessage("搜索并更快连接"),
    "subscriptionOnboardingSetupCompleteDescription": MessageLookupByLibrary.simpleMessage(
      "选择一个地点，开始更私密地浏览。",
    ),
    "subscriptionOnboardingSetupCompleteTitle": MessageLookupByLibrary.simpleMessage("设置完成"),
    "subscriptionOnboardingStartTourLabel": MessageLookupByLibrary.simpleMessage("开始浏览"),
    "subscriptionOnboardingVPNLocationsDesktopDescription": MessageLookupByLibrary.simpleMessage(
      "在一处探索各国家/地区和城市。",
    ),
    "subscriptionOnboardingVPNLocationsMobileDescription": MessageLookupByLibrary.simpleMessage(
      "在一处探索国家/地区、城市、最近连接和专用服务器。",
    ),
    "subscriptionOnboardingVPNLocationsTitle": MessageLookupByLibrary.simpleMessage("浏览 VPN 地点"),
    "subscriptionPlanBestValue": MessageLookupByLibrary.simpleMessage("超值之选"),
    "subscriptionPlanCityLevel": MessageLookupByLibrary.simpleMessage("城市级选择"),
    "subscriptionPlanCityLevelDesc": MessageLookupByLibrary.simpleMessage(
      "提供比大多数 VPN 更精确的位置控制，后者通常只能选择整个国家/地区或州。",
    ),
    "subscriptionPlanDevicesSecured": MessageLookupByLibrary.simpleMessage("同时保护的设备"),
    "subscriptionPlanDoubleVPN": MessageLookupByLibrary.simpleMessage("双重 VPN"),
    "subscriptionPlanDoubleVPNDesc": MessageLookupByLibrary.simpleMessage(
      "额外的安全层。将你的网络流量经过两台不同的 VPN 服务器路由，对数据进行双重加密，并将你的 IP 地址隐藏在第二台服务器之后",
    ),
    "subscriptionPlanMalwareBlocker": MessageLookupByLibrary.simpleMessage("恶意软件拦截器"),
    "subscriptionPlanMalwareBlockerDesc": MessageLookupByLibrary.simpleMessage(
      "在威胁到达设备前将其拦截，保护你的设备，并在后台静默运行，不会打扰你。",
    ),
    "subscriptionPlanMoneyBack": MessageLookupByLibrary.simpleMessage("7 天退款保证"),
    "subscriptionPlanNameBasic": MessageLookupByLibrary.simpleMessage("Basic"),
    "subscriptionPlanNamePlus": MessageLookupByLibrary.simpleMessage("Plus"),
    "subscriptionPlanNamePro": MessageLookupByLibrary.simpleMessage("Pro"),
    "subscriptionPlanPF1Basic": MessageLookupByLibrary.simpleMessage("同时保护 6 台设备"),
    "subscriptionPlanPF1Plus": MessageLookupByLibrary.simpleMessage("同时保护 10 台设备"),
    "subscriptionPlanPF2Basic": MessageLookupByLibrary.simpleMessage("支持 57 个国家/地区"),
    "subscriptionPlanPF2Plus": MessageLookupByLibrary.simpleMessage("支持 100+ 个国家/地区"),
    "subscriptionPlanPF3Basic": MessageLookupByLibrary.simpleMessage("10 台服务器"),
    "subscriptionPlanPF3Plus": MessageLookupByLibrary.simpleMessage("100 台服务器"),
    "subscriptionPlanPF4Basic": MessageLookupByLibrary.simpleMessage("VPN 协议"),
    "subscriptionPlanPF4Plus": MessageLookupByLibrary.simpleMessage("7,500+ 个住宅 IP"),
    "subscriptionPlanPF5Plus": MessageLookupByLibrary.simpleMessage("VPN 协议"),
    "subscriptionPlanPF6Plus": MessageLookupByLibrary.simpleMessage("城市级选择"),
    "subscriptionPlanResidentialIPs": MessageLookupByLibrary.simpleMessage("住宅 IP"),
    "subscriptionPlanResidentialIPsDesc": MessageLookupByLibrary.simpleMessage(
      "让你看起来像普通家庭用户，从而访问流媒体服务并避免被检测为 VPN。",
    ),
    "subscriptionPlanSavePercent": m42,
    "subscriptionPlanSaveWith": m43,
    "subscriptionPlanServers": MessageLookupByLibrary.simpleMessage("服务器"),
    "subscriptionPlanSupportedCountries": MessageLookupByLibrary.simpleMessage("支持的国家/地区"),
    "subscriptionPlanWireGuard": MessageLookupByLibrary.simpleMessage("VPN 协议"),
    "subscriptionPlanWireGuardDesc": MessageLookupByLibrary.simpleMessage(
      "WireGuard - 快速协议，最适合游戏和流媒体\nOpenVPN - 高度可配置的协议，在其他协议失效时仍可用（Android 不支持）",
    ),
    "subscriptionProcessCanceled": MessageLookupByLibrary.simpleMessage("你尚未完成订阅更改。"),
    "subscriptionResumed": MessageLookupByLibrary.simpleMessage("你的订阅已重新激活。"),
    "subscriptionUpgrade": MessageLookupByLibrary.simpleMessage("升级"),
    "subscriptionUpgradeCTA": m44,
    "subscriptionUpgradeModalDescription": MessageLookupByLibrary.simpleMessage(
      "以访问 7,500+ 个住宅 IP",
    ),
    "subscriptionUpgradeModalTitle": m45,
    "subscriptionUpgradeSeeAllPlans": MessageLookupByLibrary.simpleMessage("查看所有套餐"),
    "subscriptionVerificationFailed": MessageLookupByLibrary.simpleMessage("重试验证"),
    "subscripton": MessageLookupByLibrary.simpleMessage("订阅"),
    "switchToLocationBtn": m46,
    "system": MessageLookupByLibrary.simpleMessage("系统"),
    "takeBackTheInternetLbl": MessageLookupByLibrary.simpleMessage("夺回互联网。"),
    "termsAndConditions": MessageLookupByLibrary.simpleMessage("条款和条件"),
    "termsConditionsAcceptBtn": MessageLookupByLibrary.simpleMessage("接受"),
    "termsConditionsAcceptingBtn": MessageLookupByLibrary.simpleMessage("正在接受"),
    "termsConditionsCheckingBtn": MessageLookupByLibrary.simpleMessage("正在检查更新"),
    "termsConditionsLoadFailureContent": MessageLookupByLibrary.simpleMessage(
      "更新后的条款和条件需要可供查看才能接受。请重试。",
    ),
    "termsConditionsLoadFailureTitle": MessageLookupByLibrary.simpleMessage("无法加载条款和条件"),
    "termsConditionsLoading": MessageLookupByLibrary.simpleMessage("正在加载条款和条件"),
    "termsConditionsLoadingBtn": MessageLookupByLibrary.simpleMessage("正在加载内容"),
    "termsConditionsSaveFailureContent": MessageLookupByLibrary.simpleMessage(
      "接受更新后的条款和条件时出现问题。请重试以继续使用 Mysterium VPN。",
    ),
    "termsConditionsSaveFailureTitle": MessageLookupByLibrary.simpleMessage("无法保存你的同意"),
    "termsConditionsUpdatedSubtitle": MessageLookupByLibrary.simpleMessage(
      "我们更新了条款和条件。请查看并接受更新后的条款，以继续使用 Mysterium VPN。",
    ),
    "termsConditionsUpdatedTitle": MessageLookupByLibrary.simpleMessage("我们的条款和条件已变更"),
    "title": MessageLookupByLibrary.simpleMessage("你好先生"),
    "toManyRequestsErrorMsg": MessageLookupByLibrary.simpleMessage("请求过多。请稍后重试。"),
    "tokenAlreadyUsed": MessageLookupByLibrary.simpleMessage("令牌已被使用。请重试。\n"),
    "tooManyConnectionsBannerCTADisconnect": MessageLookupByLibrary.simpleMessage("断开连接"),
    "tooManyConnectionsBannerCTAReconnect": MessageLookupByLibrary.simpleMessage("重新连接"),
    "tooManyConnectionsBannerDesc": MessageLookupByLibrary.simpleMessage(
      "你的账户已达到 6 台连接设备的上限。要继续使用 VPN，请点击重新连接。",
    ),
    "tooManyConnectionsBannerDescConnected": MessageLookupByLibrary.simpleMessage(
      "你的账户已达到 6 台连接设备的上限。要继续使用 VPN，请点击断开连接后重试。",
    ),
    "tooManyConnectionsBannerTitle": MessageLookupByLibrary.simpleMessage("你已断开连接"),
    "topLocations": MessageLookupByLibrary.simpleMessage("热门地点"),
    "tr": MessageLookupByLibrary.simpleMessage("土耳其语"),
    "tryAgainBtn": MessageLookupByLibrary.simpleMessage("重试"),
    "tryAnotherLocation": MessageLookupByLibrary.simpleMessage("尝试搜索其他地点"),
    "tunnelDegradedDesc": MessageLookupByLibrary.simpleMessage(
      "当前连接的 IP 可能存在问题。可尝试刷新，或关闭此窗口并选择其他国家/地区。",
    ),
    "tunnelDegradedDescNoRefresh": MessageLookupByLibrary.simpleMessage(
      "当前连接的 IP 可能存在问题。此位置没有其他可用的 IP。请关闭此窗口并选择其他国家/地区。",
    ),
    "tunnelDegradedRefresh": MessageLookupByLibrary.simpleMessage("刷新 IP"),
    "tunnelDegradedTitle": MessageLookupByLibrary.simpleMessage("连接质量可能下降"),
    "tunnelNoNetwork": MessageLookupByLibrary.simpleMessage("未检测到互联网连接。"),
    "tunnelPermissionRequired": MessageLookupByLibrary.simpleMessage("启动 VPN 隧道需要授予权限。"),
    "tunnelSetupError": MessageLookupByLibrary.simpleMessage("设置隧道时发生错误"),
    "typeDelete": m47,
    "typeFeedback": MessageLookupByLibrary.simpleMessage("在此输入你的反馈…"),
    "udpBlockedConfirm": MessageLookupByLibrary.simpleMessage("切换到 OpenVPN"),
    "udpBlockedDesc": MessageLookupByLibrary.simpleMessage(
      "此网络似乎阻止了 WireGuard。OpenVPN 采用不同的连接方式，通常可以在此使用。立即切换？",
    ),
    "udpBlockedSwitched": MessageLookupByLibrary.simpleMessage("已切换到 OpenVPN。你可以随时在设置中更改。"),
    "udpBlockedTitle": MessageLookupByLibrary.simpleMessage("WireGuard 连接被阻止"),
    "ukraine": MessageLookupByLibrary.simpleMessage("乌克兰"),
    "unableToConnectToPaymentProcesor": MessageLookupByLibrary.simpleMessage("无法连接支付处理器！请重试。"),
    "unauthenticatedBannerTitle": MessageLookupByLibrary.simpleMessage("你尚未登录"),
    "unauthenticatedSettingSubtitle": MessageLookupByLibrary.simpleMessage("登录以访问账户并解锁所有功能"),
    "unauthenticatedSettingTitle": MessageLookupByLibrary.simpleMessage("你尚未登录"),
    "undo": MessageLookupByLibrary.simpleMessage("撤销"),
    "unprotectedLbl": MessageLookupByLibrary.simpleMessage("未受保护"),
    "unstableSpeedReason": MessageLookupByLibrary.simpleMessage("速度不稳定"),
    "updateBtn": MessageLookupByLibrary.simpleMessage("更新"),
    "updateCurrentVersionLbl": MessageLookupByLibrary.simpleMessage("当前版本"),
    "updateDownloadStarted": MessageLookupByLibrary.simpleMessage("下载已开始。打开文件以安装更新。"),
    "updateRequiredTitle": MessageLookupByLibrary.simpleMessage("需要更新"),
    "updateRequiredVersionLbl": MessageLookupByLibrary.simpleMessage("所需版本"),
    "userIntentBestSpeed": MessageLookupByLibrary.simpleMessage("最佳速度"),
    "userIntentBestSpeedDesc": MessageLookupByLibrary.simpleMessage("连接到最快的可用服务器，获得最佳性能"),
    "userIntentLabel": MessageLookupByLibrary.simpleMessage("专用服务器"),
    "userIntentLowLatency": MessageLookupByLibrary.simpleMessage("低延迟"),
    "userIntentLowLatencyDesc": MessageLookupByLibrary.simpleMessage("自动为你连接到最近的服务器，实现稳定可靠的访问"),
    "userIntentMaxPrivacy": MessageLookupByLibrary.simpleMessage("最大隐私"),
    "userIntentMaxPrivacyDesc": MessageLookupByLibrary.simpleMessage("根据国家/地区获取言论自由和速度选项最佳的服务器"),
    "userIntentNearestLocation": MessageLookupByLibrary.simpleMessage("最近的位置"),
    "userIntentNearestLocationDesc": MessageLookupByLibrary.simpleMessage(
      "根据你当前位置，为你连接到最近的可用 VPN IP，获得最佳速度和性能",
    ),
    "userIntentP2P": MessageLookupByLibrary.simpleMessage("P2P"),
    "userIntentP2PDesc": MessageLookupByLibrary.simpleMessage("选择最适合安全加密交易、文件共享、游戏主机和通信的服务器"),
    "userIntentStreaming": MessageLookupByLibrary.simpleMessage("Streaming"),
    "userIntentStreamingDesc": MessageLookupByLibrary.simpleMessage("访问特定地区平台上你喜爱的节目和电影"),
    "viewAllFeaturesBtn": MessageLookupByLibrary.simpleMessage("查看所有功能"),
    "viewLessBtn": MessageLookupByLibrary.simpleMessage("收起"),
    "vodafoneLbl": MessageLookupByLibrary.simpleMessage("Vodafone Iberia"),
    "vpnDetails": MessageLookupByLibrary.simpleMessage("VPN 详情"),
    "vpnIp": MessageLookupByLibrary.simpleMessage("VPN IP"),
    "vpnProtocolSettingLbl": MessageLookupByLibrary.simpleMessage("VPN 协议"),
    "year": MessageLookupByLibrary.simpleMessage("年"),
    "yearly": MessageLookupByLibrary.simpleMessage("每年"),
    "yes": MessageLookupByLibrary.simpleMessage("是"),
    "zh": MessageLookupByLibrary.simpleMessage("中文"),
  };
}
