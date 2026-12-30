import 'dart:convert';
import 'dart:io';

/// Self-signed and made for these tests only; it secures nothing.
const _certificate = '''
-----BEGIN CERTIFICATE-----
MIIBfjCCASWgAwIBAgIUUEHQ+7aC5psDwkaDm3RItuWADwAwCgYIKoZIzj0EAwIw
FDESMBAGA1UEAwwJbG9jYWxob3N0MCAXDTI2MTIzMDA2MzkyN1oYDzIxMjYxMjA2
MDYzOTI3WjAUMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjO
PQMBBwNCAASmfvQvXPBX7RZTMftr4qfAYxDKHQCnekz+HAFJgLFw/pZ1n12o6eT5
BzvR3zJdbcCmkgysIPfhPSnIDFVuRd/bo1MwUTAdBgNVHQ4EFgQUuTvfuUMiEMUv
V+him1d1gN1G1MQwHwYDVR0jBBgwFoAUuTvfuUMiEMUvV+him1d1gN1G1MQwDwYD
VR0TAQH/BAUwAwEB/zAKBggqhkjOPQQDAgNHADBEAiBt0Auzi0B8zd4vvF1dullD
vzGb6wmlHBV6eJGPFdYl8AIgKpH/Aekqe/RYH3DrIqN33WsaV4MXOZyJw5hp9Mnr
wjo=
-----END CERTIFICATE-----
''';

const _key = '''
-----BEGIN PRIVATE KEY-----
MIGHAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBG0wawIBAQQgWGhIoROd+LZmT1EB
Q6CeDq0DFEh2uCbE0Fw/z37OoaahRANCAASmfvQvXPBX7RZTMftr4qfAYxDKHQCn
ekz+HAFJgLFw/pZ1n12o6eT5BzvR3zJdbcCmkgysIPfhPSnIDFVuRd/b
-----END PRIVATE KEY-----
''';

/// A TLS server on a free loopback port.
Future<SecureServerSocket> bindLoopbackTls() => SecureServerSocket.bind(
  InternetAddress.loopbackIPv4,
  0,
  SecurityContext()
    ..useCertificateChainBytes(utf8.encode(_certificate))
    ..usePrivateKeyBytes(utf8.encode(_key)),
);
