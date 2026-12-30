// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a es locale. All the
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
  String get localeName => 'es';

  static String m0(date) => "Acceso disponible hasta ${date}";

  static String m1(store) =>
      "Ya tienes una suscripción activa pagada mediante ${store}. Gestiónala en ${store}.";

  static String m2(amount, period) => "${amount} /${period}";

  static String m3(amount, period) => "${amount}/mes — Facturado ${period}";

  static String m4(duration) => "+${duration}";

  static String m5(count) =>
      "${Intl.plural(count, zero: '${count} días extra', one: '${count} día extra', other: '${count} días extra')}";

  static String m6(duration, interval) =>
      "Tu primer periodo de suscripción incluye ${duration}. Después, tu plan se renueva cada ${interval} al precio estándar.";

  static String m7(duration) =>
      "Tu primer periodo de suscripción incluye ${duration}. Después, tu plan se renueva al precio estándar.";

  static String m8(duration) => "Tu periodo de suscripción incluye ${duration}.";

  static String m9(count) =>
      "${Intl.plural(count, zero: '${count} meses extra', one: '${count} mes extra', other: '${count} meses extra')}";

  static String m10(count) =>
      "${Intl.plural(count, zero: '${count} semanas extra', one: '${count} semana extra', other: '${count} semanas extra')}";

  static String m11(count) =>
      "${Intl.plural(count, zero: '${count} años extra', one: '${count} año extra', other: '${count} años extra')}";

  static String m12(count) =>
      "${Intl.plural(count, zero: '${count} meses', one: '${count} mes', other: '${count} meses')}";

  static String m13(location) => "Conectar a ${location}";

  static String m14(couponCode) => "¡${couponCode} copiado al portapapeles!";

  static String m15(version) => "${version} es la más reciente";

  static String m16(version) => "Tienes la ${version}, hay una más reciente";

  static String m17(ms) => "${ms} ms";

  static String m18(email) => "Enviamos un correo a ${email}";

  static String m19(email) => "Puede que ya tengas una suscripción pagada con “${email}”";

  static String m20(count, price) =>
      "${Intl.plural(count, zero: 'Extiende tu plan ${count} días por ${price}', one: 'Extiende tu plan ${count} día por ${price}', other: 'Extiende tu plan ${count} días por ${price}')}";

  static String m21(errorCode) => "No se pudo conectar. Inténtalo de nuevo [error: ${errorCode}]";

  static String m22(plan) => "Obtén ${plan}";

  static String m23(plan) => "Obtener plan ${plan}";

  static String m24(count) => "Grupo de IP: ${count}";

  static String m25(location) =>
      "No hay IP alternativas disponibles en ${location}. Elige otro país o ciudad para obtener una IP distinta la próxima vez.";

  static String m26(location) =>
      "No hay IP alternativas disponibles en ${location}. Elige otro país para obtener una IP distinta la próxima vez.";

  static String m27(time) =>
      "Has alcanzado el límite de actualizaciones de IP. Podrás volver a solicitar una nueva IP en ${time}.";

  static String m28(count) =>
      "${Intl.plural(count, zero: '${count} ciudades', one: '${count} ciudad', other: '${count} ciudades')}";

  static String m29(count) =>
      "${Intl.plural(count, zero: '${count} IPs', one: '${count} IP', other: '${count} IPs')}";

  static String m30(count) =>
      "${Intl.plural(count, zero: '${count} estados', one: '${count} estado', other: '${count} estados')}";

  static String m31(location) => "${location} no está disponible";

  static String m32(location) => "No se pudo actualizar ${location}";

  static String m33(location) => "${location} actualizado";

  static String m34(date) => "Próxima facturación: ${date}";

  static String m35(count) =>
      "${Intl.plural(count, zero: 'Pausar ${count} meses', one: 'Pausar ${count} mes', other: 'Pausar ${count} meses')}";

  static String m36(date) => "Pausado hasta ${date}";

  static String m37(time) => "Actualizar en ${time}";

  static String m38(location) => "Actualizar ${location}";

  static String m39(date) => "Se renueva el ${date}";

  static String m40(date) => "Se reanuda el ${date}";

  static String m41(count) =>
      "${Intl.plural(count, zero: 'Reenviar', one: 'Reenviar', other: 'Reenviar (${count})')}";

  static String m42(percent) => "Ahorra ${percent}%";

  static String m43(percent, planId) => "Ahorra ${percent}% con un plan ${planId}";

  static String m44(plan) => "Mejora a ${plan}";

  static String m45(plan) => "Mejora al plan ${plan}";

  static String m46(location) => "Cambiar a ${location}";

  static String m47(word) => "Escribe ${word}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "LoggingYouIn": MessageLookupByLibrary.simpleMessage("Iniciando sesión..."),
    "acceptOfferBtn": MessageLookupByLibrary.simpleMessage("Aceptar oferta"),
    "accessAvailableUntilLbl": MessageLookupByLibrary.simpleMessage("Acceso disponible hasta:"),
    "accessBlockedSitesReason": MessageLookupByLibrary.simpleMessage(
      "No se puede acceder a sitios bloqueados",
    ),
    "accessUntil": m0,
    "account": MessageLookupByLibrary.simpleMessage("Cuenta"),
    "accountSuccessfullyDeleted": MessageLookupByLibrary.simpleMessage("Cuenta eliminada"),
    "activeSubsPaidVia": m1,
    "allLocations": MessageLookupByLibrary.simpleMessage("Todas las ubicaciones"),
    "allowBtn": MessageLookupByLibrary.simpleMessage("Permitir"),
    "allowNotificationsBtn": MessageLookupByLibrary.simpleMessage("Permitir notificaciones"),
    "allowPushNotificationsBtn": MessageLookupByLibrary.simpleMessage("Permitir notificaciones"),
    "and": MessageLookupByLibrary.simpleMessage(" y "),
    "appUpdateAvailableDesc": MessageLookupByLibrary.simpleMessage(
      "¡Ya está aquí la nueva versión de la app! Actualiza ahora para acceder a las últimas funciones y mejoras.",
    ),
    "appUpdateAvailableSetting": MessageLookupByLibrary.simpleMessage("¡Actualización disponible!"),
    "appUpdateAvailableTitle": MessageLookupByLibrary.simpleMessage("Actualización disponible"),
    "appearanceSettingLbl": MessageLookupByLibrary.simpleMessage("Apariencia"),
    "ar": MessageLookupByLibrary.simpleMessage("Árabe"),
    "austria": MessageLookupByLibrary.simpleMessage("Austria"),
    "authenticationFailed": MessageLookupByLibrary.simpleMessage(
      "No se pudo iniciar sesión. Inténtalo de nuevo.",
    ),
    "back": MessageLookupByLibrary.simpleMessage("Atrás"),
    "backToSettingsLbl": MessageLookupByLibrary.simpleMessage("Volver a Ajustes"),
    "berlinLbl": MessageLookupByLibrary.simpleMessage("Berlín, Alemania 🇩🇪"),
    "billedInTotal": m2,
    "billedPerMonth": m3,
    "blockerSettingLbl": MessageLookupByLibrary.simpleMessage("Bloqueador"),
    "bonusDurationBadge": m4,
    "bonusDurationDays": m5,
    "bonusDurationExplanation": m6,
    "bonusDurationExplanationNoInterval": m7,
    "bonusDurationExplanationNoRenewal": m8,
    "bonusDurationMonths": m9,
    "bonusDurationWeeks": m10,
    "bonusDurationYears": m11,
    "bonusRenewalInterval": m12,
    "buttonUpdateApp": MessageLookupByLibrary.simpleMessage("Actualizar ahora"),
    "bypassRestrictionsReason": MessageLookupByLibrary.simpleMessage("Eludir restricciones"),
    "cancelBtn": MessageLookupByLibrary.simpleMessage("Cancelar"),
    "cancelDisconnects": MessageLookupByLibrary.simpleMessage("Desconexiones"),
    "cancelDowntimes": MessageLookupByLibrary.simpleMessage("Tiempos de inactividad"),
    "cancelError7040": MessageLookupByLibrary.simpleMessage("Error 7040"),
    "cancelLatency": MessageLookupByLibrary.simpleMessage("Latencia"),
    "cancelMissingFeatures": MessageLookupByLibrary.simpleMessage("Faltan funciones"),
    "cancelSpeed": MessageLookupByLibrary.simpleMessage("Velocidad"),
    "cancelSubscriptionPromptDesc": MessageLookupByLibrary.simpleMessage(
      "¿Seguro que quieres cancelar tu suscripción?",
    ),
    "cancelSubscriptionTitle": MessageLookupByLibrary.simpleMessage("Cancelar suscripción"),
    "cancelSubscriptionWarningDesc": MessageLookupByLibrary.simpleMessage(
      "Tu suscripción se cancelará. Puedes seguir usando Mysterium VPN hasta que termine tu acceso.",
    ),
    "cancelSurveyTellUsMoreHint": MessageLookupByLibrary.simpleMessage("Cuéntanos más (opcional)"),
    "cancelSurveyTitle": MessageLookupByLibrary.simpleMessage("Motivos de cancelación"),
    "cancelTooExpensive": MessageLookupByLibrary.simpleMessage("Demasiado caro"),
    "cancelUnableToAccessBlockedSites": MessageLookupByLibrary.simpleMessage(
      "No puedo acceder a sitios bloqueados",
    ),
    "cancelUsabilityIssues": MessageLookupByLibrary.simpleMessage("Problemas de usabilidad"),
    "cancelYourSubsMess": MessageLookupByLibrary.simpleMessage(
      "Cancela tu suscripción en las suscripciones de la App Store antes de eliminar tu cuenta.",
    ),
    "cancellationDateLbl": MessageLookupByLibrary.simpleMessage("Fecha de cancelación:"),
    "cancelled": MessageLookupByLibrary.simpleMessage("Cancelada"),
    "changeIpOnReconnect": MessageLookupByLibrary.simpleMessage("Cambiar la IP al reconectar"),
    "changeIpOnReconnectDesc": MessageLookupByLibrary.simpleMessage(
      "Usa una IP diferente cada vez que te conectes",
    ),
    "checkSubsStatusFailedDesc": MessageLookupByLibrary.simpleMessage(
      "No podemos recuperar la información de tu plan.",
    ),
    "checkSubsStatusFailedTitle": MessageLookupByLibrary.simpleMessage(
      "La información del plan no está disponible",
    ),
    "checkSubsStatusTitle": MessageLookupByLibrary.simpleMessage(
      "Obteniendo información del plan...",
    ),
    "checkYourEmail": MessageLookupByLibrary.simpleMessage("Revisa tu correo"),
    "cityIpsNotAvailableOnPlan": MessageLookupByLibrary.simpleMessage(
      "Las IP por ciudad no están disponibles en tu plan actual.",
    ),
    "clearSearchBtn": MessageLookupByLibrary.simpleMessage("Borrar búsqueda"),
    "closeBtn": MessageLookupByLibrary.simpleMessage("Cerrar"),
    "communicationLbl": MessageLookupByLibrary.simpleMessage("Comunicaciones"),
    "communicationLblDesktop": MessageLookupByLibrary.simpleMessage("COMUNICACIONES"),
    "completeBtn": MessageLookupByLibrary.simpleMessage("Completar"),
    "confirm": MessageLookupByLibrary.simpleMessage("Confirmar"),
    "connect": MessageLookupByLibrary.simpleMessage("Conectar"),
    "connectBestServer": MessageLookupByLibrary.simpleMessage("Mejor servidor"),
    "connectToLocationBtn": m13,
    "connected": MessageLookupByLibrary.simpleMessage("Conectado"),
    "connectedSince": MessageLookupByLibrary.simpleMessage("Tiempo conectado"),
    "connecting": MessageLookupByLibrary.simpleMessage("Conectando"),
    "connectingToPaymentProcesor": MessageLookupByLibrary.simpleMessage(
      "Conectando con el procesador de pagos...",
    ),
    "connection": MessageLookupByLibrary.simpleMessage("Conexión"),
    "connectionDetails": MessageLookupByLibrary.simpleMessage("Detalles de conexión"),
    "connectionSettingLbl": MessageLookupByLibrary.simpleMessage("Conexión y protección"),
    "connectionTimeout": MessageLookupByLibrary.simpleMessage(
      "Se agotó el tiempo de conexión. Inténtalo de nuevo más tarde. Si el problema persiste, contacta con el equipo de soporte",
    ),
    "consistentSpeedReason": MessageLookupByLibrary.simpleMessage("Velocidad constante"),
    "consumeLink": MessageLookupByLibrary.simpleMessage(
      "Solo funciona en el dispositivo que lo solicitó: pulsa el enlace de tu correo para continuar.",
    ),
    "continueBtn": MessageLookupByLibrary.simpleMessage("Continuar"),
    "continueCancellationOnWebDesc": MessageLookupByLibrary.simpleMessage(
      "Te redirigiremos al sitio web de Mysterium VPN para completar la cancelación.",
    ),
    "continueCancellationOnWebTitle": MessageLookupByLibrary.simpleMessage(
      "Continuar la cancelación en la web",
    ),
    "continueToCancelBtn": MessageLookupByLibrary.simpleMessage("Seguir con la cancelación"),
    "continueToWebBtn": MessageLookupByLibrary.simpleMessage("Ir al sitio web"),
    "continueWithApple": MessageLookupByLibrary.simpleMessage("Continuar con Apple"),
    "continueWithEmail": MessageLookupByLibrary.simpleMessage("Continuar con correo"),
    "continueWithGoogle": MessageLookupByLibrary.simpleMessage("Continuar con Google"),
    "copyLink": MessageLookupByLibrary.simpleMessage("Copia el enlace y pégalo en tu navegador"),
    "couponCodeCopied": m14,
    "dark": MessageLookupByLibrary.simpleMessage("Oscuro"),
    "dataCentreComparisonCardItem1": MessageLookupByLibrary.simpleMessage("Fáciles de detectar"),
    "dataCentreComparisonCardItem2": MessageLookupByLibrary.simpleMessage(
      "Suelen bloquearlas los sitios web",
    ),
    "dataCentreComparisonCardItem3": MessageLookupByLibrary.simpleMessage("Menos privadas"),
    "dataCentreComparisonCardLbl": MessageLookupByLibrary.simpleMessage("IPS DE CENTRO DE DATOS"),
    "dataCentreComparisonCardTitle": MessageLookupByLibrary.simpleMessage("La mayoría de VPN"),
    "datacenterIpBadge": MessageLookupByLibrary.simpleMessage("IP de centro de datos"),
    "de": MessageLookupByLibrary.simpleMessage("Alemán"),
    "deleteAccount": MessageLookupByLibrary.simpleMessage("Eliminar cuenta"),
    "deleteAccountQuestion": MessageLookupByLibrary.simpleMessage("¿Eliminar cuenta?"),
    "deleteBtn": MessageLookupByLibrary.simpleMessage("Eliminar"),
    "deviceLimitReachedDesc": MessageLookupByLibrary.simpleMessage(
      "Has alcanzado el número máximo de dispositivos conectados. Para añadir uno nuevo, elimina uno existente de tu cuenta.",
    ),
    "deviceLimitReachedOpenDashboard": MessageLookupByLibrary.simpleMessage("Abrir panel"),
    "deviceLimitReachedTitle": MessageLookupByLibrary.simpleMessage(
      "Límite de dispositivos alcanzado",
    ),
    "diagnosticsAllGood": MessageLookupByLibrary.simpleMessage("Todo está bien"),
    "diagnosticsAllowed": MessageLookupByLibrary.simpleMessage("Permitido"),
    "diagnosticsApi": MessageLookupByLibrary.simpleMessage("Servicio de Mysterium VPN"),
    "diagnosticsApiError": MessageLookupByLibrary.simpleMessage(
      "Respondió con un error. Inténtalo más tarde.",
    ),
    "diagnosticsApiUnreachable": MessageLookupByLibrary.simpleMessage(
      "No se puede acceder. Inténtalo más tarde o desde otra red.",
    ),
    "diagnosticsAppSection": MessageLookupByLibrary.simpleMessage("Aplicación y cuenta"),
    "diagnosticsAppVersion": MessageLookupByLibrary.simpleMessage("Versión de la aplicación"),
    "diagnosticsAppVersionLatest": m15,
    "diagnosticsAppVersionOutdated": m16,
    "diagnosticsClock": MessageLookupByLibrary.simpleMessage("Fecha y hora"),
    "diagnosticsClockRight": MessageLookupByLibrary.simpleMessage("Correctas"),
    "diagnosticsClockWrong": MessageLookupByLibrary.simpleMessage(
      "El reloj de tu dispositivo no es correcto. Activa la fecha y hora automáticas.",
    ),
    "diagnosticsContactSupportBtn": MessageLookupByLibrary.simpleMessage("Contactar con soporte"),
    "diagnosticsCopyReportBtn": MessageLookupByLibrary.simpleMessage("Copiar informe"),
    "diagnosticsDns": MessageLookupByLibrary.simpleMessage("Consulta de dominios (DNS)"),
    "diagnosticsDnsDown": MessageLookupByLibrary.simpleMessage(
      "No se encuentra nuestra dirección. Prueba otra red u otro servidor DNS.",
    ),
    "diagnosticsInternet": MessageLookupByLibrary.simpleMessage("Conexión a Internet"),
    "diagnosticsInternetDown": MessageLookupByLibrary.simpleMessage(
      "Sin conexión. Revisa tu Wi-Fi o tus datos móviles.",
    ),
    "diagnosticsIssuesFound": MessageLookupByLibrary.simpleMessage(
      "Hay cosas que requieren tu atención",
    ),
    "diagnosticsLatency": m17,
    "diagnosticsLbl": MessageLookupByLibrary.simpleMessage("Diagnóstico"),
    "diagnosticsLiveUpdates": MessageLookupByLibrary.simpleMessage("Actualizaciones en directo"),
    "diagnosticsLiveUpdatesDown": MessageLookupByLibrary.simpleMessage(
      "Sin conexión. La aplicación funciona, pero los cambios pueden tardar en aparecer.",
    ),
    "diagnosticsNetworkSection": MessageLookupByLibrary.simpleMessage("Red"),
    "diagnosticsNotChecked": MessageLookupByLibrary.simpleMessage("No se pudo comprobar"),
    "diagnosticsNotificationsOff": MessageLookupByLibrary.simpleMessage(
      "Desactivadas en los ajustes del sistema",
    ),
    "diagnosticsOtherVpn": MessageLookupByLibrary.simpleMessage("Otras aplicaciones VPN"),
    "diagnosticsOtherVpnOn": MessageLookupByLibrary.simpleMessage(
      "Parece que hay otra VPN activa. Desactívala antes de conectarte.",
    ),
    "diagnosticsReportCopied": MessageLookupByLibrary.simpleMessage(
      "Informe copiado. Pégalo en tu mensaje a soporte.",
    ),
    "diagnosticsReportNote": MessageLookupByLibrary.simpleMessage(
      "El informe no incluye tu dirección IP ni tu correo.",
    ),
    "diagnosticsRunAgainBtn": MessageLookupByLibrary.simpleMessage("Repetir"),
    "diagnosticsRunning": MessageLookupByLibrary.simpleMessage("Comprobando…"),
    "diagnosticsSignedIn": MessageLookupByLibrary.simpleMessage("Sesión iniciada"),
    "diagnosticsSignedOut": MessageLookupByLibrary.simpleMessage("Sesión no iniciada"),
    "diagnosticsSubscriptionActive": MessageLookupByLibrary.simpleMessage("Activa"),
    "diagnosticsTunnel": MessageLookupByLibrary.simpleMessage("Conexión VPN"),
    "diagnosticsTunnelBypassed": MessageLookupByLibrary.simpleMessage(
      "Puede que parte del tráfico no pase por la VPN. Desconéctate y vuelve a conectarte.",
    ),
    "diagnosticsTunnelNoTraffic": MessageLookupByLibrary.simpleMessage(
      "Conectado, pero no pasa el tráfico. Actualiza tu IP o elige otra ubicación.",
    ),
    "diagnosticsTunnelOff": MessageLookupByLibrary.simpleMessage("No conectado"),
    "diagnosticsUdp": MessageLookupByLibrary.simpleMessage("Tráfico UDP"),
    "diagnosticsUdpBlocked": MessageLookupByLibrary.simpleMessage(
      "Sin respuesta por UDP. WireGuard lo necesita: prueba otro protocolo u otra red.",
    ),
    "diagnosticsUdpBlockedUnused": MessageLookupByLibrary.simpleMessage(
      "Sin respuesta por UDP. Tu protocolo actual funciona sin él.",
    ),
    "diagnosticsVpnPermission": MessageLookupByLibrary.simpleMessage("Permiso de VPN"),
    "diagnosticsVpnPermissionMissing": MessageLookupByLibrary.simpleMessage(
      "Falta. Pulsa Conectar y acepta la solicitud del sistema.",
    ),
    "diagnosticsVpnSection": MessageLookupByLibrary.simpleMessage("VPN"),
    "diagnosticsWorking": MessageLookupByLibrary.simpleMessage("Funciona"),
    "disconnect": MessageLookupByLibrary.simpleMessage("Desconectar"),
    "disconnected": MessageLookupByLibrary.simpleMessage("Desconectado"),
    "disconnecting": MessageLookupByLibrary.simpleMessage("Desconectando"),
    "discountedPriceLabel": MessageLookupByLibrary.simpleMessage("Solo"),
    "dismissNewIpPreview": MessageLookupByLibrary.simpleMessage(
      "Cerrar vista previa de la nueva IP",
    ),
    "dns": MessageLookupByLibrary.simpleMessage("Protección DNS"),
    "dnsDesc": MessageLookupByLibrary.simpleMessage("Evita fugas de DNS"),
    "doneBtn": MessageLookupByLibrary.simpleMessage("Listo"),
    "duration": MessageLookupByLibrary.simpleMessage("Duración"),
    "email": MessageLookupByLibrary.simpleMessage("Correo electrónico"),
    "emailIsNotValid": MessageLookupByLibrary.simpleMessage("El correo electrónico no es válido"),
    "emailIsRequired": MessageLookupByLibrary.simpleMessage("El correo electrónico es obligatorio"),
    "emailNotificationsSetting": MessageLookupByLibrary.simpleMessage("Notificaciones por correo"),
    "emailSentTo": m18,
    "en": MessageLookupByLibrary.simpleMessage("Inglés"),
    "es": MessageLookupByLibrary.simpleMessage("Español"),
    "existingSubscriptionDesc": m19,
    "existingSubscriptionTitle": MessageLookupByLibrary.simpleMessage(
      "Puedes cerrar sesión e intentarlo con tu correo o ignorar este aviso",
    ),
    "extendPlanOffer": m20,
    "failedToConnectError": m21,
    "failedToSubmitFeedback": MessageLookupByLibrary.simpleMessage(
      "No se pudieron enviar los comentarios. Inténtalo de nuevo.",
    ),
    "failedToSubscribe": MessageLookupByLibrary.simpleMessage(
      "Algo salió mal con tu suscripción. ¡Inténtalo de nuevo!",
    ),
    "failedToVerifySubs": MessageLookupByLibrary.simpleMessage(
      "No pudimos verificar tu última compra de suscripción. Toca el botón de abajo para reintentar.",
    ),
    "favoriteIpAddAction": MessageLookupByLibrary.simpleMessage("Añadir a IP favoritas"),
    "favoriteIpAddedToast": MessageLookupByLibrary.simpleMessage("IP añadida a Favoritas"),
    "favoriteIpLimitReached": MessageLookupByLibrary.simpleMessage(
      "Límite de IP favoritas alcanzado. Elimina una IP para guardar otra.",
    ),
    "favoriteIpRemoveAction": MessageLookupByLibrary.simpleMessage("Quitar de IP favoritas"),
    "favoriteIpRemovedToast": MessageLookupByLibrary.simpleMessage("IP eliminada de Favoritas"),
    "favoriteIpUnavailableError": MessageLookupByLibrary.simpleMessage(
      "Esta IP favorita ya no está disponible.",
    ),
    "favoriteIpsDisclaimer": MessageLookupByLibrary.simpleMessage(
      "La disponibilidad de las IP guardadas puede cambiar con el tiempo. Tu IP favorita dejó de estar disponible, así que te conectamos a la ubicación disponible más cercana.",
    ),
    "favoriteIpsEmptyBody": MessageLookupByLibrary.simpleMessage(
      "Conéctate y toca el corazón en la tarjeta de conexión para guardar una IP y acceder a ella rápido.",
    ),
    "favoriteIpsEmptyTitle": MessageLookupByLibrary.simpleMessage("Aún no tienes IP favoritas"),
    "favoriteIpsLabel": MessageLookupByLibrary.simpleMessage("IP favoritas"),
    "favoriteIpsLockedBody": MessageLookupByLibrary.simpleMessage(
      "Mejora a Plus o Pro para guardar las IP que mejor te funcionan y acceder a ellas al instante.",
    ),
    "favoriteIpsLockedTitle": MessageLookupByLibrary.simpleMessage("Guarda tus IP favoritas"),
    "favoriteIpsNotAvailableOnPlan": MessageLookupByLibrary.simpleMessage(
      "Las IP guardadas no están disponibles en tu plan actual.",
    ),
    "favoriteIpsTab": MessageLookupByLibrary.simpleMessage("Favoritas"),
    "favoriteIpsUnavailableHeading": MessageLookupByLibrary.simpleMessage("IP no disponibles"),
    "favoriteIpsUpgradePlan": MessageLookupByLibrary.simpleMessage("Mejorar plan"),
    "featureToggleMinVersionNotSatisfied": MessageLookupByLibrary.simpleMessage(
      "Tu versión de la app está desactualizada. Actualízala para seguir usándola.",
    ),
    "formValidationError": MessageLookupByLibrary.simpleMessage(
      "Datos del formulario no válidos. Revisa los campos e inténtalo de nuevo.",
    ),
    "fr": MessageLookupByLibrary.simpleMessage("Francés"),
    "france": MessageLookupByLibrary.simpleMessage("Francia"),
    "frequentDisconnectsReason": MessageLookupByLibrary.simpleMessage("Desconexiones frecuentes"),
    "fullPriceLabel": MessageLookupByLibrary.simpleMessage("Precio completo:"),
    "germany": MessageLookupByLibrary.simpleMessage("Alemania"),
    "getAPlanBtn": MessageLookupByLibrary.simpleMessage("Obtener un plan"),
    "getNewIPAddress": MessageLookupByLibrary.simpleMessage(
      "Consigue una nueva dirección IP al actualizar",
    ),
    "getSubscriptionModalDesc": MessageLookupByLibrary.simpleMessage(
      "Protege tu conexión y disfruta de la navegación privada al instante",
    ),
    "getSubscriptionModalTitle": m22,
    "getSubscriptionPlanBtn": m23,
    "gettingIPAddress": MessageLookupByLibrary.simpleMessage("Obteniendo dirección IP..."),
    "goBackButton": MessageLookupByLibrary.simpleMessage("Volver"),
    "goToLoginBtn": MessageLookupByLibrary.simpleMessage("Ir a iniciar sesión"),
    "hapticFeedbackSettingDesc": MessageLookupByLibrary.simpleMessage(
      "Vibra al conectar, desconectar y seleccionar",
    ),
    "hapticFeedbackSettingLbl": MessageLookupByLibrary.simpleMessage("Respuesta háptica"),
    "helpSupportLbl": MessageLookupByLibrary.simpleMessage("Ayuda y soporte"),
    "hi": MessageLookupByLibrary.simpleMessage("Hindi"),
    "hiddenLbl": MessageLookupByLibrary.simpleMessage("Oculto"),
    "highLatencyReason": MessageLookupByLibrary.simpleMessage("Alta latencia"),
    "highSpeed": MessageLookupByLibrary.simpleMessage("Centro de datos"),
    "homeLbl": MessageLookupByLibrary.simpleMessage("Inicio"),
    "id": MessageLookupByLibrary.simpleMessage("Indonesio"),
    "incorrectLocationReason": MessageLookupByLibrary.simpleMessage("Ubicación incorrecta"),
    "incorrectMagicLink": MessageLookupByLibrary.simpleMessage(
      "Enlace mágico incorrecto. Inténtalo de nuevo.",
    ),
    "ipAddressLbl": MessageLookupByLibrary.simpleMessage("Dirección IP"),
    "ipDetails": MessageLookupByLibrary.simpleMessage("Detalles de IP"),
    "ipPool": MessageLookupByLibrary.simpleMessage("Pool de IP"),
    "ipPoolLabel": m24,
    "ipRefreshExhaustedCity": m25,
    "ipRefreshExhaustedCountry": m26,
    "ipRefreshLimitReached": m27,
    "ipType": MessageLookupByLibrary.simpleMessage("Tipo de IP"),
    "ipTypeDataCenter": MessageLookupByLibrary.simpleMessage("IP de centro de datos"),
    "ipTypeDataCenterDisclaimer": MessageLookupByLibrary.simpleMessage(
      "IP de centro de datos optimizadas para velocidad y rendimiento.",
    ),
    "ipTypeDataCenterTab": MessageLookupByLibrary.simpleMessage("Centro de datos"),
    "ipTypeResidential": MessageLookupByLibrary.simpleMessage("IP residenciales"),
    "ipTypeResidentialDisclaimer": MessageLookupByLibrary.simpleMessage(
      "Proporcionadas por hogares reales. Casi indetectables, pero menos estables.",
    ),
    "ipTypeResidentialTab": MessageLookupByLibrary.simpleMessage("Residencial"),
    "ipTypeResidentialTooltipBody": MessageLookupByLibrary.simpleMessage(
      "Las IP residenciales las proporcionan dispositivos domésticos reales, por lo que la disponibilidad puede cambiar con el tiempo.\n\nSi un nodo se desconecta, la app te reconecta a la IP residencial disponible más cercana.",
    ),
    "ipTypeResidentialTooltipTitle": MessageLookupByLibrary.simpleMessage(
      "¿Por qué puede cambiar mi IP?",
    ),
    "it": MessageLookupByLibrary.simpleMessage("Italiano"),
    "italy": MessageLookupByLibrary.simpleMessage("Italia"),
    "ja": MessageLookupByLibrary.simpleMessage("Japonés"),
    "keepSubscriptionBtn": MessageLookupByLibrary.simpleMessage("Mantener suscripción"),
    "killSwitch": MessageLookupByLibrary.simpleMessage("Kill switch"),
    "killSwitchDesc": MessageLookupByLibrary.simpleMessage(
      "Bloquea el tráfico de internet si se cae la conexión VPN",
    ),
    "languageSettingLbl": MessageLookupByLibrary.simpleMessage("Idioma"),
    "light": MessageLookupByLibrary.simpleMessage("Claro"),
    "linkCopied": MessageLookupByLibrary.simpleMessage("¡Enlace copiado al portapapeles!"),
    "linkExpires": MessageLookupByLibrary.simpleMessage(
      "El enlace caduca en 30 minutos y solo se puede usar una vez.",
    ),
    "location": MessageLookupByLibrary.simpleMessage("Ubicación"),
    "locationItemCityCount": m28,
    "locationItemNodeCount": m29,
    "locationItemStatesCount": m30,
    "locationLbl": MessageLookupByLibrary.simpleMessage("Ubicación"),
    "locationUnavailableAction": MessageLookupByLibrary.simpleMessage(
      "Conectar a la IP más cercana",
    ),
    "locationUnavailableSubtitle": MessageLookupByLibrary.simpleMessage(
      "Conéctate a la IP más cercana o elígela manualmente",
    ),
    "locationUnavailableTitle": m31,
    "locationsUpdateFailed": m32,
    "locationsUpdated": m33,
    "loginSessionExpired": MessageLookupByLibrary.simpleMessage(
      "Tu sesión ha caducado. Inicia sesión de nuevo.",
    ),
    "loginSignupLabel": MessageLookupByLibrary.simpleMessage("Inicia sesión o regístrate"),
    "logout": MessageLookupByLibrary.simpleMessage("Cerrar sesión"),
    "logoutConfirmationDesc": MessageLookupByLibrary.simpleMessage(
      "Estás a punto de cerrar sesión. ¿Seguro?",
    ),
    "logoutConfirmationTitle": MessageLookupByLibrary.simpleMessage("Cerrar sesión"),
    "logoutVPNConnectedDesc": MessageLookupByLibrary.simpleMessage(
      "La VPN está activada. Se te desconectará del servidor VPN si continúas cerrando sesión.",
    ),
    "lowLatencyReason": MessageLookupByLibrary.simpleMessage("Baja latencia"),
    "madridLbl": MessageLookupByLibrary.simpleMessage("Madrid, España 🇪🇸"),
    "malwareLbl": MessageLookupByLibrary.simpleMessage("Malware"),
    "manageFavoriteIpsBtn": MessageLookupByLibrary.simpleMessage("Gestionar"),
    "manageOnWebBtn": MessageLookupByLibrary.simpleMessage("Gestionar en la web"),
    "marketingConsentPopupDesc": MessageLookupByLibrary.simpleMessage(
      "¿Quieres recibir novedades por correo, consejos de privacidad y ofertas especiales de Mysterium Network?",
    ),
    "marketingConsentPopupTitle": MessageLookupByLibrary.simpleMessage(
      "Mantente al día por correo",
    ),
    "month": MessageLookupByLibrary.simpleMessage("mes"),
    "monthly": MessageLookupByLibrary.simpleMessage("mensual"),
    "myIp": MessageLookupByLibrary.simpleMessage("Mi IP"),
    "navLocations": MessageLookupByLibrary.simpleMessage("Ubicaciones"),
    "navMap": MessageLookupByLibrary.simpleMessage("Mapa"),
    "navProducts": MessageLookupByLibrary.simpleMessage("Productos"),
    "nextBilling": m34,
    "nextBillingDateLbl": MessageLookupByLibrary.simpleMessage("Próxima fecha de cobro:"),
    "no": MessageLookupByLibrary.simpleMessage("No"),
    "noActiveSubsDesc": MessageLookupByLibrary.simpleMessage(
      "No tienes ninguna suscripción activa",
    ),
    "noEmailApp": MessageLookupByLibrary.simpleMessage("No hay apps de correo en tu dispositivo."),
    "noLocationsFound": MessageLookupByLibrary.simpleMessage("No se encontraron ubicaciones"),
    "noServersAvailable": MessageLookupByLibrary.simpleMessage("No hay servidores disponibles"),
    "noServersAvailableSub": MessageLookupByLibrary.simpleMessage(
      "Hay un problema de conexión y no hay servidores disponibles. Inténtalo más tarde.",
    ),
    "noSubscriptionAction": MessageLookupByLibrary.simpleMessage("Obtener plan"),
    "noSubscriptionTitle": MessageLookupByLibrary.simpleMessage(
      "No hay ningún plan activo disponible",
    ),
    "noneLbl": MessageLookupByLibrary.simpleMessage("Ninguno"),
    "notAvailableMsg": MessageLookupByLibrary.simpleMessage("No disponible"),
    "notNowBtn": MessageLookupByLibrary.simpleMessage("Ahora no"),
    "notReadyToCancelTitle": MessageLookupByLibrary.simpleMessage("¿Aún no quieres cancelar?"),
    "nsfwLbl": MessageLookupByLibrary.simpleMessage("NSFW y malware"),
    "onboardingStep1Desc": MessageLookupByLibrary.simpleMessage(
      "Tu IP y tu ubicación son visibles para sitios web, rastreadores y redes Wi-Fi públicas.",
    ),
    "onboardingStep1Title": MessageLookupByLibrary.simpleMessage("Tu conexión está expuesta"),
    "onboardingStep2Desc": MessageLookupByLibrary.simpleMessage(
      "Mysterium VPN oculta tu IP, tu proveedor y tu ubicación para que navegues con privacidad real.",
    ),
    "onboardingStep2Title": MessageLookupByLibrary.simpleMessage(
      "Oculta tu identidad real con un toque",
    ),
    "onboardingStep3Desc": MessageLookupByLibrary.simpleMessage(
      "Con IP residenciales, tu conexión parece natural, no como el tráfico típico de VPN.",
    ),
    "onboardingStep3Title": MessageLookupByLibrary.simpleMessage(
      "No todas las VPN funcionan igual",
    ),
    "openEmailApp": MessageLookupByLibrary.simpleMessage("Abrir app de correo"),
    "openSystemSettingsBtn": MessageLookupByLibrary.simpleMessage("Abrir ajustes del sistema"),
    "optional": MessageLookupByLibrary.simpleMessage("opcional"),
    "or": MessageLookupByLibrary.simpleMessage("O"),
    "orSelectCountryManually": MessageLookupByLibrary.simpleMessage(
      "Te conectaremos al mejor servidor, o puedes elegir un país manualmente.",
    ),
    "otherReason": MessageLookupByLibrary.simpleMessage("Otro..."),
    "pauseDurationRequiredError": MessageLookupByLibrary.simpleMessage(
      "Selecciona una duración de la pausa.",
    ),
    "pauseForMonths": m35,
    "pauseSubscriptionBtn": MessageLookupByLibrary.simpleMessage("Pausar suscripción"),
    "pauseSubscriptionFailed": MessageLookupByLibrary.simpleMessage(
      "No se pudo pausar tu suscripción. Inténtalo de nuevo.",
    ),
    "pauseSubscriptionInfoDesc": MessageLookupByLibrary.simpleMessage(
      "Puedes pausar tu plan una vez por ciclo de facturación.",
    ),
    "paused": MessageLookupByLibrary.simpleMessage("Pausada"),
    "pausedUntil": m36,
    "pendingTransactionMessage": MessageLookupByLibrary.simpleMessage(
      "Ya tienes una transacción de pago en curso. Complétala antes de iniciar una nueva.",
    ),
    "perMonth": MessageLookupByLibrary.simpleMessage("mes"),
    "pl": MessageLookupByLibrary.simpleMessage("Polaco"),
    "planAlreadyPurchasedMsg": MessageLookupByLibrary.simpleMessage(
      "¡Listo! Ya tienes este plan activo.",
    ),
    "plan_2_years": MessageLookupByLibrary.simpleMessage("Plan de 2 años"),
    "plan_2_years_basic": MessageLookupByLibrary.simpleMessage("Basic 2 años"),
    "plan_2_years_plus": MessageLookupByLibrary.simpleMessage("Plus 2 años"),
    "plan_2_years_pro": MessageLookupByLibrary.simpleMessage("Pro 2 años"),
    "plan_6_months": MessageLookupByLibrary.simpleMessage("Plan de 6 meses"),
    "plan_monthly": MessageLookupByLibrary.simpleMessage("Plan mensual"),
    "plan_monthly_basic": MessageLookupByLibrary.simpleMessage("Basic mensual"),
    "plan_monthly_plus": MessageLookupByLibrary.simpleMessage("Plus mensual"),
    "plan_monthly_pro": MessageLookupByLibrary.simpleMessage("Pro mensual"),
    "plan_yearly": MessageLookupByLibrary.simpleMessage("Plan anual"),
    "plan_yearly_basic": MessageLookupByLibrary.simpleMessage("Basic anual"),
    "plan_yearly_plus": MessageLookupByLibrary.simpleMessage("Plus anual"),
    "plan_yearly_pro": MessageLookupByLibrary.simpleMessage("Pro anual"),
    "poland": MessageLookupByLibrary.simpleMessage("Polonia"),
    "preferences": MessageLookupByLibrary.simpleMessage("Preferencias"),
    "priceIncludesVat": MessageLookupByLibrary.simpleMessage("El precio incluye el IVA aplicable."),
    "pricingPlanSeePlansBtn": MessageLookupByLibrary.simpleMessage("Ver todos los planes"),
    "privacyPolicy": MessageLookupByLibrary.simpleMessage("Política de privacidad"),
    "processingPayment": MessageLookupByLibrary.simpleMessage(
      "Estamos procesando tu pago. Todo estará listo en breve…",
    ),
    "productsActivePlanWebSyncAlert": MessageLookupByLibrary.simpleMessage(
      "Ya tienes un plan activo. Mejora en la web: los cambios se sincronizan automáticamente",
    ),
    "productsAllPlansLbl": MessageLookupByLibrary.simpleMessage("Todos los planes:"),
    "productsBasicDescription": MessageLookupByLibrary.simpleMessage(
      "Lo esencial para la privacidad diaria",
    ),
    "productsDuration1Month": MessageLookupByLibrary.simpleMessage("1 mes"),
    "productsDuration1Year": MessageLookupByLibrary.simpleMessage("1 año"),
    "productsDuration2Year": MessageLookupByLibrary.simpleMessage("2 años"),
    "productsExploreSubtitle": MessageLookupByLibrary.simpleMessage("Explora planes y funciones"),
    "productsManageSubtitle": MessageLookupByLibrary.simpleMessage("Gestiona y mejora en la web"),
    "productsMaxPlanAlert": MessageLookupByLibrary.simpleMessage(
      "Ya tienes el plan más alto disponible.",
    ),
    "productsNotAvailable": MessageLookupByLibrary.simpleMessage(
      "No hay productos disponibles en este momento. Inténtalo de nuevo más tarde.",
    ),
    "productsPlusDescription": MessageLookupByLibrary.simpleMessage(
      "Más dispositivos, más ubicaciones",
    ),
    "productsProDescription": MessageLookupByLibrary.simpleMessage(
      "Máxima protección para usuarios intensivos",
    ),
    "productsSubscribeWebAlert": MessageLookupByLibrary.simpleMessage(
      "Las suscripciones se gestionan en la web. Tu plan se sincronizará con la app automáticamente.",
    ),
    "productsSubscribeWebSubtitle": MessageLookupByLibrary.simpleMessage("Suscríbete en la web"),
    "productsTitle": MessageLookupByLibrary.simpleMessage("Productos VPN"),
    "protectedLbl": MessageLookupByLibrary.simpleMessage("PROTEGIDO"),
    "protocol": MessageLookupByLibrary.simpleMessage("Protocolo"),
    "protocolPickerSettingDesc": MessageLookupByLibrary.simpleMessage(
      "Cambiar el protocolo VPN te desconectará. Tendrás que volver a conectarte después.",
    ),
    "protocolPickerSettingTitle": MessageLookupByLibrary.simpleMessage("Cambio de protocolo VPN"),
    "pt": MessageLookupByLibrary.simpleMessage("Portugués"),
    "ptBR": MessageLookupByLibrary.simpleMessage("Portugués brasileño"),
    "pushNotificationsConsentPopupDesc": MessageLookupByLibrary.simpleMessage(
      "Recibe avisos sobre nuevas funciones, consejos útiles y ofertas exclusivas: solo novedades útiles.",
    ),
    "pushNotificationsConsentPopupTitle": MessageLookupByLibrary.simpleMessage(
      "Mantente al día con las notificaciones push",
    ),
    "pushNotificationsSetting": MessageLookupByLibrary.simpleMessage("Notificaciones push"),
    "pushNotificationsSettingDesc": MessageLookupByLibrary.simpleMessage(
      "Novedades de producto, consejos y ofertas especiales",
    ),
    "qaToolboxLbl": MessageLookupByLibrary.simpleMessage("QA Toolbox"),
    "quitAppConnectedDesc": MessageLookupByLibrary.simpleMessage(
      "Estás conectado. Al salir, Mysterium VPN se cerrará y tu VPN se desconectará.",
    ),
    "quitAppDesc": MessageLookupByLibrary.simpleMessage(
      "Mysterium VPN se cerrará y dejará de ejecutarse en segundo plano.",
    ),
    "quitAppTitle": MessageLookupByLibrary.simpleMessage("¿Salir de Mysterium VPN?"),
    "quitBtn": MessageLookupByLibrary.simpleMessage("Salir"),
    "rateConnection": MessageLookupByLibrary.simpleMessage("¿Cómo está tu conexión?"),
    "rateConnectionDislike": MessageLookupByLibrary.simpleMessage("¿Qué no te gustó?"),
    "rateConnectionLike": MessageLookupByLibrary.simpleMessage("¿Qué te gustó?"),
    "recentLocations": MessageLookupByLibrary.simpleMessage("Ubicaciones recientes"),
    "redeemDiscountCode": MessageLookupByLibrary.simpleMessage("Canjear código de descuento"),
    "redirectToLoginPage": MessageLookupByLibrary.simpleMessage(
      "Tu cuenta se ha eliminado correctamente. Te redirigiremos a la pantalla de inicio de sesión.",
    ),
    "refresh": MessageLookupByLibrary.simpleMessage("Actualizar"),
    "refreshIP": MessageLookupByLibrary.simpleMessage("Actualizar IP"),
    "refreshIPAddress": MessageLookupByLibrary.simpleMessage("Actualizar dirección IP"),
    "refreshIn": m37,
    "refreshLocationsTooltip": m38,
    "renewsOn": m39,
    "resetAppDesc": MessageLookupByLibrary.simpleMessage("Restablece cuando algo no funcione"),
    "resetAppDialogContent": MessageLookupByLibrary.simpleMessage(
      "Si continúas restableciendo la app, se te desconectará de Mysterium VPN.",
    ),
    "resetAppDialogTitle": MessageLookupByLibrary.simpleMessage("La conexión VPN está activa"),
    "resetAppFailed": MessageLookupByLibrary.simpleMessage(
      "No se pudo restablecer la app. Inténtalo de nuevo.",
    ),
    "resetAppSuccess": MessageLookupByLibrary.simpleMessage(
      "La app se ha restablecido correctamente.",
    ),
    "resetAppTitle": MessageLookupByLibrary.simpleMessage("Restablecer app"),
    "resetBtn": MessageLookupByLibrary.simpleMessage("Restablecer"),
    "residential": MessageLookupByLibrary.simpleMessage("Residencial"),
    "residentialCentreComparisonCardItem1": MessageLookupByLibrary.simpleMessage(
      "Parece un usuario real",
    ),
    "residentialCentreComparisonCardItem2": MessageLookupByLibrary.simpleMessage(
      "Más difíciles de detectar",
    ),
    "residentialCentreComparisonCardItem3": MessageLookupByLibrary.simpleMessage("Menos bloqueos"),
    "residentialCentreComparisonCardLbl": MessageLookupByLibrary.simpleMessage("IP RESIDENCIALES"),
    "residentialEducationBlock1Body": MessageLookupByLibrary.simpleMessage(
      "Las IP residenciales provienen de dispositivos domésticos reales, lo que hace que tu tráfico parezca un uso normal de internet.",
    ),
    "residentialEducationBlock1Title": MessageLookupByLibrary.simpleMessage(
      "Dispositivos domésticos reales",
    ),
    "residentialEducationBlock2Body": MessageLookupByLibrary.simpleMessage(
      "Como estas IPs provienen de dispositivos reales, algunos nodos pueden desconectarse de vez en cuando.",
    ),
    "residentialEducationBlock2Title": MessageLookupByLibrary.simpleMessage(
      "La disponibilidad puede cambiar",
    ),
    "residentialEducationBlock3Body": MessageLookupByLibrary.simpleMessage(
      "Si tu IP actual deja de estar disponible, la app te reconecta a la IP residencial disponible más cercana.",
    ),
    "residentialEducationBlock3Title": MessageLookupByLibrary.simpleMessage(
      "Reconexión automática",
    ),
    "residentialEducationGotIt": MessageLookupByLibrary.simpleMessage("Entendido"),
    "residentialEducationSubtitle": MessageLookupByLibrary.simpleMessage(
      "Las IP residenciales son distintas de las IP de centro de datos. Esto es lo que puedes esperar.",
    ),
    "residentialEducationTitle": MessageLookupByLibrary.simpleMessage(
      "Cómo funcionan las IP residenciales",
    ),
    "residentialIpBadge": MessageLookupByLibrary.simpleMessage("IP residencial"),
    "residentialIpsNotAvailableOnPlan": MessageLookupByLibrary.simpleMessage(
      "Las IP residenciales no están disponibles en tu plan actual.",
    ),
    "resumeBtn": MessageLookupByLibrary.simpleMessage("Reanudar"),
    "resumeSubscriptionFailed": MessageLookupByLibrary.simpleMessage(
      "No se pudo reanudar tu suscripción. Inténtalo de nuevo.",
    ),
    "resumeSubscriptionPromptDesc": MessageLookupByLibrary.simpleMessage(
      "Tu suscripción se reanudará de inmediato.",
    ),
    "resumeSubscriptionTitle": MessageLookupByLibrary.simpleMessage("¿Reanudar suscripción?"),
    "resumesOn": m40,
    "retryBtn": MessageLookupByLibrary.simpleMessage("Reintentar"),
    "reviewLeaveReviewBtn": MessageLookupByLibrary.simpleMessage("Dejar una reseña"),
    "reviewPositiveTitle": MessageLookupByLibrary.simpleMessage(
      "¡Genial! ¿Te importaría dejarnos una reseña?",
    ),
    "reviewSatisfactionTitle": MessageLookupByLibrary.simpleMessage(
      "¿Recomendarías esta app a otras personas?",
    ),
    "searchForLocations": MessageLookupByLibrary.simpleMessage("Buscar ubicaciones"),
    "seePlansBtn": MessageLookupByLibrary.simpleMessage("Ver planes"),
    "selectEmailApp": MessageLookupByLibrary.simpleMessage(
      "Elige una app de correo para continuar",
    ),
    "semiAnnual": MessageLookupByLibrary.simpleMessage("semestral"),
    "sendAgain": m41,
    "serverUnreachableError": MessageLookupByLibrary.simpleMessage(
      "No se puede conectar con el servidor. Comprueba tu conexión a internet e inténtalo de nuevo.",
    ),
    "serviceUnavailableError": MessageLookupByLibrary.simpleMessage(
      "Estamos teniendo problemas temporales de red. Inténtalo de nuevo más tarde.",
    ),
    "settingManageBtn": MessageLookupByLibrary.simpleMessage("Gestionar"),
    "settings": MessageLookupByLibrary.simpleMessage("Ajustes"),
    "setupTunnerPermissionsDialogDesc": MessageLookupByLibrary.simpleMessage(
      "Para usar Mysterium VPN, necesitamos tu permiso para instalar un perfil de VPN.",
    ),
    "setupTunnerPermissionsDialogDisclaimer": MessageLookupByLibrary.simpleMessage(
      "Tu anonimato está a salvo. No vemos, recopilamos ni almacenamos nada de tu actividad de navegación.",
    ),
    "setupTunnerPermissionsDialogTitle": MessageLookupByLibrary.simpleMessage(
      "Necesitamos tu permiso",
    ),
    "signIn": MessageLookupByLibrary.simpleMessage("Inicia sesión en Mysterium VPN"),
    "signInAbortedMsg": MessageLookupByLibrary.simpleMessage("Inicio de sesión cancelado"),
    "signInBtn": MessageLookupByLibrary.simpleMessage("Iniciar sesión"),
    "signInDisclaimer": MessageLookupByLibrary.simpleMessage(
      "Mysterium VPN no registra tus actividades en línea, y ningún registro se vincula contigo, tu dispositivo, tu dirección IP ni tu correo. Al iniciar sesión, aceptas nuestros",
    ),
    "sixMonths": MessageLookupByLibrary.simpleMessage("6 meses"),
    "skipBtn": MessageLookupByLibrary.simpleMessage("Omitir"),
    "somethingWentWrong": MessageLookupByLibrary.simpleMessage(
      "Algo salió mal. ¡Inténtalo de nuevo!",
    ),
    "stableConnectionReason": MessageLookupByLibrary.simpleMessage("Conexión estable"),
    "status": MessageLookupByLibrary.simpleMessage("Estado"),
    "stayButton": MessageLookupByLibrary.simpleMessage("Quedarme"),
    "stayOnAppBtn": MessageLookupByLibrary.simpleMessage("Quedarme en la app"),
    "submitBtn": MessageLookupByLibrary.simpleMessage("Enviar"),
    "subscribeOnWebBtn": MessageLookupByLibrary.simpleMessage("Suscríbete en la web"),
    "subscriptionActive": MessageLookupByLibrary.simpleMessage(
      "¡Buenas noticias! Tu suscripción ya está activa.",
    ),
    "subscriptionAllPlansBackToPlans": MessageLookupByLibrary.simpleMessage("Volver a los planes"),
    "subscriptionAllPlansCompareAll": MessageLookupByLibrary.simpleMessage(
      "Comparar todas las funciones",
    ),
    "subscriptionAllPlansCurrentPlan": MessageLookupByLibrary.simpleMessage("Plan actual"),
    "subscriptionAllPlansPurchase": MessageLookupByLibrary.simpleMessage("Obtener plan"),
    "subscriptionAllPlansTabMonth": MessageLookupByLibrary.simpleMessage("Mensual"),
    "subscriptionAllPlansTabYear": MessageLookupByLibrary.simpleMessage("1 año"),
    "subscriptionAllPlansTitle": MessageLookupByLibrary.simpleMessage("Todos los planes"),
    "subscriptionAllPlansUpgrade": MessageLookupByLibrary.simpleMessage("Mejora tu plan"),
    "subscriptionOnboardingBoostProtectionDescription": MessageLookupByLibrary.simpleMessage(
      "Descubre funciones avanzadas como los protocolos VPN y el bloqueo de malware.",
    ),
    "subscriptionOnboardingBoostProtectionTitle": MessageLookupByLibrary.simpleMessage(
      "Refuerza tu protección",
    ),
    "subscriptionOnboardingCancelTourLabel": MessageLookupByLibrary.simpleMessage("Ahora no"),
    "subscriptionOnboardingConnectDescription": MessageLookupByLibrary.simpleMessage(
      "Te conectaremos al mejor servidor.",
    ),
    "subscriptionOnboardingConnectTitle": MessageLookupByLibrary.simpleMessage(
      "Conéctate para mantener tu privacidad",
    ),
    "subscriptionOnboardingManagePlanDescription": MessageLookupByLibrary.simpleMessage(
      "Compra, mejora o consulta los planes disponibles según el acceso de tu cuenta.",
    ),
    "subscriptionOnboardingManagePlanTitle": MessageLookupByLibrary.simpleMessage(
      "Gestiona tu plan",
    ),
    "subscriptionOnboardingMapDesktopDescription": MessageLookupByLibrary.simpleMessage(
      "Navega por el mapa o explora las ubicaciones desde la barra lateral.",
    ),
    "subscriptionOnboardingMapDesktopTitle": MessageLookupByLibrary.simpleMessage(
      "Explora las ubicaciones a tu manera",
    ),
    "subscriptionOnboardingMapMobileDescription": MessageLookupByLibrary.simpleMessage(
      "Navega por el mapa para elegir un país y conectarte al instante.",
    ),
    "subscriptionOnboardingMapMobileTitle": MessageLookupByLibrary.simpleMessage(
      "Conecta desde el mapa",
    ),
    "subscriptionOnboardingPromptDescription": MessageLookupByLibrary.simpleMessage(
      "Familiarízate con la app actualizada y descubre dónde están ahora las funciones clave.",
    ),
    "subscriptionOnboardingPromptTitle": MessageLookupByLibrary.simpleMessage(
      "Haz un recorrido rápido",
    ),
    "subscriptionOnboardingSearchDescription": MessageLookupByLibrary.simpleMessage(
      "Encuentra rápido países, ciudades y servidores con la búsqueda.",
    ),
    "subscriptionOnboardingSearchTitle": MessageLookupByLibrary.simpleMessage(
      "Busca y conéctate más rápido",
    ),
    "subscriptionOnboardingSetupCompleteDescription": MessageLookupByLibrary.simpleMessage(
      "Elige una ubicación para empezar a navegar de forma más privada.",
    ),
    "subscriptionOnboardingSetupCompleteTitle": MessageLookupByLibrary.simpleMessage(
      "Configuración completa",
    ),
    "subscriptionOnboardingStartTourLabel": MessageLookupByLibrary.simpleMessage(
      "Iniciar recorrido",
    ),
    "subscriptionOnboardingVPNLocationsDesktopDescription": MessageLookupByLibrary.simpleMessage(
      "Explora países y ciudades en un solo lugar.",
    ),
    "subscriptionOnboardingVPNLocationsMobileDescription": MessageLookupByLibrary.simpleMessage(
      "Explora países, ciudades, conexiones recientes y servidores especializados en un solo lugar.",
    ),
    "subscriptionOnboardingVPNLocationsTitle": MessageLookupByLibrary.simpleMessage(
      "Explora las ubicaciones de VPN",
    ),
    "subscriptionPlanBestValue": MessageLookupByLibrary.simpleMessage("MEJOR PRECIO"),
    "subscriptionPlanCityLevel": MessageLookupByLibrary.simpleMessage("Opciones a nivel de ciudad"),
    "subscriptionPlanCityLevelDesc": MessageLookupByLibrary.simpleMessage(
      "Ofrece un control de ubicación más preciso que la mayoría de VPN, que suelen limitarte a elegir países o estados enteros.",
    ),
    "subscriptionPlanDevicesSecured": MessageLookupByLibrary.simpleMessage(
      "Dispositivos protegidos a la vez",
    ),
    "subscriptionPlanDoubleVPN": MessageLookupByLibrary.simpleMessage("Doble VPN"),
    "subscriptionPlanDoubleVPNDesc": MessageLookupByLibrary.simpleMessage(
      "Capa extra de seguridad. Enruta tu tráfico de internet a través de dos servidores VPN distintos, cifrando tus datos dos veces y ocultando tu dirección IP tras un segundo servidor",
    ),
    "subscriptionPlanMalwareBlocker": MessageLookupByLibrary.simpleMessage("Bloqueador de malware"),
    "subscriptionPlanMalwareBlockerDesc": MessageLookupByLibrary.simpleMessage(
      "Protege tu dispositivo deteniendo las amenazas antes de que lleguen a él, funcionando en segundo plano sin interrumpirte.",
    ),
    "subscriptionPlanMoneyBack": MessageLookupByLibrary.simpleMessage(
      "Garantía de devolución de 7 días",
    ),
    "subscriptionPlanNameBasic": MessageLookupByLibrary.simpleMessage("Basic"),
    "subscriptionPlanNamePlus": MessageLookupByLibrary.simpleMessage("Plus"),
    "subscriptionPlanNamePro": MessageLookupByLibrary.simpleMessage("Pro"),
    "subscriptionPlanPF1Basic": MessageLookupByLibrary.simpleMessage(
      "Protege 6 dispositivos a la vez",
    ),
    "subscriptionPlanPF1Plus": MessageLookupByLibrary.simpleMessage(
      "Protege 10 dispositivos a la vez",
    ),
    "subscriptionPlanPF2Basic": MessageLookupByLibrary.simpleMessage("57 países compatibles"),
    "subscriptionPlanPF2Plus": MessageLookupByLibrary.simpleMessage(
      "Más de 100 países compatibles",
    ),
    "subscriptionPlanPF3Basic": MessageLookupByLibrary.simpleMessage("10 servidores"),
    "subscriptionPlanPF3Plus": MessageLookupByLibrary.simpleMessage("100 servidores"),
    "subscriptionPlanPF4Basic": MessageLookupByLibrary.simpleMessage("Protocolo VPN"),
    "subscriptionPlanPF4Plus": MessageLookupByLibrary.simpleMessage(
      "Más de 7.500 IP residenciales",
    ),
    "subscriptionPlanPF5Plus": MessageLookupByLibrary.simpleMessage("Protocolo VPN"),
    "subscriptionPlanPF6Plus": MessageLookupByLibrary.simpleMessage("Opciones a nivel de ciudad"),
    "subscriptionPlanResidentialIPs": MessageLookupByLibrary.simpleMessage("IP residenciales"),
    "subscriptionPlanResidentialIPsDesc": MessageLookupByLibrary.simpleMessage(
      "Aparece como un usuario doméstico normal, para que puedas acceder a servicios de streaming y evitar la detección de VPN.",
    ),
    "subscriptionPlanSavePercent": m42,
    "subscriptionPlanSaveWith": m43,
    "subscriptionPlanServers": MessageLookupByLibrary.simpleMessage("Servidores"),
    "subscriptionPlanSupportedCountries": MessageLookupByLibrary.simpleMessage(
      "Países compatibles",
    ),
    "subscriptionPlanWireGuard": MessageLookupByLibrary.simpleMessage("Protocolo VPN"),
    "subscriptionPlanWireGuardDesc": MessageLookupByLibrary.simpleMessage(
      "WireGuard: protocolo rápido, ideal para juegos y streaming\nOpenVPN: protocolo muy configurable que funciona donde otros fallan (no disponible en Android)",
    ),
    "subscriptionProcessCanceled": MessageLookupByLibrary.simpleMessage(
      "No completaste los cambios en tu suscripción.",
    ),
    "subscriptionResumed": MessageLookupByLibrary.simpleMessage(
      "Tu suscripción está activa de nuevo.",
    ),
    "subscriptionUpgrade": MessageLookupByLibrary.simpleMessage("Mejorar"),
    "subscriptionUpgradeCTA": m44,
    "subscriptionUpgradeModalDescription": MessageLookupByLibrary.simpleMessage(
      "para acceder a más de 7.500 IP residenciales",
    ),
    "subscriptionUpgradeModalTitle": m45,
    "subscriptionUpgradeSeeAllPlans": MessageLookupByLibrary.simpleMessage("Ver todos los planes"),
    "subscriptionVerificationFailed": MessageLookupByLibrary.simpleMessage(
      "Reintentar verificación",
    ),
    "subscripton": MessageLookupByLibrary.simpleMessage("Suscripción"),
    "switchToLocationBtn": m46,
    "system": MessageLookupByLibrary.simpleMessage("Sistema"),
    "takeBackTheInternetLbl": MessageLookupByLibrary.simpleMessage("Recupera internet."),
    "termsAndConditions": MessageLookupByLibrary.simpleMessage("Términos y condiciones"),
    "termsConditionsAcceptBtn": MessageLookupByLibrary.simpleMessage("Aceptar"),
    "termsConditionsAcceptingBtn": MessageLookupByLibrary.simpleMessage("Aceptando"),
    "termsConditionsCheckingBtn": MessageLookupByLibrary.simpleMessage("Buscando actualizaciones"),
    "termsConditionsLoadFailureContent": MessageLookupByLibrary.simpleMessage(
      "Los términos y condiciones actualizados deben estar disponibles para que puedas revisarlos antes de aceptarlos. Inténtalo de nuevo.",
    ),
    "termsConditionsLoadFailureTitle": MessageLookupByLibrary.simpleMessage(
      "No pudimos cargar los términos y condiciones",
    ),
    "termsConditionsLoading": MessageLookupByLibrary.simpleMessage(
      "Cargando los términos y condiciones",
    ),
    "termsConditionsLoadingBtn": MessageLookupByLibrary.simpleMessage("Cargando contenido"),
    "termsConditionsSaveFailureContent": MessageLookupByLibrary.simpleMessage(
      "Algo salió mal al aceptar los términos y condiciones actualizados. Inténtalo de nuevo para seguir usando Mysterium VPN.",
    ),
    "termsConditionsSaveFailureTitle": MessageLookupByLibrary.simpleMessage(
      "No pudimos guardar tu aceptación",
    ),
    "termsConditionsUpdatedSubtitle": MessageLookupByLibrary.simpleMessage(
      "Hemos actualizado nuestros términos y condiciones. Revísalos y acéptalos para seguir usando Mysterium VPN.",
    ),
    "termsConditionsUpdatedTitle": MessageLookupByLibrary.simpleMessage(
      "Nuestros términos y condiciones han cambiado",
    ),
    "title": MessageLookupByLibrary.simpleMessage("Hola"),
    "toManyRequestsErrorMsg": MessageLookupByLibrary.simpleMessage(
      "Demasiadas solicitudes. Inténtalo de nuevo más tarde.",
    ),
    "tokenAlreadyUsed": MessageLookupByLibrary.simpleMessage(
      "Token ya utilizado. Inténtalo de nuevo.\n",
    ),
    "tooManyConnectionsBannerCTADisconnect": MessageLookupByLibrary.simpleMessage("Desconectar"),
    "tooManyConnectionsBannerCTAReconnect": MessageLookupByLibrary.simpleMessage("Reconectar"),
    "tooManyConnectionsBannerDesc": MessageLookupByLibrary.simpleMessage(
      "Has alcanzado el límite máximo de 6 dispositivos conectados en tu cuenta. Para seguir usando la VPN, pulsa para reconectar.",
    ),
    "tooManyConnectionsBannerDescConnected": MessageLookupByLibrary.simpleMessage(
      "Has alcanzado el límite máximo de 6 dispositivos conectados en tu cuenta. Para seguir usando la VPN, pulsa desconectar e inténtalo de nuevo.",
    ),
    "tooManyConnectionsBannerTitle": MessageLookupByLibrary.simpleMessage("Se te ha desconectado"),
    "topLocations": MessageLookupByLibrary.simpleMessage("Ubicaciones principales"),
    "tr": MessageLookupByLibrary.simpleMessage("Turco"),
    "tryAgainBtn": MessageLookupByLibrary.simpleMessage("Reintentar"),
    "tryAnotherLocation": MessageLookupByLibrary.simpleMessage("Prueba a buscar otra ubicación"),
    "tunnelDegradedDesc": MessageLookupByLibrary.simpleMessage(
      "La IP a la que estás conectado puede tener problemas. Prueba a actualizarla, o cierra esto y elige otro país.",
    ),
    "tunnelDegradedDescNoRefresh": MessageLookupByLibrary.simpleMessage(
      "La IP a la que estás conectado puede tener problemas. No hay otras IP disponibles para esta ubicación — cierra esto y elige otro país.",
    ),
    "tunnelDegradedRefresh": MessageLookupByLibrary.simpleMessage("Actualizar IP"),
    "tunnelDegradedTitle": MessageLookupByLibrary.simpleMessage(
      "La conexión puede estar degradada",
    ),
    "tunnelNoNetwork": MessageLookupByLibrary.simpleMessage(
      "No se ha detectado conexión a internet.",
    ),
    "tunnelPermissionRequired": MessageLookupByLibrary.simpleMessage(
      "Debes conceder permiso para iniciar el túnel VPN.",
    ),
    "tunnelSetupError": MessageLookupByLibrary.simpleMessage(
      "Ocurrió un error al configurar el túnel",
    ),
    "typeDelete": m47,
    "typeFeedback": MessageLookupByLibrary.simpleMessage("Escribe tus comentarios aquí..."),
    "udpBlockedConfirm": MessageLookupByLibrary.simpleMessage("Cambiar a OpenVPN"),
    "udpBlockedDesc": MessageLookupByLibrary.simpleMessage(
      "Parece que WireGuard está bloqueado en esta red. OpenVPN se conecta de otra forma y suele funcionar aquí. ¿Cambiar ahora?",
    ),
    "udpBlockedSwitched": MessageLookupByLibrary.simpleMessage(
      "Cambiado a OpenVPN. Puedes cambiarlo cuando quieras en Ajustes.",
    ),
    "udpBlockedTitle": MessageLookupByLibrary.simpleMessage("Conexión WireGuard bloqueada"),
    "ukraine": MessageLookupByLibrary.simpleMessage("Ucrania"),
    "unableToConnectToPaymentProcesor": MessageLookupByLibrary.simpleMessage(
      "¡No se pudo conectar con el procesador de pagos! Inténtalo de nuevo.",
    ),
    "unauthenticatedBannerTitle": MessageLookupByLibrary.simpleMessage("No has iniciado sesión"),
    "unauthenticatedSettingSubtitle": MessageLookupByLibrary.simpleMessage(
      "Inicia sesión para acceder a tu cuenta y desbloquear todas las funciones",
    ),
    "unauthenticatedSettingTitle": MessageLookupByLibrary.simpleMessage("No has iniciado sesión"),
    "undo": MessageLookupByLibrary.simpleMessage("Deshacer"),
    "unprotectedLbl": MessageLookupByLibrary.simpleMessage("DESPROTEGIDO"),
    "unstableSpeedReason": MessageLookupByLibrary.simpleMessage("Velocidad inestable"),
    "updateBtn": MessageLookupByLibrary.simpleMessage("Actualizar"),
    "updateCurrentVersionLbl": MessageLookupByLibrary.simpleMessage("Tu versión"),
    "updateDownloadStarted": MessageLookupByLibrary.simpleMessage(
      "Descarga iniciada. Abre el archivo para instalar la actualización.",
    ),
    "updateRequiredTitle": MessageLookupByLibrary.simpleMessage("Actualización necesaria"),
    "updateRequiredVersionLbl": MessageLookupByLibrary.simpleMessage("Necesaria"),
    "userIntentBestSpeed": MessageLookupByLibrary.simpleMessage("Mejor velocidad"),
    "userIntentBestSpeedDesc": MessageLookupByLibrary.simpleMessage(
      "Conéctate al servidor más rápido disponible para un rendimiento óptimo",
    ),
    "userIntentLabel": MessageLookupByLibrary.simpleMessage("Servidor especializado"),
    "userIntentLowLatency": MessageLookupByLibrary.simpleMessage("Baja latencia"),
    "userIntentLowLatencyDesc": MessageLookupByLibrary.simpleMessage(
      "Te conecta automáticamente al servidor más cercano para un acceso estable y fiable",
    ),
    "userIntentMaxPrivacy": MessageLookupByLibrary.simpleMessage("Máxima privacidad"),
    "userIntentMaxPrivacyDesc": MessageLookupByLibrary.simpleMessage(
      "Consigue un servidor con las mejores opciones de libertad de expresión y velocidad según el país",
    ),
    "userIntentNearestLocation": MessageLookupByLibrary.simpleMessage("Ubicación más cercana"),
    "userIntentNearestLocationDesc": MessageLookupByLibrary.simpleMessage(
      "Te conecta a la IP de VPN disponible más cercana para la mejor velocidad y rendimiento según tu ubicación actual",
    ),
    "userIntentP2P": MessageLookupByLibrary.simpleMessage("P2P"),
    "userIntentP2PDesc": MessageLookupByLibrary.simpleMessage(
      "Elige el mejor servidor para transacciones cripto seguras, compartir archivos, alojar juegos y comunicaciones",
    ),
    "userIntentStreaming": MessageLookupByLibrary.simpleMessage("Streaming"),
    "userIntentStreamingDesc": MessageLookupByLibrary.simpleMessage(
      "Accede a tus series y películas favoritas desde plataformas específicas de cada región",
    ),
    "viewAllFeaturesBtn": MessageLookupByLibrary.simpleMessage("Ver todas las funciones"),
    "viewLessBtn": MessageLookupByLibrary.simpleMessage("Ver menos"),
    "vodafoneLbl": MessageLookupByLibrary.simpleMessage("Vodafone Iberia"),
    "vpnDetails": MessageLookupByLibrary.simpleMessage("Detalles de VPN"),
    "vpnIp": MessageLookupByLibrary.simpleMessage("IP de VPN"),
    "vpnProtocolSettingLbl": MessageLookupByLibrary.simpleMessage("Protocolo VPN"),
    "year": MessageLookupByLibrary.simpleMessage("año"),
    "yearly": MessageLookupByLibrary.simpleMessage("anual"),
    "yes": MessageLookupByLibrary.simpleMessage("Sí"),
    "zh": MessageLookupByLibrary.simpleMessage("Chino"),
  };
}
