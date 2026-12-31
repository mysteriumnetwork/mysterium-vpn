import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/models/models.dart' hide Response;
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:talker/talker.dart';
import 'package:vpn_api/vpn_api.dart';

import '../../support/mocks.dart';

void main() {
  late MockVpnApi api;
  late MockAuthentication auth;

  setUp(() {
    api = MockVpnApi();
    auth = MockAuthentication();
    when(api.getAuthentication()).thenReturn(auth);
  });

  RestAuthRepository build({
    Future<Uri> Function(Uri)? resolveWebUrl,
    MockAuthSessionGateway? authSession,
    Talker? logger,
  }) => RestAuthRepository(
    api: api,
    networkService: MockNetworkService(),
    authSession: authSession ?? MockAuthSessionGateway(),
    logger: logger ?? Talker(settings: TalkerSettings(useConsoleLogs: false)),
    securedStorage: MockSecureStorageService(),
    localDb: MockLocalDBService(),
    resolveWebUrl: resolveWebUrl,
  );

  Response<MagicLinkResponse> ok(String code) => Response<MagicLinkResponse>(
    requestOptions: RequestOptions(),
    statusCode: 200,
    data: MagicLinkResponse(code: code),
  );

  ApiException rejected(int status) => ApiException(
    RequestOptions(),
    'rejected',
    code: status,
    kind: ApiErrorKind.server,
    identifier: 'magic_link',
    endpoint: '/magic-link',
    severity: ExceptionSeverity.medium,
    response: Response<Object?>(requestOptions: RequestOptions(), statusCode: status),
  );

  List<String?> sentOrigins() =>
      verify(auth.requestMagicLink(magicLinkRequest: captureAnyNamed('magicLinkRequest'))).captured
          .map((request) => (request as MagicLinkRequest).preferredOrigin)
          .toList();

  final pkce = PkcePair.generate();

  // No Google Sign-In plugin on the test host, so its initialisation always fails here.
  test('logout completes when Google Sign-In cannot be initialised', () async {
    await build().logout(invalidateRemotely: false);
  });

  test('a logout is logged by user id, never by email', () async {
    final session = MockAuthSessionGateway();
    when(session.user).thenReturn(AuthUser(userId: 'u1', username: 'a@b.c'));
    final logger = Talker(settings: TalkerSettings(useConsoleLogs: false));

    await build(authSession: session, logger: logger).logout(invalidateRemotely: false);

    final logged = logger.history.map((it) => it.message).join('\n');
    expect(logged, contains('User u1 logged out'));
    expect(logged, isNot(contains('a@b.c')));
  });

  test('a Google sign-in still fails loudly when it cannot be initialised', () async {
    await expectLater(build().signInWithGoogle(), throwsA(anything));
  });

  group('Google sign-in', () {
    Future<String> signInFailingWith(GoogleSignInException failure) {
      final original = GoogleSignInPlatform.instance;
      addTearDown(() => GoogleSignInPlatform.instance = original);
      GoogleSignInPlatform.instance = _FakeGoogleSignIn(failure);
      return build().signInWithGoogle();
    }

    test('a cancelled sign-in is an abort, not an error', () async {
      for (final description in [
        null,
        '[16] Cancelled by user.',
        'activity is cancelled by the user.',
        'The user canceled the sign-in flow.',
      ]) {
        await expectLater(
          signInFailingWith(
            GoogleSignInException(
              code: GoogleSignInExceptionCode.canceled,
              description: description,
            ),
          ),
          throwsA(isA<SignInAborted>()),
          reason: description,
        );
      }
    });

    test('any other failure is passed on as it is', () async {
      for (final failure in const [
        // Android files this as a cancel, though the user cancelled nothing.
        GoogleSignInException(
          code: GoogleSignInExceptionCode.canceled,
          description: '[16] Account reauth failed.',
        ),
        GoogleSignInException(code: GoogleSignInExceptionCode.uiUnavailable),
      ]) {
        await expectLater(signInFailingWith(failure), throwsA(same(failure)));
      }
    });
  });

  test('sends the resolved origin when discovery moved the web app', () async {
    final fallback = Uri.https('unblocked-app.mysteriumvpn.com');
    when(auth.requestMagicLink(magicLinkRequest: anyNamed('magicLinkRequest')))
        .thenAnswer((_) async => ok('code'));

    final code = await build(resolveWebUrl: (_) async => fallback)
        .signInWithEmail(email: 'user@example.com', pkcePair: pkce);

    expect(code, 'code');
    expect(sentOrigins(), [fallback.origin]);
  });

  test('omits the origin when it is the one the backend already defaults to', () async {
    when(auth.requestMagicLink(magicLinkRequest: anyNamed('magicLinkRequest')))
        .thenAnswer((_) async => ok('code'));

    await build(resolveWebUrl: (_) async => Env.webAppUri)
        .signInWithEmail(email: 'user@example.com', pkcePair: pkce);

    // A user who is not blocked must send exactly what they sent before.
    expect(sentOrigins(), [null]);
  });

  test('omits the origin when no resolver is wired', () async {
    when(auth.requestMagicLink(magicLinkRequest: anyNamed('magicLinkRequest')))
        .thenAnswer((_) async => ok('code'));

    await build().signInWithEmail(email: 'user@example.com', pkcePair: pkce);

    expect(sentOrigins(), [null]);
  });

  test('retries without the origin when the backend will not accept it', () async {
    for (final status in [400, 422]) {
      api = MockVpnApi();
      auth = MockAuthentication();
      when(api.getAuthentication()).thenReturn(auth);
      var attempt = 0;
      when(auth.requestMagicLink(magicLinkRequest: anyNamed('magicLinkRequest')))
          .thenAnswer((_) async {
            attempt++;
            if (attempt == 1) {
              throw rejected(status);
            }
            return ok('code');
          });

      final code = await build(
        resolveWebUrl: (_) async => Uri.https('unblocked-app.mysteriumvpn.com'),
      ).signInWithEmail(email: 'user@example.com', pkcePair: pkce);

      // A link to the default domain beats no link at all.
      expect(code, 'code', reason: 'status $status should have been retried');
      expect(sentOrigins(), ['https://unblocked-app.mysteriumvpn.com', null]);
    }
  });

  test('a rejection that is not about the origin is not retried', () async {
    when(auth.requestMagicLink(magicLinkRequest: anyNamed('magicLinkRequest')))
        .thenThrow(rejected(500));

    await expectLater(
      build(resolveWebUrl: (_) async => Uri.https('unblocked-app.mysteriumvpn.com'))
          .signInWithEmail(email: 'user@example.com', pkcePair: pkce),
      throwsA(isA<ApiException>()),
    );
    expect(sentOrigins().length, 1);
  });

  test('a failing resolver still sends the request', () async {
    when(auth.requestMagicLink(magicLinkRequest: anyNamed('magicLinkRequest')))
        .thenAnswer((_) async => ok('code'));

    final code = await build(resolveWebUrl: (_) async => throw Exception('offline'))
        .signInWithEmail(email: 'user@example.com', pkcePair: pkce);

    expect(code, 'code');
    expect(sentOrigins(), [null]);
  });
}

/// A Google Sign-In whose interactive sign-in always ends in [failure].
class _FakeGoogleSignIn extends GoogleSignInPlatform {
  _FakeGoogleSignIn(this.failure);

  final GoogleSignInException failure;

  @override
  Future<void> init(InitParameters params) async {}

  @override
  bool supportsAuthenticate() => true;

  @override
  Future<AuthenticationResults> authenticate(AuthenticateParameters params) async => throw failure;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
