import 'package:mysterium_vpn/common/exceptions/exceptions.dart';

/// A user-facing auth failure surfaced by `AuthStore`.
///
/// The store sets this (translation-free); the UI layer maps it to a localized
/// message and shows it — see `authErrorMessage` + the reaction in `app.dart`.
enum AuthErrorType {
  tokenAlreadyUsed,
  incorrectMagicLink,
  authenticationFailed,
  signInAborted,
  notAvailable,
  sessionExpired,
  generic,

  /// A failed request; the UI describes [AuthError.apiError].
  apiError,
}

class AuthError {
  const AuthError(this.type, [this.apiError]);

  /// Convenience for the common "something went wrong" case.
  static const generic = AuthError(AuthErrorType.generic);

  final AuthErrorType type;

  /// Present only for [AuthErrorType.apiError].
  final ApiException? apiError;
}
