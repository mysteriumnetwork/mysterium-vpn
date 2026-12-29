import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:installed_apps/src/installed_app.dart';
import 'package:installed_apps/src/windows_apps.dart';
import 'package:installed_apps/src/windows_shell.dart';

/// A program that cannot be picked: this app, one that Windows runs its services with, or one
/// that is not on this machine.
class UnsuitableProgram implements Exception {
  const UnsuitableProgram();

  @override
  String toString() => 'This program cannot be picked';
}

/// The apps of a PC. What asks Windows blocks, and COM ties it to a thread, so it runs in isolates.
class WindowsInstalledApps {
  const WindowsInstalledApps();

  Future<List<InstalledApp>> list(List<String> picked) => Isolate.run(() => _read(picked).list());

  Future<Uint8List> icon(InstalledApp app, int size) {
    final shellName = app.shellName!;
    return Isolate.run(() => shellIcon(shellName, size));
  }

  Future<InstalledApp?> pick(List<String> picked) {
    final window = activeWindow();
    return Isolate.run(() {
      final file = pickProgramFile(window);
      if (file == null) {
        return null;
      }
      final String path;
      try {
        // Out of folders that have links to all kinds of programs, and off drives that the service
        // which needs the path does not know.
        path = File(file).resolveSymbolicLinksSync();
      } on FileSystemException {
        throw const UnsuitableProgram();
      }
      return _read(picked).pick(path) ?? (throw const UnsuitableProgram());
    });
  }

  /// This app and the browser engine that many others use, WebView2.
  List<String> get companions => [
    Platform.resolvedExecutable,
    for (final folder in ['ProgramFiles(x86)', 'LOCALAPPDATA'])
      if (Platform.environment[folder] case final path?) '$path\\Microsoft\\EdgeWebView\\*',
  ];

  static WindowsApps _read(List<String> picked) => WindowsApps(
    startMenu(),
    picked: picked,
    folders: _folders(),
    disk: _Disk(),
    ownProgram: Platform.resolvedExecutable,
  );
}

WindowsFolders _folders() {
  final variables = Platform.environment;
  String? folder(String variable) => variables[variable];
  final localData = folder('LOCALAPPDATA') ?? '';
  final programs = [?folder('ProgramFiles'), ?folder('ProgramFiles(x86)')];
  final home = folder('USERPROFILE');
  return WindowsFolders(
    windows: folder('SystemRoot') ?? r'C:\Windows',
    containers: [...programs, localData, ?folder('APPDATA')],
    localData: localData,
    shared: [
      ...programs,
      for (final path in programs) '$path\\Common Files',
      localData,
      '$localData\\Programs',
      ?folder('TEMP'),
      ?folder('APPDATA'),
      ?folder('ProgramData'),
      ?folder('PUBLIC'),
      if (home != null) ...[home, File(home).parent.path, '$home\\AppData'],
      // Often moved, to OneDrive for one.
      ...userFolders(),
    ],
  );
}

/// Without the drives that the service which needs the paths does not know.
class _Disk implements Disk {
  final _drives = <String, bool>{};

  bool _hasDriveOf(String path) => _drives[path[0]] ??= switch (driveTarget(path[0])) {
    final target? => isDriveForAll(target),
    null => false,
  };

  @override
  bool isFile(String path) => _hasDriveOf(path) && FileSystemEntity.isFileSync(path);

  @override
  bool isFolder(String path) => _hasDriveOf(path) && FileSystemEntity.isDirectorySync(path);

  @override
  ({List<String> files, List<String> folders}) list(String folder) {
    final entries = <FileSystemEntity>[];
    try {
      entries.addAll(Directory(folder).listSync(followLinks: false));
    } on FileSystemException {
      // Not ours to read, so nothing to say about.
    }
    return (
      files: [for (final entry in entries.whereType<File>()) entry.path],
      folders: [for (final entry in entries.whereType<Directory>()) entry.path],
    );
  }

  @override
  String? read(String path) {
    try {
      return utf8.decode(File(path).readAsBytesSync(), allowMalformed: true);
    } on FileSystemException {
      return null;
    }
  }

  @override
  String? describe(String path) => describeProgram(path);
}
