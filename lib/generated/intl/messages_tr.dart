// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a tr locale. All the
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
  String get localeName => 'tr';

  static String m0(date) => "${date} tarihine kadar erişim mevcut";

  static String m1(store) =>
      "${store} üzerinden ödenen aktif bir aboneliğin zaten var. ${store} üzerinden yönet.";

  static String m2(amount, period) => "${amount} /${period}";

  static String m3(amount, period) => "${amount}/ay — ${period} faturalanır";

  static String m4(duration) => "+${duration}";

  static String m5(count) =>
      "${Intl.plural(count, zero: '${count} bonus gün', one: '${count} bonus gün', other: '${count} bonus gün')}";

  static String m6(duration, interval) =>
      "İlk abonelik dönemin ${duration} içeriyor. Sonrasında planın ${interval} standart fiyattan yenilenir.";

  static String m7(duration) =>
      "İlk abonelik dönemin ${duration} içeriyor. Sonrasında planın standart fiyattan yenilenir.";

  static String m8(duration) => "Abonelik dönemin ${duration} içeriyor.";

  static String m9(count) =>
      "${Intl.plural(count, zero: '${count} bonus ay', one: '${count} bonus ay', other: '${count} bonus ay')}";

  static String m10(count) =>
      "${Intl.plural(count, zero: '${count} bonus hafta', one: '${count} bonus hafta', other: '${count} bonus hafta')}";

  static String m11(count) =>
      "${Intl.plural(count, zero: '${count} bonus yıl', one: '${count} bonus yıl', other: '${count} bonus yıl')}";

  static String m12(count) =>
      "${Intl.plural(count, zero: '${count} ayda bir', one: '${count} ayda bir', other: '${count} ayda bir')}";

  static String m13(location) => "${location} konumuna bağlan";

  static String m14(couponCode) => "${couponCode} panoya kopyalandı!";

  static String m15(version) => "${version} güncel";

  static String m16(version) => "${version} yüklü, daha yeni bir sürüm var";

  static String m17(ms) => "${ms} ms";

  static String m18(email) => "${email} adresine bir e-posta gönderdik";

  static String m19(email) => "“${email}” ile ödeme yaptığın bir aboneliğin zaten olabilir";

  static String m20(count, price) =>
      "${Intl.plural(count, zero: 'Planını ${price} karşılığında ${count} gün uzat', one: 'Planını ${price} karşılığında ${count} gün uzat', other: 'Planını ${price} karşılığında ${count} gün uzat')}";

  static String m21(errorCode) => "Bağlanılamadı. Lütfen tekrar dene [hata: ${errorCode}]";

  static String m22(plan) => "${plan} al";

  static String m23(plan) => "${plan} planını al";

  static String m24(count) => "IP havuzu: ${count}";

  static String m25(location) =>
      "${location} içinde alternatif IP yok. Bir dahaki sefere farklı bir IP almak için başka bir ülke veya şehir seç.";

  static String m26(location) =>
      "${location} içinde alternatif IP yok. Bir dahaki sefere farklı bir IP almak için başka bir ülke seç.";

  static String m27(time) =>
      "IP yenileme sınırına ulaştın. ${time} sonra yeni bir IP isteyebilirsin.";

  static String m28(count) =>
      "${Intl.plural(count, zero: '${count} Şehir', one: '${count} Şehir', other: '${count} Şehir')}";

  static String m29(count) =>
      "${Intl.plural(count, zero: '${count} IP', one: '${count} IP', other: '${count} IP')}";

  static String m30(count) =>
      "${Intl.plural(count, zero: '${count} Eyalet', one: '${count} Eyalet', other: '${count} Eyalet')}";

  static String m31(location) => "${location} kullanılamıyor";

  static String m32(location) => "${location} güncellenemedi";

  static String m33(location) => "${location} güncellendi";

  static String m34(date) => "Sonraki Faturalandırma: ${date}";

  static String m35(count) =>
      "${Intl.plural(count, zero: '${count} ay duraklat', one: '${count} ay duraklat', other: '${count} ay duraklat')}";

  static String m36(date) => "${date} tarihine kadar duraklatıldı";

  static String m37(time) => "${time} sonra yenile";

  static String m38(location) => "${location} yenile";

  static String m39(date) => "${date} tarihinde yenilenir";

  static String m40(date) => "${date} tarihinde devam eder";

  static String m41(count) =>
      "${Intl.plural(count, zero: 'Tekrar gönder', one: 'Tekrar gönder', other: 'Tekrar gönder (${count})')}";

  static String m42(percent) => "%${percent} tasarruf";

  static String m43(percent, planId) => "${planId} planıyla %${percent} tasarruf";

  static String m44(plan) => "${plan} planına yükselt";

  static String m45(plan) => "${plan} planına yükselt";

  static String m46(location) => "${location} konumuna geç";

  static String m47(word) => "${word} yaz";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "LoggingYouIn": MessageLookupByLibrary.simpleMessage("Giriş yapılıyor..."),
    "acceptOfferBtn": MessageLookupByLibrary.simpleMessage("Teklifi kabul et"),
    "accessAvailableUntilLbl": MessageLookupByLibrary.simpleMessage("Erişim şu tarihe kadar:"),
    "accessBlockedSitesReason": MessageLookupByLibrary.simpleMessage(
      "Engellenen sitelere erişilemiyor",
    ),
    "accessUntil": m0,
    "account": MessageLookupByLibrary.simpleMessage("Hesap"),
    "accountSuccessfullyDeleted": MessageLookupByLibrary.simpleMessage("Hesap silindi"),
    "activeSubsPaidVia": m1,
    "allLocations": MessageLookupByLibrary.simpleMessage("Tüm konumlar"),
    "allowBtn": MessageLookupByLibrary.simpleMessage("İzin ver"),
    "allowNotificationsBtn": MessageLookupByLibrary.simpleMessage("Bildirimlere izin ver"),
    "allowPushNotificationsBtn": MessageLookupByLibrary.simpleMessage("Bildirimlere izin ver"),
    "and": MessageLookupByLibrary.simpleMessage(" ve "),
    "appUpdateAvailableDesc": MessageLookupByLibrary.simpleMessage(
      "Yeni uygulama sürümü hazır! En son özellikler ve iyileştirmeler için şimdi güncelle.",
    ),
    "appUpdateAvailableSetting": MessageLookupByLibrary.simpleMessage(
      "Uygulama Güncellemesi Mevcut!",
    ),
    "appUpdateAvailableTitle": MessageLookupByLibrary.simpleMessage("Uygulama Güncellemesi Mevcut"),
    "appearanceSettingLbl": MessageLookupByLibrary.simpleMessage("Görünüm"),
    "ar": MessageLookupByLibrary.simpleMessage("Arapça"),
    "austria": MessageLookupByLibrary.simpleMessage("Avusturya"),
    "authenticationFailed": MessageLookupByLibrary.simpleMessage(
      "Giriş yapılamadı. Lütfen tekrar dene.",
    ),
    "back": MessageLookupByLibrary.simpleMessage("Geri"),
    "backToSettingsLbl": MessageLookupByLibrary.simpleMessage("Ayarlara geri dön"),
    "berlinLbl": MessageLookupByLibrary.simpleMessage("Berlin, Almanya 🇩🇪"),
    "billedInTotal": m2,
    "billedPerMonth": m3,
    "blockerSettingLbl": MessageLookupByLibrary.simpleMessage("Engelleyici"),
    "bonusDurationBadge": m4,
    "bonusDurationDays": m5,
    "bonusDurationExplanation": m6,
    "bonusDurationExplanationNoInterval": m7,
    "bonusDurationExplanationNoRenewal": m8,
    "bonusDurationMonths": m9,
    "bonusDurationWeeks": m10,
    "bonusDurationYears": m11,
    "bonusRenewalInterval": m12,
    "buttonUpdateApp": MessageLookupByLibrary.simpleMessage("Şimdi güncelle"),
    "bypassRestrictionsReason": MessageLookupByLibrary.simpleMessage("Kısıtlamaları aş"),
    "cancelBtn": MessageLookupByLibrary.simpleMessage("İptal"),
    "cancelDisconnects": MessageLookupByLibrary.simpleMessage("Bağlantı kopmaları"),
    "cancelDowntimes": MessageLookupByLibrary.simpleMessage("Kesintiler"),
    "cancelError7040": MessageLookupByLibrary.simpleMessage("Hata 7040"),
    "cancelLatency": MessageLookupByLibrary.simpleMessage("Gecikme"),
    "cancelMissingFeatures": MessageLookupByLibrary.simpleMessage("Eksik özellikler"),
    "cancelSpeed": MessageLookupByLibrary.simpleMessage("Hız"),
    "cancelSubscriptionPromptDesc": MessageLookupByLibrary.simpleMessage(
      "Aboneliğini iptal etmek istediğinden emin misin?",
    ),
    "cancelSubscriptionTitle": MessageLookupByLibrary.simpleMessage("Aboneliği iptal et"),
    "cancelSubscriptionWarningDesc": MessageLookupByLibrary.simpleMessage(
      "Aboneliğin iptal edilecek. Erişimin bitene kadar Mysterium VPN’i kullanmaya devam edebilirsin.",
    ),
    "cancelSurveyTellUsMoreHint": MessageLookupByLibrary.simpleMessage(
      "Daha fazla anlat (isteğe bağlı)",
    ),
    "cancelSurveyTitle": MessageLookupByLibrary.simpleMessage("İptal nedenleri"),
    "cancelTooExpensive": MessageLookupByLibrary.simpleMessage("Çok pahalı"),
    "cancelUnableToAccessBlockedSites": MessageLookupByLibrary.simpleMessage(
      "Engellenen sitelere erişemiyorum",
    ),
    "cancelUsabilityIssues": MessageLookupByLibrary.simpleMessage("Kullanılabilirlik sorunları"),
    "cancelYourSubsMess": MessageLookupByLibrary.simpleMessage(
      "Hesabını silmeden önce App Store aboneliklerinden aboneliğini iptal et.",
    ),
    "cancellationDateLbl": MessageLookupByLibrary.simpleMessage("İptal tarihi:"),
    "cancelled": MessageLookupByLibrary.simpleMessage("İptal edildi"),
    "changeIpOnReconnect": MessageLookupByLibrary.simpleMessage(
      "Yeniden bağlanınca IP\'yi değiştir",
    ),
    "changeIpOnReconnectDesc": MessageLookupByLibrary.simpleMessage(
      "Her bağlandığında farklı bir IP kullan",
    ),
    "checkSubsStatusFailedDesc": MessageLookupByLibrary.simpleMessage(
      "Plan bilgilerine ulaşamıyoruz.",
    ),
    "checkSubsStatusFailedTitle": MessageLookupByLibrary.simpleMessage(
      "Plan bilgileri mevcut değil",
    ),
    "checkSubsStatusTitle": MessageLookupByLibrary.simpleMessage("Plan bilgileri alınıyor..."),
    "checkYourEmail": MessageLookupByLibrary.simpleMessage("E-postanı kontrol et"),
    "cityIpsNotAvailableOnPlan": MessageLookupByLibrary.simpleMessage(
      "Şehir bazlı IP\'ler mevcut planında kullanılamıyor.",
    ),
    "clearSearchBtn": MessageLookupByLibrary.simpleMessage("Aramayı temizle"),
    "closeBtn": MessageLookupByLibrary.simpleMessage("Kapat"),
    "communicationLbl": MessageLookupByLibrary.simpleMessage("İletişim"),
    "communicationLblDesktop": MessageLookupByLibrary.simpleMessage("İLETİŞİM"),
    "completeBtn": MessageLookupByLibrary.simpleMessage("Tamamla"),
    "confirm": MessageLookupByLibrary.simpleMessage("Onayla"),
    "connect": MessageLookupByLibrary.simpleMessage("Bağlan"),
    "connectBestServer": MessageLookupByLibrary.simpleMessage("En iyi sunucu"),
    "connectToLocationBtn": m13,
    "connected": MessageLookupByLibrary.simpleMessage("Bağlandı"),
    "connectedSince": MessageLookupByLibrary.simpleMessage("Bağlantı süresi"),
    "connecting": MessageLookupByLibrary.simpleMessage("Bağlanıyor"),
    "connectingToPaymentProcesor": MessageLookupByLibrary.simpleMessage(
      "Ödeme işlemcisine bağlanılıyor...",
    ),
    "connection": MessageLookupByLibrary.simpleMessage("Bağlantı"),
    "connectionDetails": MessageLookupByLibrary.simpleMessage("Bağlantı ayrıntıları"),
    "connectionSettingLbl": MessageLookupByLibrary.simpleMessage("Bağlantı ve Koruma"),
    "connectionTimeout": MessageLookupByLibrary.simpleMessage(
      "Bağlantı zaman aşımına uğradı. Lütfen daha sonra tekrar dene. Sorun devam ederse destek ekibiyle iletişime geç",
    ),
    "consistentSpeedReason": MessageLookupByLibrary.simpleMessage("Tutarlı hız"),
    "consumeLink": MessageLookupByLibrary.simpleMessage(
      "Yalnızca talep eden cihazda çalışır - devam etmek için e-postandaki bağlantıya dokun.",
    ),
    "continueBtn": MessageLookupByLibrary.simpleMessage("Devam et"),
    "continueCancellationOnWebDesc": MessageLookupByLibrary.simpleMessage(
      "İptali tamamlamak için Mysterium VPN web sitesine yönlendirileceksin.",
    ),
    "continueCancellationOnWebTitle": MessageLookupByLibrary.simpleMessage(
      "İptale web’de devam et",
    ),
    "continueToCancelBtn": MessageLookupByLibrary.simpleMessage("İptale devam et"),
    "continueToWebBtn": MessageLookupByLibrary.simpleMessage("Siteye git"),
    "continueWithApple": MessageLookupByLibrary.simpleMessage("Apple ile devam et"),
    "continueWithEmail": MessageLookupByLibrary.simpleMessage("E-posta ile devam et"),
    "continueWithGoogle": MessageLookupByLibrary.simpleMessage("Google ile devam et"),
    "copyLink": MessageLookupByLibrary.simpleMessage("Bağlantıyı kopyala ve tarayıcına yapıştır"),
    "couponCodeCopied": m14,
    "dark": MessageLookupByLibrary.simpleMessage("Koyu"),
    "dataCentreComparisonCardItem1": MessageLookupByLibrary.simpleMessage("Kolayca tespit edilir"),
    "dataCentreComparisonCardItem2": MessageLookupByLibrary.simpleMessage("Sık sık engellenir"),
    "dataCentreComparisonCardItem3": MessageLookupByLibrary.simpleMessage("Daha az gizli"),
    "dataCentreComparisonCardLbl": MessageLookupByLibrary.simpleMessage("VERİ MERKEZİ IP\'LERİ"),
    "dataCentreComparisonCardTitle": MessageLookupByLibrary.simpleMessage("Çoğu VPN"),
    "datacenterIpBadge": MessageLookupByLibrary.simpleMessage("Veri merkezi IP\'si"),
    "de": MessageLookupByLibrary.simpleMessage("Almanca"),
    "deleteAccount": MessageLookupByLibrary.simpleMessage("Hesabı sil"),
    "deleteAccountQuestion": MessageLookupByLibrary.simpleMessage("Hesap silinsin mi?"),
    "deleteBtn": MessageLookupByLibrary.simpleMessage("Sil"),
    "deviceLimitReachedDesc": MessageLookupByLibrary.simpleMessage(
      "Bağlı cihaz sayısının üst sınırına ulaştın. Yeni bir cihaz eklemek için hesabından mevcut bir cihazı kaldır.",
    ),
    "deviceLimitReachedOpenDashboard": MessageLookupByLibrary.simpleMessage("Panosu aç"),
    "deviceLimitReachedTitle": MessageLookupByLibrary.simpleMessage("Cihaz Sınırına Ulaşıldı"),
    "diagnosticsAllGood": MessageLookupByLibrary.simpleMessage("Her şey yolunda"),
    "diagnosticsAllowed": MessageLookupByLibrary.simpleMessage("İzin verildi"),
    "diagnosticsApi": MessageLookupByLibrary.simpleMessage("Mysterium VPN hizmeti"),
    "diagnosticsApiError": MessageLookupByLibrary.simpleMessage(
      "Bir hatayla yanıt verdi. Daha sonra tekrar dene.",
    ),
    "diagnosticsApiUnreachable": MessageLookupByLibrary.simpleMessage(
      "Ulaşılamıyor. Daha sonra veya başka bir ağda tekrar dene.",
    ),
    "diagnosticsAppSection": MessageLookupByLibrary.simpleMessage("Uygulama ve hesap"),
    "diagnosticsAppVersion": MessageLookupByLibrary.simpleMessage("Uygulama sürümü"),
    "diagnosticsAppVersionLatest": m15,
    "diagnosticsAppVersionOutdated": m16,
    "diagnosticsClock": MessageLookupByLibrary.simpleMessage("Tarih ve saat"),
    "diagnosticsClockRight": MessageLookupByLibrary.simpleMessage("Doğru"),
    "diagnosticsClockWrong": MessageLookupByLibrary.simpleMessage(
      "Cihazının saati yanlış. Otomatik tarih ve saati aç.",
    ),
    "diagnosticsContactSupportBtn": MessageLookupByLibrary.simpleMessage("Desteğe ulaş"),
    "diagnosticsCopyReportBtn": MessageLookupByLibrary.simpleMessage("Raporu kopyala"),
    "diagnosticsDns": MessageLookupByLibrary.simpleMessage("Alan adı sorgusu (DNS)"),
    "diagnosticsDnsDown": MessageLookupByLibrary.simpleMessage(
      "Adresimiz bulunamadı. Başka bir ağ veya DNS sunucusu dene.",
    ),
    "diagnosticsInternet": MessageLookupByLibrary.simpleMessage("İnternet bağlantısı"),
    "diagnosticsInternetDown": MessageLookupByLibrary.simpleMessage(
      "Bağlantı yok. Wi-Fi veya mobil verini kontrol et.",
    ),
    "diagnosticsIssuesFound": MessageLookupByLibrary.simpleMessage(
      "Bazı şeylere göz atman gerekiyor",
    ),
    "diagnosticsLatency": m17,
    "diagnosticsLbl": MessageLookupByLibrary.simpleMessage("Tanılama"),
    "diagnosticsLiveUpdates": MessageLookupByLibrary.simpleMessage("Canlı güncellemeler"),
    "diagnosticsLiveUpdatesDown": MessageLookupByLibrary.simpleMessage(
      "Bağlı değil. Uygulama çalışır, ancak değişiklikler geç görünebilir.",
    ),
    "diagnosticsNetworkSection": MessageLookupByLibrary.simpleMessage("Ağ"),
    "diagnosticsNotChecked": MessageLookupByLibrary.simpleMessage("Kontrol edilemedi"),
    "diagnosticsNotificationsOff": MessageLookupByLibrary.simpleMessage(
      "Sistem ayarlarında kapalı",
    ),
    "diagnosticsOtherVpn": MessageLookupByLibrary.simpleMessage("Diğer VPN uygulamaları"),
    "diagnosticsOtherVpnOn": MessageLookupByLibrary.simpleMessage(
      "Başka bir VPN açık görünüyor. Bağlanmadan önce onu kapat.",
    ),
    "diagnosticsReportCopied": MessageLookupByLibrary.simpleMessage(
      "Rapor kopyalandı. Desteğe yazdığın mesaja yapıştır.",
    ),
    "diagnosticsReportNote": MessageLookupByLibrary.simpleMessage(
      "IP adresin ve e-postan raporda yer almaz.",
    ),
    "diagnosticsRunAgainBtn": MessageLookupByLibrary.simpleMessage("Tekrar kontrol et"),
    "diagnosticsRunning": MessageLookupByLibrary.simpleMessage("Kontrol ediliyor…"),
    "diagnosticsSignedIn": MessageLookupByLibrary.simpleMessage("Giriş yapıldı"),
    "diagnosticsSignedOut": MessageLookupByLibrary.simpleMessage("Giriş yapılmadı"),
    "diagnosticsSubscriptionActive": MessageLookupByLibrary.simpleMessage("Etkin"),
    "diagnosticsTunnel": MessageLookupByLibrary.simpleMessage("VPN bağlantısı"),
    "diagnosticsTunnelBypassed": MessageLookupByLibrary.simpleMessage(
      "Trafiğin bir kısmı VPN dışından gidiyor olabilir. Bağlantıyı kesip yeniden bağlan.",
    ),
    "diagnosticsTunnelNoTraffic": MessageLookupByLibrary.simpleMessage(
      "Bağlı, ancak trafik geçmiyor. IP\'ni yenile veya başka bir konum seç.",
    ),
    "diagnosticsTunnelOff": MessageLookupByLibrary.simpleMessage("Bağlı değil"),
    "diagnosticsUdp": MessageLookupByLibrary.simpleMessage("UDP trafiği"),
    "diagnosticsUdpBlocked": MessageLookupByLibrary.simpleMessage(
      "UDP üzerinden yanıt yok. WireGuard buna ihtiyaç duyar; başka bir protokol veya ağ dene.",
    ),
    "diagnosticsUdpBlockedUnused": MessageLookupByLibrary.simpleMessage(
      "UDP üzerinden yanıt yok. Şu anki protokolün onsuz da çalışır.",
    ),
    "diagnosticsVpnPermission": MessageLookupByLibrary.simpleMessage("VPN izni"),
    "diagnosticsVpnPermissionMissing": MessageLookupByLibrary.simpleMessage(
      "Eksik. Bağlan düğmesine bas ve sistemin isteğini kabul et.",
    ),
    "diagnosticsVpnSection": MessageLookupByLibrary.simpleMessage("VPN"),
    "diagnosticsWorking": MessageLookupByLibrary.simpleMessage("Çalışıyor"),
    "disconnect": MessageLookupByLibrary.simpleMessage("Bağlantıyı kes"),
    "disconnected": MessageLookupByLibrary.simpleMessage("Bağlantı kesildi"),
    "disconnecting": MessageLookupByLibrary.simpleMessage("Bağlantı kesiliyor"),
    "discountedPriceLabel": MessageLookupByLibrary.simpleMessage("Yalnızca"),
    "dismissNewIpPreview": MessageLookupByLibrary.simpleMessage("Yeni IP önizlemesini kapat"),
    "dns": MessageLookupByLibrary.simpleMessage("DNS koruması"),
    "dnsDesc": MessageLookupByLibrary.simpleMessage("DNS sızıntılarını önler"),
    "doneBtn": MessageLookupByLibrary.simpleMessage("Tamam"),
    "duration": MessageLookupByLibrary.simpleMessage("Süre"),
    "email": MessageLookupByLibrary.simpleMessage("E-posta adresi"),
    "emailIsNotValid": MessageLookupByLibrary.simpleMessage("E-posta adresi geçerli değil"),
    "emailIsRequired": MessageLookupByLibrary.simpleMessage("E-posta adresi gerekli"),
    "emailNotificationsSetting": MessageLookupByLibrary.simpleMessage("E-posta Bildirimleri"),
    "emailSentTo": m18,
    "en": MessageLookupByLibrary.simpleMessage("İngilizce"),
    "es": MessageLookupByLibrary.simpleMessage("İspanyolca"),
    "existingSubscriptionDesc": m19,
    "existingSubscriptionTitle": MessageLookupByLibrary.simpleMessage(
      "Çıkış yapıp e-postanla deneyebilir veya bu uyarıyı yoksayabilirsin",
    ),
    "extendPlanOffer": m20,
    "failedToConnectError": m21,
    "failedToSubmitFeedback": MessageLookupByLibrary.simpleMessage(
      "Geri bildirim gönderilemedi. Lütfen tekrar dene.",
    ),
    "failedToSubscribe": MessageLookupByLibrary.simpleMessage(
      "Aboneliğinle ilgili bir sorun oluştu. Lütfen tekrar dene!",
    ),
    "failedToVerifySubs": MessageLookupByLibrary.simpleMessage(
      "Son abonelik satın alımını doğrulayamadık. Tekrar denemek için aşağıdaki düğmeye dokun.",
    ),
    "favoriteIpAddAction": MessageLookupByLibrary.simpleMessage("Favori IP\'lere ekle"),
    "favoriteIpAddedToast": MessageLookupByLibrary.simpleMessage("IP favorilere eklendi"),
    "favoriteIpLimitReached": MessageLookupByLibrary.simpleMessage(
      "Favori IP sınırına ulaşıldı. Yeni bir IP kaydetmek için birini kaldır.",
    ),
    "favoriteIpRemoveAction": MessageLookupByLibrary.simpleMessage("Favori IP\'lerden çıkar"),
    "favoriteIpRemovedToast": MessageLookupByLibrary.simpleMessage("IP favorilerden kaldırıldı"),
    "favoriteIpUnavailableError": MessageLookupByLibrary.simpleMessage(
      "Bu favori IP artık kullanılamıyor.",
    ),
    "favoriteIpsDisclaimer": MessageLookupByLibrary.simpleMessage(
      "Kayıtlı IP\'lerin kullanılabilirliği zamanla değişebilir. Favori IP\'n kullanılamaz hale geldi, bu yüzden seni en yakın kullanılabilir konuma bağladık.",
    ),
    "favoriteIpsEmptyBody": MessageLookupByLibrary.simpleMessage(
      "Bağlan ve hızlı erişim için bir IP kaydetmek üzere bağlantı kartındaki kalbe dokun.",
    ),
    "favoriteIpsEmptyTitle": MessageLookupByLibrary.simpleMessage("Henüz favori IP yok"),
    "favoriteIpsLabel": MessageLookupByLibrary.simpleMessage("Favori IP\'ler"),
    "favoriteIpsLockedBody": MessageLookupByLibrary.simpleMessage(
      "Sana en uygun IP\'leri kaydetmek ve ihtiyacın olduğunda hızlıca erişmek için Plus ya da Pro\'ya yükselt.",
    ),
    "favoriteIpsLockedTitle": MessageLookupByLibrary.simpleMessage("Favori IP\'leri kaydet"),
    "favoriteIpsNotAvailableOnPlan": MessageLookupByLibrary.simpleMessage(
      "Kayıtlı IP\'ler mevcut planında kullanılamıyor.",
    ),
    "favoriteIpsTab": MessageLookupByLibrary.simpleMessage("Favoriler"),
    "favoriteIpsUnavailableHeading": MessageLookupByLibrary.simpleMessage("Kullanılamayan IP\'ler"),
    "favoriteIpsUpgradePlan": MessageLookupByLibrary.simpleMessage("Planı yükselt"),
    "featureToggleMinVersionNotSatisfied": MessageLookupByLibrary.simpleMessage(
      "Uygulama sürümün güncel değil. Kullanmaya devam etmek için lütfen uygulamayı güncelle.",
    ),
    "formValidationError": MessageLookupByLibrary.simpleMessage(
      "Geçersiz form verisi. Lütfen alanları kontrol edip tekrar dene.",
    ),
    "fr": MessageLookupByLibrary.simpleMessage("Fransızca"),
    "france": MessageLookupByLibrary.simpleMessage("Fransa"),
    "frequentDisconnectsReason": MessageLookupByLibrary.simpleMessage("Sık bağlantı kesilmesi"),
    "fullPriceLabel": MessageLookupByLibrary.simpleMessage("Tam fiyat:"),
    "germany": MessageLookupByLibrary.simpleMessage("Almanya"),
    "getAPlanBtn": MessageLookupByLibrary.simpleMessage("Plan al"),
    "getNewIPAddress": MessageLookupByLibrary.simpleMessage("Yenilemede yeni bir IP adresi al"),
    "getSubscriptionModalDesc": MessageLookupByLibrary.simpleMessage(
      "Bağlantını güvence altına al ve anında gizli gezinmenin keyfini çıkar",
    ),
    "getSubscriptionModalTitle": m22,
    "getSubscriptionPlanBtn": m23,
    "gettingIPAddress": MessageLookupByLibrary.simpleMessage("IP adresi alınıyor..."),
    "goBackButton": MessageLookupByLibrary.simpleMessage("Geri dön"),
    "goToLoginBtn": MessageLookupByLibrary.simpleMessage("Girişe git"),
    "hapticFeedbackSettingDesc": MessageLookupByLibrary.simpleMessage(
      "Bağlanırken, bağlantı kesilirken ve seçim yaparken titreşim",
    ),
    "hapticFeedbackSettingLbl": MessageLookupByLibrary.simpleMessage("Dokunsal geri bildirim"),
    "helpSupportLbl": MessageLookupByLibrary.simpleMessage("Yardım ve Destek"),
    "hi": MessageLookupByLibrary.simpleMessage("Hintçe"),
    "hiddenLbl": MessageLookupByLibrary.simpleMessage("Gizli"),
    "highLatencyReason": MessageLookupByLibrary.simpleMessage("Yüksek gecikme"),
    "highSpeed": MessageLookupByLibrary.simpleMessage("Veri merkezi"),
    "homeLbl": MessageLookupByLibrary.simpleMessage("Ana sayfa"),
    "id": MessageLookupByLibrary.simpleMessage("Endonezce"),
    "incorrectLocationReason": MessageLookupByLibrary.simpleMessage("Hatalı konum"),
    "incorrectMagicLink": MessageLookupByLibrary.simpleMessage(
      "Hatalı sihirli bağlantı. Lütfen tekrar dene.",
    ),
    "ipAddressLbl": MessageLookupByLibrary.simpleMessage("IP adresi"),
    "ipDetails": MessageLookupByLibrary.simpleMessage("IP ayrıntıları"),
    "ipPool": MessageLookupByLibrary.simpleMessage("IP havuzu"),
    "ipPoolLabel": m24,
    "ipRefreshExhaustedCity": m25,
    "ipRefreshExhaustedCountry": m26,
    "ipRefreshLimitReached": m27,
    "ipType": MessageLookupByLibrary.simpleMessage("IP türü"),
    "ipTypeDataCenter": MessageLookupByLibrary.simpleMessage("Veri merkezi IP\'leri"),
    "ipTypeDataCenterDisclaimer": MessageLookupByLibrary.simpleMessage(
      "Hız ve performans için optimize edilmiş veri merkezi IP\'leri.",
    ),
    "ipTypeDataCenterTab": MessageLookupByLibrary.simpleMessage("Veri merkezi"),
    "ipTypeResidential": MessageLookupByLibrary.simpleMessage("Konut IP\'leri"),
    "ipTypeResidentialDisclaimer": MessageLookupByLibrary.simpleMessage(
      "Gerçek hanelerce sağlanır. Neredeyse tespit edilemez ama daha az kararlıdır.",
    ),
    "ipTypeResidentialTab": MessageLookupByLibrary.simpleMessage("Konut"),
    "ipTypeResidentialTooltipBody": MessageLookupByLibrary.simpleMessage(
      "Konut IP\'leri gerçek ev cihazlarınca sağlanır, bu yüzden kullanılabilirlik zamanla değişebilir.\n\nBir düğüm çevrimdışı olursa uygulama seni en yakın kullanılabilir konut IP\'sine yeniden bağlar.",
    ),
    "ipTypeResidentialTooltipTitle": MessageLookupByLibrary.simpleMessage(
      "IP\'m neden değişebilir?",
    ),
    "it": MessageLookupByLibrary.simpleMessage("İtalyanca"),
    "italy": MessageLookupByLibrary.simpleMessage("İtalya"),
    "ja": MessageLookupByLibrary.simpleMessage("Japonca"),
    "keepSubscriptionBtn": MessageLookupByLibrary.simpleMessage("Aboneliği koru"),
    "killSwitch": MessageLookupByLibrary.simpleMessage("Kill switch"),
    "killSwitchDesc": MessageLookupByLibrary.simpleMessage(
      "VPN bağlantısı kesilirse internet trafiğini engeller",
    ),
    "languageSettingLbl": MessageLookupByLibrary.simpleMessage("Dil"),
    "light": MessageLookupByLibrary.simpleMessage("Açık"),
    "linkCopied": MessageLookupByLibrary.simpleMessage("Bağlantı panoya kopyalandı!"),
    "linkExpires": MessageLookupByLibrary.simpleMessage(
      "Bağlantı 30 dakika içinde sona erer ve yalnızca bir kez kullanılabilir.",
    ),
    "location": MessageLookupByLibrary.simpleMessage("Konum"),
    "locationItemCityCount": m28,
    "locationItemNodeCount": m29,
    "locationItemStatesCount": m30,
    "locationLbl": MessageLookupByLibrary.simpleMessage("Konum"),
    "locationUnavailableAction": MessageLookupByLibrary.simpleMessage("En yakın IP\'ye bağlan"),
    "locationUnavailableSubtitle": MessageLookupByLibrary.simpleMessage(
      "En yakın IP\'ye bağlan - ya da manuel olarak seç",
    ),
    "locationUnavailableTitle": m31,
    "locationsUpdateFailed": m32,
    "locationsUpdated": m33,
    "loginSessionExpired": MessageLookupByLibrary.simpleMessage(
      "Oturumunun süresi doldu. Lütfen tekrar giriş yap.",
    ),
    "loginSignupLabel": MessageLookupByLibrary.simpleMessage("Giriş yap veya kayıt ol"),
    "logout": MessageLookupByLibrary.simpleMessage("Çıkış yap"),
    "logoutConfirmationDesc": MessageLookupByLibrary.simpleMessage(
      "Çıkış yapmak üzeresin. Emin misin?",
    ),
    "logoutConfirmationTitle": MessageLookupByLibrary.simpleMessage("Çıkış yap"),
    "logoutVPNConnectedDesc": MessageLookupByLibrary.simpleMessage(
      "VPN açık. Çıkış yapmaya devam edersen VPN sunucusuyla bağlantın kesilir.",
    ),
    "lowLatencyReason": MessageLookupByLibrary.simpleMessage("Düşük gecikme"),
    "madridLbl": MessageLookupByLibrary.simpleMessage("Madrid, İspanya 🇪🇸"),
    "malwareLbl": MessageLookupByLibrary.simpleMessage("Kötü amaçlı yazılım"),
    "manageFavoriteIpsBtn": MessageLookupByLibrary.simpleMessage("Yönet"),
    "manageOnWebBtn": MessageLookupByLibrary.simpleMessage("Web\'de yönet"),
    "marketingConsentPopupDesc": MessageLookupByLibrary.simpleMessage(
      "Mysterium Network\'ten e-posta güncellemeleri, gizlilik ipuçları ve özel teklifler almak ister misin?",
    ),
    "marketingConsentPopupTitle": MessageLookupByLibrary.simpleMessage("E-postayla güncel kal"),
    "month": MessageLookupByLibrary.simpleMessage("ay"),
    "monthly": MessageLookupByLibrary.simpleMessage("aylık"),
    "myIp": MessageLookupByLibrary.simpleMessage("IP adresim"),
    "navLocations": MessageLookupByLibrary.simpleMessage("Konumlar"),
    "navMap": MessageLookupByLibrary.simpleMessage("Harita"),
    "navProducts": MessageLookupByLibrary.simpleMessage("Ürünler"),
    "nextBilling": m34,
    "nextBillingDateLbl": MessageLookupByLibrary.simpleMessage("Sonraki fatura tarihi:"),
    "no": MessageLookupByLibrary.simpleMessage("Hayır"),
    "noActiveSubsDesc": MessageLookupByLibrary.simpleMessage("Etkin aboneliğin yok"),
    "noEmailApp": MessageLookupByLibrary.simpleMessage("Cihazında e-posta uygulaması yok."),
    "noLocationsFound": MessageLookupByLibrary.simpleMessage("Konum bulunamadı"),
    "noServersAvailable": MessageLookupByLibrary.simpleMessage("Kullanılabilir sunucu yok"),
    "noServersAvailableSub": MessageLookupByLibrary.simpleMessage(
      "Bağlantı sorunu var ve kullanılabilir sunucu yok. Lütfen daha sonra dene.",
    ),
    "noSubscriptionAction": MessageLookupByLibrary.simpleMessage("Planı al"),
    "noSubscriptionTitle": MessageLookupByLibrary.simpleMessage("Etkin plan yok"),
    "noneLbl": MessageLookupByLibrary.simpleMessage("Hiçbiri"),
    "notAvailableMsg": MessageLookupByLibrary.simpleMessage("Kullanılamıyor"),
    "notNowBtn": MessageLookupByLibrary.simpleMessage("Şimdi değil"),
    "notReadyToCancelTitle": MessageLookupByLibrary.simpleMessage(
      "Henüz iptal etmeye hazır değil misin?",
    ),
    "nsfwLbl": MessageLookupByLibrary.simpleMessage("NSFW ve Kötü Amaçlı Yazılım"),
    "onboardingStep1Desc": MessageLookupByLibrary.simpleMessage(
      "IP adresin ve konumun web sitelerine, izleme araçlarına ve halka açık Wi-Fi ağlarına görünür durumda.",
    ),
    "onboardingStep1Title": MessageLookupByLibrary.simpleMessage("Bağlantın açıkta"),
    "onboardingStep2Desc": MessageLookupByLibrary.simpleMessage(
      "Mysterium VPN, IP adresini, ISP\'ni ve konumunu gizler; böylece gerçek gizlilikle gezinebilirsin.",
    ),
    "onboardingStep2Title": MessageLookupByLibrary.simpleMessage(
      "Gerçek kimliğini tek dokunuşla gizle",
    ),
    "onboardingStep3Desc": MessageLookupByLibrary.simpleMessage(
      "Konut IP\'leriyle bağlantın doğal görünür - tipik VPN trafiği gibi değil.",
    ),
    "onboardingStep3Title": MessageLookupByLibrary.simpleMessage("Tüm VPN\'ler aynı çalışmaz"),
    "openEmailApp": MessageLookupByLibrary.simpleMessage("E-posta uygulamasını aç"),
    "openSystemSettingsBtn": MessageLookupByLibrary.simpleMessage("Sistem ayarlarını aç"),
    "optional": MessageLookupByLibrary.simpleMessage("isteğe bağlı"),
    "or": MessageLookupByLibrary.simpleMessage("VEYA"),
    "orSelectCountryManually": MessageLookupByLibrary.simpleMessage(
      "Seni en iyi sunucuya bağlayacağız - ya da manuel olarak bir ülke seçebilirsin.",
    ),
    "otherReason": MessageLookupByLibrary.simpleMessage("Diğer..."),
    "pauseDurationRequiredError": MessageLookupByLibrary.simpleMessage(
      "Lütfen bir duraklatma süresi seç.",
    ),
    "pauseForMonths": m35,
    "pauseSubscriptionBtn": MessageLookupByLibrary.simpleMessage("Aboneliği duraklat"),
    "pauseSubscriptionFailed": MessageLookupByLibrary.simpleMessage(
      "Aboneliğin duraklatılamadı. Lütfen tekrar dene.",
    ),
    "pauseSubscriptionInfoDesc": MessageLookupByLibrary.simpleMessage(
      "Aboneliğini faturalandırma döngüsü başına bir kez duraklatabilirsin.",
    ),
    "paused": MessageLookupByLibrary.simpleMessage("Duraklatıldı"),
    "pausedUntil": m36,
    "pendingTransactionMessage": MessageLookupByLibrary.simpleMessage(
      "Devam eden bir ödeme işlemin zaten var. Yeni bir işlem başlatmadan önce lütfen bunu tamamla.",
    ),
    "perMonth": MessageLookupByLibrary.simpleMessage("ay"),
    "pl": MessageLookupByLibrary.simpleMessage("Lehçe"),
    "planAlreadyPurchasedMsg": MessageLookupByLibrary.simpleMessage(
      "Her şey hazır! Bu plan zaten etkin.",
    ),
    "plan_2_years": MessageLookupByLibrary.simpleMessage("2 Yıllık Plan"),
    "plan_2_years_basic": MessageLookupByLibrary.simpleMessage("Basic 2 yıl"),
    "plan_2_years_plus": MessageLookupByLibrary.simpleMessage("Plus 2 yıl"),
    "plan_2_years_pro": MessageLookupByLibrary.simpleMessage("Pro 2 yıl"),
    "plan_6_months": MessageLookupByLibrary.simpleMessage("6 Aylık Plan"),
    "plan_monthly": MessageLookupByLibrary.simpleMessage("Aylık Plan"),
    "plan_monthly_basic": MessageLookupByLibrary.simpleMessage("Basic aylık"),
    "plan_monthly_plus": MessageLookupByLibrary.simpleMessage("Plus aylık"),
    "plan_monthly_pro": MessageLookupByLibrary.simpleMessage("Pro aylık"),
    "plan_yearly": MessageLookupByLibrary.simpleMessage("Yıllık Plan"),
    "plan_yearly_basic": MessageLookupByLibrary.simpleMessage("Basic yıllık"),
    "plan_yearly_plus": MessageLookupByLibrary.simpleMessage("Plus yıllık"),
    "plan_yearly_pro": MessageLookupByLibrary.simpleMessage("Pro yıllık"),
    "poland": MessageLookupByLibrary.simpleMessage("Polonya"),
    "preferences": MessageLookupByLibrary.simpleMessage("Tercihler"),
    "priceIncludesVat": MessageLookupByLibrary.simpleMessage("Fiyata geçerli KDV dahildir."),
    "pricingPlanSeePlansBtn": MessageLookupByLibrary.simpleMessage("Tüm planları gör"),
    "privacyPolicy": MessageLookupByLibrary.simpleMessage("Gizlilik Politikası"),
    "processingPayment": MessageLookupByLibrary.simpleMessage(
      "Ödemeni işliyoruz. Kısa süre içinde her şey hazır olacak…",
    ),
    "productsActivePlanWebSyncAlert": MessageLookupByLibrary.simpleMessage(
      "Zaten etkin bir planın var. Web\'de yükselt - değişiklikler otomatik senkronize olur",
    ),
    "productsAllPlansLbl": MessageLookupByLibrary.simpleMessage("Tüm planlar:"),
    "productsBasicDescription": MessageLookupByLibrary.simpleMessage(
      "Günlük gizlilik için temel özellikler",
    ),
    "productsDuration1Month": MessageLookupByLibrary.simpleMessage("1 ay"),
    "productsDuration1Year": MessageLookupByLibrary.simpleMessage("1 Yıl"),
    "productsDuration2Year": MessageLookupByLibrary.simpleMessage("2 Yıl"),
    "productsExploreSubtitle": MessageLookupByLibrary.simpleMessage(
      "Planları ve özellikleri keşfet",
    ),
    "productsManageSubtitle": MessageLookupByLibrary.simpleMessage("Web\'de yönet ve yükselt"),
    "productsMaxPlanAlert": MessageLookupByLibrary.simpleMessage(
      "Zaten mevcut en yüksek plandasın.",
    ),
    "productsNotAvailable": MessageLookupByLibrary.simpleMessage(
      "Şu anda kullanılabilir ürün yok. Lütfen daha sonra tekrar dene.",
    ),
    "productsPlusDescription": MessageLookupByLibrary.simpleMessage(
      "Daha fazla cihaz, daha fazla konum",
    ),
    "productsProDescription": MessageLookupByLibrary.simpleMessage(
      "Yoğun kullanıcılar için maksimum koruma",
    ),
    "productsSubscribeWebAlert": MessageLookupByLibrary.simpleMessage(
      "Abonelikler web\'de yönetilir. Planın uygulamaya otomatik senkronize olur.",
    ),
    "productsSubscribeWebSubtitle": MessageLookupByLibrary.simpleMessage("Web\'de abone ol"),
    "productsTitle": MessageLookupByLibrary.simpleMessage("VPN ürünleri"),
    "protectedLbl": MessageLookupByLibrary.simpleMessage("KORUMALI"),
    "protocol": MessageLookupByLibrary.simpleMessage("Protokol"),
    "protocolPickerSettingDesc": MessageLookupByLibrary.simpleMessage(
      "VPN protokolünü değiştirmek bağlantını kesecek. Sonrasında yeniden bağlanman gerekir.",
    ),
    "protocolPickerSettingTitle": MessageLookupByLibrary.simpleMessage(
      "VPN protokolünü değiştirme",
    ),
    "pt": MessageLookupByLibrary.simpleMessage("Portekizce"),
    "ptBR": MessageLookupByLibrary.simpleMessage("Brezilya Portekizcesi"),
    "pushNotificationsConsentPopupDesc": MessageLookupByLibrary.simpleMessage(
      "Yeni özellikler, faydalı ipuçları ve özel teklifler hakkında bildirim al - yalnızca yararlı güncellemeler.",
    ),
    "pushNotificationsConsentPopupTitle": MessageLookupByLibrary.simpleMessage(
      "Anlık bildirimlerle güncel kal",
    ),
    "pushNotificationsSetting": MessageLookupByLibrary.simpleMessage("Anlık Bildirimler"),
    "pushNotificationsSettingDesc": MessageLookupByLibrary.simpleMessage(
      "Ürün güncellemeleri, ipuçları ve özel teklifler",
    ),
    "qaToolboxLbl": MessageLookupByLibrary.simpleMessage("QA Toolbox"),
    "quitAppConnectedDesc": MessageLookupByLibrary.simpleMessage(
      "Bağlısın. Çıkarsan Mysterium VPN kapanacak ve VPN bağlantın kesilecek.",
    ),
    "quitAppDesc": MessageLookupByLibrary.simpleMessage(
      "Mysterium VPN kapanacak ve arka planda çalışmayı durduracak.",
    ),
    "quitAppTitle": MessageLookupByLibrary.simpleMessage("Mysterium VPN kapatılsın mı?"),
    "quitBtn": MessageLookupByLibrary.simpleMessage("Çık"),
    "rateConnection": MessageLookupByLibrary.simpleMessage("Bağlantın nasıl?"),
    "rateConnectionDislike": MessageLookupByLibrary.simpleMessage("Neyi beğenmedin?"),
    "rateConnectionLike": MessageLookupByLibrary.simpleMessage("Neyi beğendin?"),
    "recentLocations": MessageLookupByLibrary.simpleMessage("Son konumlar"),
    "redeemDiscountCode": MessageLookupByLibrary.simpleMessage("İndirim kodunu kullan"),
    "redirectToLoginPage": MessageLookupByLibrary.simpleMessage(
      "Hesabın başarıyla silindi. Giriş ekranına yönlendirileceksin.",
    ),
    "refresh": MessageLookupByLibrary.simpleMessage("Yenile"),
    "refreshIP": MessageLookupByLibrary.simpleMessage("IP\'yi yenile"),
    "refreshIPAddress": MessageLookupByLibrary.simpleMessage("IP adresini yenile"),
    "refreshIn": m37,
    "refreshLocationsTooltip": m38,
    "renewsOn": m39,
    "resetAppDesc": MessageLookupByLibrary.simpleMessage("Bir şey çalışmadığında sıfırla"),
    "resetAppDialogContent": MessageLookupByLibrary.simpleMessage(
      "Uygulamayı sıfırlamaya devam edersen Mysterium VPN bağlantın kesilir.",
    ),
    "resetAppDialogTitle": MessageLookupByLibrary.simpleMessage("VPN bağlantısı şu anda etkin"),
    "resetAppFailed": MessageLookupByLibrary.simpleMessage(
      "Uygulama sıfırlanamadı. Lütfen tekrar dene.",
    ),
    "resetAppSuccess": MessageLookupByLibrary.simpleMessage("Uygulama başarıyla sıfırlandı."),
    "resetAppTitle": MessageLookupByLibrary.simpleMessage("Uygulamayı sıfırla"),
    "resetBtn": MessageLookupByLibrary.simpleMessage("Sıfırla"),
    "residential": MessageLookupByLibrary.simpleMessage("Konut"),
    "residentialCentreComparisonCardItem1": MessageLookupByLibrary.simpleMessage(
      "Gerçek kullanıcı gibi görünür",
    ),
    "residentialCentreComparisonCardItem2": MessageLookupByLibrary.simpleMessage(
      "Tespiti daha zor",
    ),
    "residentialCentreComparisonCardItem3": MessageLookupByLibrary.simpleMessage("Daha az engel"),
    "residentialCentreComparisonCardLbl": MessageLookupByLibrary.simpleMessage("KONUT IP\'LERİ"),
    "residentialEducationBlock1Body": MessageLookupByLibrary.simpleMessage(
      "Konut IP\'leri gerçek ev cihazlarından gelir; böylece trafiğin normal internet kullanımı gibi görünür.",
    ),
    "residentialEducationBlock1Title": MessageLookupByLibrary.simpleMessage("Gerçek ev cihazları"),
    "residentialEducationBlock2Body": MessageLookupByLibrary.simpleMessage(
      "Bu IP\'ler gerçek cihazlardan geldiği için bazı düğümler zaman zaman çevrimdışı olabilir.",
    ),
    "residentialEducationBlock2Title": MessageLookupByLibrary.simpleMessage(
      "Kullanılabilirlik değişebilir",
    ),
    "residentialEducationBlock3Body": MessageLookupByLibrary.simpleMessage(
      "Mevcut IP\'n kullanılamaz hale gelirse uygulama seni en yakın kullanılabilir konut IP\'sine yeniden bağlar.",
    ),
    "residentialEducationBlock3Title": MessageLookupByLibrary.simpleMessage(
      "Otomatik yeniden bağlanma",
    ),
    "residentialEducationGotIt": MessageLookupByLibrary.simpleMessage("Anladım"),
    "residentialEducationSubtitle": MessageLookupByLibrary.simpleMessage(
      "Konut IP\'leri veri merkezi IP\'lerinden farklıdır. İşte beklemen gerekenler.",
    ),
    "residentialEducationTitle": MessageLookupByLibrary.simpleMessage(
      "Konut IP\'leri nasıl çalışır",
    ),
    "residentialIpBadge": MessageLookupByLibrary.simpleMessage("Konut IP\'si"),
    "residentialIpsNotAvailableOnPlan": MessageLookupByLibrary.simpleMessage(
      "Konut IP\'leri mevcut planında kullanılamıyor.",
    ),
    "resumeBtn": MessageLookupByLibrary.simpleMessage("Sürdür"),
    "resumeSubscriptionFailed": MessageLookupByLibrary.simpleMessage(
      "Aboneliğin sürdürilemedi. Lütfen tekrar dene.",
    ),
    "resumeSubscriptionPromptDesc": MessageLookupByLibrary.simpleMessage(
      "Aboneliğin hemen devam edecek.",
    ),
    "resumeSubscriptionTitle": MessageLookupByLibrary.simpleMessage("Aboneliği sürdür?"),
    "resumesOn": m40,
    "retryBtn": MessageLookupByLibrary.simpleMessage("Yeniden dene"),
    "reviewLeaveReviewBtn": MessageLookupByLibrary.simpleMessage("Yorum bırak"),
    "reviewPositiveTitle": MessageLookupByLibrary.simpleMessage(
      "Harika! Bize bir yorum bırakır mısın?",
    ),
    "reviewSatisfactionTitle": MessageLookupByLibrary.simpleMessage(
      "Bu uygulamayı başkalarına önerir misin?",
    ),
    "searchForLocations": MessageLookupByLibrary.simpleMessage("Konum ara"),
    "seePlansBtn": MessageLookupByLibrary.simpleMessage("Planları gör"),
    "selectEmailApp": MessageLookupByLibrary.simpleMessage(
      "Devam etmek için e-posta uygulaması seç",
    ),
    "semiAnnual": MessageLookupByLibrary.simpleMessage("altı ayda bir"),
    "sendAgain": m41,
    "serverUnreachableError": MessageLookupByLibrary.simpleMessage(
      "Sunucuya bağlanılamıyor. Lütfen internet bağlantını kontrol et ve tekrar dene.",
    ),
    "serviceUnavailableError": MessageLookupByLibrary.simpleMessage(
      "Geçici ağ sorunları yaşıyoruz. Lütfen daha sonra tekrar dene.",
    ),
    "settingManageBtn": MessageLookupByLibrary.simpleMessage("Yönet"),
    "settings": MessageLookupByLibrary.simpleMessage("Ayarlar"),
    "setupTunnerPermissionsDialogDesc": MessageLookupByLibrary.simpleMessage(
      "Mysterium VPN\'i kullanmak için bir VPN profili kurma iznine ihtiyacımız var.",
    ),
    "setupTunnerPermissionsDialogDisclaimer": MessageLookupByLibrary.simpleMessage(
      "Anonimliğin güvende. Tarama etkinliğinin hiçbirini görmüyor, toplamıyor veya saklamıyoruz.",
    ),
    "setupTunnerPermissionsDialogTitle": MessageLookupByLibrary.simpleMessage(
      "İznine ihtiyacımız var",
    ),
    "signIn": MessageLookupByLibrary.simpleMessage("Mysterium VPN\'e giriş yap"),
    "signInAbortedMsg": MessageLookupByLibrary.simpleMessage("Giriş iptal edildi"),
    "signInBtn": MessageLookupByLibrary.simpleMessage("Giriş yap"),
    "signInDisclaimer": MessageLookupByLibrary.simpleMessage(
      "Mysterium VPN çevrimiçi etkinliklerini kaydetmez ve sana, cihazına, IP adresine veya e-postana hiçbir kayıt bağlanmaz. Giriş yaparak şunları kabul edersin:",
    ),
    "sixMonths": MessageLookupByLibrary.simpleMessage("6 ay"),
    "skipBtn": MessageLookupByLibrary.simpleMessage("Atla"),
    "somethingWentWrong": MessageLookupByLibrary.simpleMessage(
      "Bir sorun oluştu. Lütfen tekrar dene!",
    ),
    "stableConnectionReason": MessageLookupByLibrary.simpleMessage("Kararlı bağlantı"),
    "status": MessageLookupByLibrary.simpleMessage("Durum"),
    "stayButton": MessageLookupByLibrary.simpleMessage("Kal"),
    "stayOnAppBtn": MessageLookupByLibrary.simpleMessage("Uygulamada kal"),
    "submitBtn": MessageLookupByLibrary.simpleMessage("Gönder"),
    "subscribeOnWebBtn": MessageLookupByLibrary.simpleMessage("Web\'de abone ol"),
    "subscriptionActive": MessageLookupByLibrary.simpleMessage(
      "Harika haber! Aboneliğin artık etkin.",
    ),
    "subscriptionAllPlansBackToPlans": MessageLookupByLibrary.simpleMessage("Planlara geri dön"),
    "subscriptionAllPlansCompareAll": MessageLookupByLibrary.simpleMessage(
      "Tüm özellikleri karşılaştır",
    ),
    "subscriptionAllPlansCurrentPlan": MessageLookupByLibrary.simpleMessage("Mevcut plan"),
    "subscriptionAllPlansPurchase": MessageLookupByLibrary.simpleMessage("Planı al"),
    "subscriptionAllPlansTabMonth": MessageLookupByLibrary.simpleMessage("Aylık"),
    "subscriptionAllPlansTabYear": MessageLookupByLibrary.simpleMessage("1 Yıl"),
    "subscriptionAllPlansTitle": MessageLookupByLibrary.simpleMessage("Tüm planlar"),
    "subscriptionAllPlansUpgrade": MessageLookupByLibrary.simpleMessage("Planını yükselt"),
    "subscriptionOnboardingBoostProtectionDescription": MessageLookupByLibrary.simpleMessage(
      "VPN protokolleri ve kötü amaçlı yazılım engelleme gibi gelişmiş özellikleri keşfet.",
    ),
    "subscriptionOnboardingBoostProtectionTitle": MessageLookupByLibrary.simpleMessage(
      "Korumanı güçlendir",
    ),
    "subscriptionOnboardingCancelTourLabel": MessageLookupByLibrary.simpleMessage("Şimdilik atla"),
    "subscriptionOnboardingConnectDescription": MessageLookupByLibrary.simpleMessage(
      "Seni en iyi sunucuya bağlayacağız.",
    ),
    "subscriptionOnboardingConnectTitle": MessageLookupByLibrary.simpleMessage(
      "Gizli kalmak için bağlan",
    ),
    "subscriptionOnboardingManagePlanDescription": MessageLookupByLibrary.simpleMessage(
      "Hesap erişimine göre plan satın al, yükselt veya mevcut planları görüntüle.",
    ),
    "subscriptionOnboardingManagePlanTitle": MessageLookupByLibrary.simpleMessage("Planını yönet"),
    "subscriptionOnboardingMapDesktopDescription": MessageLookupByLibrary.simpleMessage(
      "Haritaya göz at veya kenar çubuğundan konumları keşfet.",
    ),
    "subscriptionOnboardingMapDesktopTitle": MessageLookupByLibrary.simpleMessage(
      "Konumları kendi tarzında keşfet",
    ),
    "subscriptionOnboardingMapMobileDescription": MessageLookupByLibrary.simpleMessage(
      "Haritaya göz atarak bir ülke seç ve anında bağlan.",
    ),
    "subscriptionOnboardingMapMobileTitle": MessageLookupByLibrary.simpleMessage(
      "Haritadan bağlan",
    ),
    "subscriptionOnboardingPromptDescription": MessageLookupByLibrary.simpleMessage(
      "Güncellenen uygulamada yolunu öğren ve önemli özelliklerin artık nerede olduğunu keşfet.",
    ),
    "subscriptionOnboardingPromptTitle": MessageLookupByLibrary.simpleMessage("Kısa bir tura çık"),
    "subscriptionOnboardingSearchDescription": MessageLookupByLibrary.simpleMessage(
      "Aramayla ülkeleri, şehirleri ve sunucuları hızlıca bul.",
    ),
    "subscriptionOnboardingSearchTitle": MessageLookupByLibrary.simpleMessage(
      "Daha hızlı ara ve bağlan",
    ),
    "subscriptionOnboardingSetupCompleteDescription": MessageLookupByLibrary.simpleMessage(
      "Daha gizli gezinmeye başlamak için bir konum seç.",
    ),
    "subscriptionOnboardingSetupCompleteTitle": MessageLookupByLibrary.simpleMessage(
      "Kurulum tamamlandı",
    ),
    "subscriptionOnboardingStartTourLabel": MessageLookupByLibrary.simpleMessage("Tura başla"),
    "subscriptionOnboardingVPNLocationsDesktopDescription": MessageLookupByLibrary.simpleMessage(
      "Ülkeleri ve şehirleri tek yerde keşfet.",
    ),
    "subscriptionOnboardingVPNLocationsMobileDescription": MessageLookupByLibrary.simpleMessage(
      "Ülkeleri, şehirleri, son bağlantıları ve özel sunucuları tek yerde keşfet.",
    ),
    "subscriptionOnboardingVPNLocationsTitle": MessageLookupByLibrary.simpleMessage(
      "VPN konumlarına göz at",
    ),
    "subscriptionPlanBestValue": MessageLookupByLibrary.simpleMessage("EN İYİ FİYAT"),
    "subscriptionPlanCityLevel": MessageLookupByLibrary.simpleMessage("Şehir düzeyinde seçim"),
    "subscriptionPlanCityLevelDesc": MessageLookupByLibrary.simpleMessage(
      "Çoğu VPN\'e göre daha hassas konum kontrolü sunar; VPN\'ler genellikle seni tüm ülkeleri veya eyaletleri seçmekle sınırlar.",
    ),
    "subscriptionPlanDevicesSecured": MessageLookupByLibrary.simpleMessage(
      "Aynı anda korunan cihazlar",
    ),
    "subscriptionPlanDoubleVPN": MessageLookupByLibrary.simpleMessage("Çift VPN"),
    "subscriptionPlanDoubleVPNDesc": MessageLookupByLibrary.simpleMessage(
      "Ekstra güvenlik katmanı. İnternet trafiğini iki farklı VPN sunucusu üzerinden yönlendirir, verilerini iki kez şifreler ve IP adresini ikinci bir sunucunun arkasında gizler",
    ),
    "subscriptionPlanMalwareBlocker": MessageLookupByLibrary.simpleMessage(
      "Kötü amaçlı yazılım engelleyici",
    ),
    "subscriptionPlanMalwareBlockerDesc": MessageLookupByLibrary.simpleMessage(
      "Tehditleri cihazına ulaşmadan durdurarak seni korur, seni rahatsız etmeden arka planda sessizce çalışır.",
    ),
    "subscriptionPlanMoneyBack": MessageLookupByLibrary.simpleMessage(
      "7 günlük para iade garantisi",
    ),
    "subscriptionPlanNameBasic": MessageLookupByLibrary.simpleMessage("Basic"),
    "subscriptionPlanNamePlus": MessageLookupByLibrary.simpleMessage("Plus"),
    "subscriptionPlanNamePro": MessageLookupByLibrary.simpleMessage("Pro"),
    "subscriptionPlanPF1Basic": MessageLookupByLibrary.simpleMessage("Aynı anda 6 cihazı koru"),
    "subscriptionPlanPF1Plus": MessageLookupByLibrary.simpleMessage("Aynı anda 10 cihazı koru"),
    "subscriptionPlanPF2Basic": MessageLookupByLibrary.simpleMessage("57 desteklenen ülke"),
    "subscriptionPlanPF2Plus": MessageLookupByLibrary.simpleMessage("100+ desteklenen ülke"),
    "subscriptionPlanPF3Basic": MessageLookupByLibrary.simpleMessage("10 sunucu"),
    "subscriptionPlanPF3Plus": MessageLookupByLibrary.simpleMessage("100 sunucu"),
    "subscriptionPlanPF4Basic": MessageLookupByLibrary.simpleMessage("VPN protokolü"),
    "subscriptionPlanPF4Plus": MessageLookupByLibrary.simpleMessage("7.500+ konut IP"),
    "subscriptionPlanPF5Plus": MessageLookupByLibrary.simpleMessage("VPN protokolü"),
    "subscriptionPlanPF6Plus": MessageLookupByLibrary.simpleMessage("Şehir düzeyinde seçim"),
    "subscriptionPlanResidentialIPs": MessageLookupByLibrary.simpleMessage("Konut IP\'leri"),
    "subscriptionPlanResidentialIPsDesc": MessageLookupByLibrary.simpleMessage(
      "Normal bir ev kullanıcısı gibi görünerek streaming hizmetlerine erişmeni ve VPN tespitinden kaçınmanı sağlar.",
    ),
    "subscriptionPlanSavePercent": m42,
    "subscriptionPlanSaveWith": m43,
    "subscriptionPlanServers": MessageLookupByLibrary.simpleMessage("Sunucular"),
    "subscriptionPlanSupportedCountries": MessageLookupByLibrary.simpleMessage(
      "Desteklenen ülkeler",
    ),
    "subscriptionPlanWireGuard": MessageLookupByLibrary.simpleMessage("VPN protokolü"),
    "subscriptionPlanWireGuardDesc": MessageLookupByLibrary.simpleMessage(
      "WireGuard - oyun ve streaming için en iyi hızlı protokol\nOpenVPN - diğer protokollerin başarısız olduğu yerlerde çalışan, yüksek düzeyde yapılandırılabilir protokol (Android\'de kullanılamaz)",
    ),
    "subscriptionProcessCanceled": MessageLookupByLibrary.simpleMessage(
      "Aboneliğindeki değişiklikleri tamamlamadın.",
    ),
    "subscriptionResumed": MessageLookupByLibrary.simpleMessage("Aboneliğin yeniden etkin."),
    "subscriptionUpgrade": MessageLookupByLibrary.simpleMessage("Yükselt"),
    "subscriptionUpgradeCTA": m44,
    "subscriptionUpgradeModalDescription": MessageLookupByLibrary.simpleMessage(
      "7.500+ konut IP\'ye erişmek için",
    ),
    "subscriptionUpgradeModalTitle": m45,
    "subscriptionUpgradeSeeAllPlans": MessageLookupByLibrary.simpleMessage("Tüm planları gör"),
    "subscriptionVerificationFailed": MessageLookupByLibrary.simpleMessage(
      "Doğrulamayı Yeniden Dene",
    ),
    "subscripton": MessageLookupByLibrary.simpleMessage("Abonelik"),
    "switchToLocationBtn": m46,
    "system": MessageLookupByLibrary.simpleMessage("Sistem"),
    "takeBackTheInternetLbl": MessageLookupByLibrary.simpleMessage("İnterneti geri al."),
    "termsAndConditions": MessageLookupByLibrary.simpleMessage("Şartlar ve Koşullar"),
    "termsConditionsAcceptBtn": MessageLookupByLibrary.simpleMessage("Kabul et"),
    "termsConditionsAcceptingBtn": MessageLookupByLibrary.simpleMessage("Kabul ediliyor"),
    "termsConditionsCheckingBtn": MessageLookupByLibrary.simpleMessage(
      "Güncellemeler denetleniyor",
    ),
    "termsConditionsLoadFailureContent": MessageLookupByLibrary.simpleMessage(
      "Güncellenen Şartlar ve Koşulları kabul etmeden önce incelemen için bunların erişilebilir olması gerekir. Lütfen tekrar dene.",
    ),
    "termsConditionsLoadFailureTitle": MessageLookupByLibrary.simpleMessage(
      "Şartlar ve Koşullar yüklenemedi",
    ),
    "termsConditionsLoading": MessageLookupByLibrary.simpleMessage(
      "Şartlar ve Koşullar yükleniyor",
    ),
    "termsConditionsLoadingBtn": MessageLookupByLibrary.simpleMessage("İçerik yükleniyor"),
    "termsConditionsSaveFailureContent": MessageLookupByLibrary.simpleMessage(
      "Güncellenen Şartlar ve Koşullar kabul edilirken bir sorun oluştu. Mysterium VPN\'i kullanmaya devam etmek için tekrar dene.",
    ),
    "termsConditionsSaveFailureTitle": MessageLookupByLibrary.simpleMessage("Onayın kaydedilemedi"),
    "termsConditionsUpdatedSubtitle": MessageLookupByLibrary.simpleMessage(
      "Şartlar ve Koşullarımızı güncelledik. Mysterium VPN\'i kullanmaya devam etmek için güncel şartları incele ve kabul et.",
    ),
    "termsConditionsUpdatedTitle": MessageLookupByLibrary.simpleMessage(
      "Şartlar ve Koşullarımız değişti",
    ),
    "title": MessageLookupByLibrary.simpleMessage("Merhaba"),
    "toManyRequestsErrorMsg": MessageLookupByLibrary.simpleMessage(
      "Çok fazla istek. Lütfen daha sonra tekrar dene.",
    ),
    "tokenAlreadyUsed": MessageLookupByLibrary.simpleMessage(
      "Jeton zaten kullanıldı. Lütfen tekrar dene.\n",
    ),
    "tooManyConnectionsBannerCTADisconnect": MessageLookupByLibrary.simpleMessage("Bağlantıyı kes"),
    "tooManyConnectionsBannerCTAReconnect": MessageLookupByLibrary.simpleMessage("Yeniden bağlan"),
    "tooManyConnectionsBannerDesc": MessageLookupByLibrary.simpleMessage(
      "Hesabında bağlı 6 cihaz üst sınırına ulaştın. VPN\'i kullanmaya devam etmek için yeniden bağlanmaya dokun.",
    ),
    "tooManyConnectionsBannerDescConnected": MessageLookupByLibrary.simpleMessage(
      "Hesabında bağlı 6 cihaz üst sınırına ulaştın. VPN\'i kullanmaya devam etmek için bağlantıyı kesip tekrar dene.",
    ),
    "tooManyConnectionsBannerTitle": MessageLookupByLibrary.simpleMessage("Bağlantın Kesildi"),
    "topLocations": MessageLookupByLibrary.simpleMessage("En iyi konumlar"),
    "tr": MessageLookupByLibrary.simpleMessage("Türkçe"),
    "tryAgainBtn": MessageLookupByLibrary.simpleMessage("Tekrar dene"),
    "tryAnotherLocation": MessageLookupByLibrary.simpleMessage("Başka bir konum aramayı dene"),
    "tunnelDegradedDesc": MessageLookupByLibrary.simpleMessage(
      "Bağlı olduğun IP sorun yaşıyor olabilir. Yenilemeyi dene ya da bunu kapatıp başka bir ülke seç.",
    ),
    "tunnelDegradedDescNoRefresh": MessageLookupByLibrary.simpleMessage(
      "Bağlı olduğun IP sorun yaşıyor olabilir. Bu konum için başka IP yok — bunu kapatıp başka bir ülke seç.",
    ),
    "tunnelDegradedRefresh": MessageLookupByLibrary.simpleMessage("IP\'yi yenile"),
    "tunnelDegradedTitle": MessageLookupByLibrary.simpleMessage("Bağlantı bozulmuş olabilir"),
    "tunnelNoNetwork": MessageLookupByLibrary.simpleMessage("İnternet bağlantısı algılanmadı."),
    "tunnelPermissionRequired": MessageLookupByLibrary.simpleMessage(
      "VPN tünelini başlatmak için izin vermen gerekiyor.",
    ),
    "tunnelSetupError": MessageLookupByLibrary.simpleMessage("Tünel kurulurken bir hata oluştu"),
    "typeDelete": m47,
    "typeFeedback": MessageLookupByLibrary.simpleMessage("Geri bildirimini buraya yaz..."),
    "udpBlockedConfirm": MessageLookupByLibrary.simpleMessage("OpenVPN\'e geç"),
    "udpBlockedDesc": MessageLookupByLibrary.simpleMessage(
      "Bu ağda WireGuard engelleniyor gibi görünüyor. OpenVPN farklı şekilde bağlanır ve burada genellikle çalışır. Şimdi geçilsin mi?",
    ),
    "udpBlockedSwitched": MessageLookupByLibrary.simpleMessage(
      "OpenVPN\'e geçildi. Bunu istediğin zaman Ayarlar\'dan değiştirebilirsin.",
    ),
    "udpBlockedTitle": MessageLookupByLibrary.simpleMessage("WireGuard bağlantısı engellendi"),
    "ukraine": MessageLookupByLibrary.simpleMessage("Ukrayna"),
    "unableToConnectToPaymentProcesor": MessageLookupByLibrary.simpleMessage(
      "Ödeme işlemcisine bağlanılamıyor! Lütfen tekrar dene.",
    ),
    "unauthenticatedBannerTitle": MessageLookupByLibrary.simpleMessage("Giriş yapmadın"),
    "unauthenticatedSettingSubtitle": MessageLookupByLibrary.simpleMessage(
      "Hesabına erişmek ve tüm özelliklerin kilidini açmak için giriş yap",
    ),
    "unauthenticatedSettingTitle": MessageLookupByLibrary.simpleMessage("Giriş yapmadın"),
    "undo": MessageLookupByLibrary.simpleMessage("Geri al"),
    "unprotectedLbl": MessageLookupByLibrary.simpleMessage("KORUMASIZ"),
    "unstableSpeedReason": MessageLookupByLibrary.simpleMessage("Kararsız hız"),
    "updateBtn": MessageLookupByLibrary.simpleMessage("Güncelle"),
    "updateCurrentVersionLbl": MessageLookupByLibrary.simpleMessage("Sürümün"),
    "updateDownloadStarted": MessageLookupByLibrary.simpleMessage(
      "İndirme başladı. Güncellemeyi yüklemek için dosyayı aç.",
    ),
    "updateRequiredTitle": MessageLookupByLibrary.simpleMessage("Güncelleme gerekli"),
    "updateRequiredVersionLbl": MessageLookupByLibrary.simpleMessage("Gerekli"),
    "userIntentBestSpeed": MessageLookupByLibrary.simpleMessage("En iyi hız"),
    "userIntentBestSpeedDesc": MessageLookupByLibrary.simpleMessage(
      "En iyi performans için mevcut en hızlı sunucuya bağlan",
    ),
    "userIntentLabel": MessageLookupByLibrary.simpleMessage("Özel sunucu"),
    "userIntentLowLatency": MessageLookupByLibrary.simpleMessage("Düşük gecikme"),
    "userIntentLowLatencyDesc": MessageLookupByLibrary.simpleMessage(
      "Kararlı ve güvenilir erişim için seni otomatik olarak en yakın sunucuya bağlar",
    ),
    "userIntentMaxPrivacy": MessageLookupByLibrary.simpleMessage("Maksimum gizlilik"),
    "userIntentMaxPrivacyDesc": MessageLookupByLibrary.simpleMessage(
      "Ülkeye göre en iyi ifade özgürlüğü ve hız seçeneklerine sahip bir sunucu al",
    ),
    "userIntentNearestLocation": MessageLookupByLibrary.simpleMessage("En yakın konum"),
    "userIntentNearestLocationDesc": MessageLookupByLibrary.simpleMessage(
      "Mevcut konumuna göre en iyi hız ve performans için seni en yakın kullanılabilir VPN IP\'sine bağlar",
    ),
    "userIntentP2P": MessageLookupByLibrary.simpleMessage("P2P"),
    "userIntentP2PDesc": MessageLookupByLibrary.simpleMessage(
      "Güvenli kripto işlemleri, dosya paylaşımı, oyun barındırma ve iletişim için en iyi sunucuyu seç",
    ),
    "userIntentStreaming": MessageLookupByLibrary.simpleMessage("Streaming"),
    "userIntentStreamingDesc": MessageLookupByLibrary.simpleMessage(
      "Bölgeye özel platformlardan favori dizi ve filmlerine eriş",
    ),
    "viewAllFeaturesBtn": MessageLookupByLibrary.simpleMessage("Tüm özellikleri gör"),
    "viewLessBtn": MessageLookupByLibrary.simpleMessage("Daha az göster"),
    "vodafoneLbl": MessageLookupByLibrary.simpleMessage("Vodafone Iberia"),
    "vpnDetails": MessageLookupByLibrary.simpleMessage("VPN ayrıntıları"),
    "vpnIp": MessageLookupByLibrary.simpleMessage("VPN IP\'si"),
    "vpnProtocolSettingLbl": MessageLookupByLibrary.simpleMessage("VPN protokolü"),
    "year": MessageLookupByLibrary.simpleMessage("yıl"),
    "yearly": MessageLookupByLibrary.simpleMessage("yıllık"),
    "yes": MessageLookupByLibrary.simpleMessage("Evet"),
    "zh": MessageLookupByLibrary.simpleMessage("Çince"),
  };
}
