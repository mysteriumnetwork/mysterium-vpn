import 'dart:async';

import 'package:mysterium_vpn/common/exceptions/exceptions.dart';

/// Expected errors the app already handles; Crashlytics and Sentry drop them.
bool isNonActionable(Object? error) =>
    error is ApiException ||
    error is SignInAborted ||
    error is KeyDoesNotExistException ||
    error is TimeoutException ||
    error is OperationCancelledException ||
    error is SubscriptionRequiredException ||
    error is RefreshTokenNotFoundException ||
    error is StorageUnavailableException ||
    error is UnavailableLocationException ||
    error is DeviceLimitReachedException;
