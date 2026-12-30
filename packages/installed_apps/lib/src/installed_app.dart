/// An app the user can pick.
class InstalledApp {
  const InstalledApp({
    required this.id,
    required this.name,
    List<String>? programs,
    this.shellName,
    this.file,
  }) : _programs = programs;

  /// Stays the same when the app is updated. On Android its package name.
  final String id;

  /// Display name in the device's language (e.g. "Gmail").
  final String name;

  final List<String>? _programs;

  /// What a tunnel knows it by. On Android its package name. On Windows full paths, or with a `*`
  /// at the end the beginnings of several.
  List<String> get programs => _programs ?? [id];

  /// Windows only: what the shell finds it by.
  final String? shellName;

  /// Windows only: the file that was picked by hand, and all there is to the app then. Null if it
  /// is in the Start menu.
  final String? file;
}
