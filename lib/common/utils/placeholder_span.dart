import 'package:flutter/painting.dart';

// Stands in for the value while formatting, to find where the locale puts it.
const _marker = '\uE000';

/// [message] with [value] filled in as its own span in [style].
TextSpan placeholderSpan(
  String Function(String value) message,
  String value, {
  required TextStyle style,
}) {
  final text = message(_marker);
  final at = text.indexOf(_marker);
  if (at < 0) {
    return TextSpan(text: text);
  }
  return TextSpan(
    children: [
      TextSpan(text: text.substring(0, at)),
      TextSpan(text: value, style: style),
      TextSpan(text: text.substring(at + _marker.length)),
    ],
  );
}
