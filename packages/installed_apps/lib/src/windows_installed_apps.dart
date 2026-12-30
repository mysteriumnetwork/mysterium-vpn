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

  Future<List<InstalledApp>> list(List<String> picked, {bool onlyPicked = false}) =>
      Isolate.run(() => _read(picked).list(onlyPicked: onlyPicked));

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

  static WindowsApps _read(List<String> picked) {
    final disk = _Disk();
    return WindowsApps(
      startMenu(),
      picked: picked,
      folders: _folders(disk),
      disk: disk,
      ownProgram: Platform.resolvedExecutable,
    );
  }
}

WindowsFolders _folders(Disk disk) {
  final variables = Platform.environment;
  String? folder(String variable) => variables[variable];
  // One can have been moved to another drive, with a link in its place.
  List<String> andReal(List<String> paths) => {...paths, ...paths.map(disk.resolve)}.toList();
  final localData = folder('LOCALAPPDATA') ?? '';
  final programData = folder('ProgramData') ?? r'C:\ProgramData';
  final programs = [?folder('ProgramFiles'), ?folder('ProgramFiles(x86)')];
  final home = folder('USERPROFILE');
  return WindowsFolders(
    windows: folder('SystemRoot') ?? r'C:\Windows',
    containers: andReal([...programs, localData, ?folder('APPDATA')]),
    localData: localData,
    programData: programData,
    shared: andReal([
      ...programs,
      for (final path in programs) '$path\\Common Files',
      localData,
      '$localData\\Programs',
      ?folder('TEMP'),
      ?folder('APPDATA'),
      programData,
      ?folder('PUBLIC'),
      ?folder('OneDrive'),
      ?folder('OneDriveCommercial'),
      ?folder('OneDriveConsumer'),
      if (home != null) ...[home, File(home).parent.path, '$home\\AppData'],
      // Often moved, to OneDrive for one.
      ...userFolders(),
    ]),
  );
}

/// Without the drives that the service which needs the paths does not know.
class _Disk implements Disk {
  final _drives = <String, bool>{};
  final _listings = <String, Listing>{};

  bool _hasDriveOf(String path) =>
      path.isNotEmpty &&
      (_drives[path[0]] ??= switch (driveTarget(path[0])) {
        final target? => isDriveForAll(target),
        null => false,
      });

  @override
  bool isFile(String path) => _hasDriveOf(path) && FileSystemEntity.isFileSync(path);

  @override
  bool isFolder(String path) => _hasDriveOf(path) && FileSystemEntity.isDirectorySync(path);

  @override
  Listing list(String folder) => _listings[folder.toLowerCase()] ??= _list(folder);

  Listing _list(String folder) {
    final listing = (files: <String>[], folders: <String>[], links: <String, String>{});
    final List<FileSystemEntity> entries;
    try {
      entries = _hasDriveOf(folder) ? Directory(folder).listSync(followLinks: false) : const [];
    } on FileSystemException {
      return listing; // Not ours to read, so nothing to say about.
    }
    for (final entry in entries) {
      final path = entry.path;
      final isLink = entry is Link;
      final target = isLink ? resolve(path) : path;
      if (target.toLowerCase() != path.toLowerCase()) {
        listing.links[path] = target;
        // What OneDrive has in the cloud is listed as a link, and leads to itself.
      } else if (entry is Directory || (isLink && isFolder(path))) {
        listing.folders.add(path);
      } else if (entry is File || (isLink && isFile(path))) {
        listing.files.add(path);
      }
    }
    return listing;
  }

  @override
  String resolve(String path) {
    if (!_hasDriveOf(path)) {
      return path;
    }
    try {
      final real = File(path).resolveSymbolicLinksSync();
      // As that of a drive has.
      return real.endsWith(r'\') ? real.substring(0, real.length - 1) : real;
    } on FileSystemException {
      return path;
    }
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
