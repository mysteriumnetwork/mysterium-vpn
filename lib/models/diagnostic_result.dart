import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';

part 'diagnostic_result.freezed.dart';

@freezed
abstract class DiagnosticResult with _$DiagnosticResult {
  const factory DiagnosticResult(
    DiagnosticFinding finding, {
    Duration? latency,

    /// Why a check failed, for the report only.
    String? error,
  }) = _DiagnosticResult;

  const DiagnosticResult._();

  DiagnosticStatus get status => finding.status;
}
