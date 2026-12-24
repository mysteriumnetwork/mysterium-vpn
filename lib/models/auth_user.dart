// Package imports:
import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_user.freezed.dart';

@freezed
abstract class AuthUser with _$AuthUser {
  factory AuthUser({required String userId, required String username}) = _AuthData;
}
