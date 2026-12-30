import 'package:installed_apps/src/installed_app.dart';

/// An entry of the Start menu.
class StartMenuEntry {
  const StartMenuEntry({
    required this.name,
    required this.shellName,
    this.target,
    this.arguments,
    this.packageFolder,
  });

  final String name;

  /// What the shell finds it by.
  final String shellName;

  /// What a shortcut starts: the path of a program, or something else such as a link.
  final String? target;
  final String? arguments;

  /// Where an app that is a package, such as those of the Store, is installed.
  final String? packageFolder;
}

/// Folders of this machine and user, without a `\` at the end.
class WindowsFolders {
  const WindowsFolders({
    required this.windows,
    required this.containers,
    required this.localData,
    required this.programData,
    required this.shared,
  });

  final String windows;

  /// Those where every app has a folder of its own, such as `C:\Program Files`.
  final List<String> containers;

  /// `AppData\Local`.
  final String localData;

  /// `C:\ProgramData`.
  final String programData;

  /// Those that hold what has nothing to do with each other, such as Downloads.
  final List<String> shared;
}

/// Paths of what is right in a folder. The links are apart, each with where it leads.
typedef Listing = ({List<String> files, List<String> folders, Map<String, String> links});

/// What the rules have to know about files.
abstract interface class Disk {
  bool isFile(String path);
  bool isFolder(String path);

  /// What is right in [folder], nothing if it cannot be read.
  Listing list(String folder);

  /// Where [path] really is, links followed.
  String resolve(String path);

  String? read(String path);

  /// What the program at [path] calls itself.
  String? describe(String path);
}

// Folders within the one of an app. The first are named after a version and change with it.
final _versionFolder = RegExp(
  r'^((app-|v)?\d+(\.\d+)+([-+_]\w[\w.+-]*)?|agent\.\d+|(version-)?[0-9a-f]{16,}|\*)$',
  caseSensitive: false,
);
final _innerFolder = RegExp(
  '^(bin(32|64)?|binaries|win(32|64)|x(64|86)|a(rm|md)64|(32|64)bit|current|'
  r'boot|cmd|launcher|runtime|tools|ui|common7|ide|mtgalauncher|selfserviceplugin)$',
  caseSensitive: false,
);

/// A launcher beside its games, in the folder of their maker.
final _besideGames = RegExp(
  r'\\[^\\]*(riot|battlestate|tarkov)[^\\]*\\(riot client|bsglauncher)$',
  caseSensitive: false,
);

/// What people call a folder with programs of all kinds.
final _collection = RegExp(
  '^(portable ?(apps)?|(my ?)?(apps|games|programs|tools)|program files.*|soft(ware)?|'
  r'util(itie)?s|downloads?|bin)$',
  caseSensitive: false,
);

final _steamGame = RegExp(r'^(.+\\steamapps\\common\\[^\\]+)\\', caseSensitive: false);
final _steamLibrary = RegExp(r'"path"\s+"([^"]+)"');

/// The games in what Riot's client keeps about them, and the one that a shortcut of GOG's starts.
final _riotGame = RegExp(r'"([A-Za-z]:/[^"]+?)/?"\s*:');
final _gogGame = RegExp(r'/path="([^"]+?)\\?"');

/// The arguments of a shortcut for one of these games.
final _startsGame = RegExp('--launch-product=|/path=');

final _uninstaller = RegExp('^unins|uninstall', caseSensitive: false);

/// Sets an app up if the entry says so, and removes it with arguments or under another name.
final _setup = RegExp(r'^(setup|installer)\.exe$');
final _setsUp = RegExp(r'\b(setup|install)', caseSensitive: false);

/// How the `Update.exe` of Squirrel starts an app, whatever version is there.
final _squirrelStart = RegExp(
  r'--processStart(AndWait)?[ =:]+"?([^"]+?\.exe)"?',
  caseSensitive: false,
);

/// The programs in the manifest of a package.
final _registered = RegExp(r'\bExecutable="([^"]+)"');

/// A file with an icon, which shortcuts made by the Windows Installer can have for a program.
final _placeholder = RegExp(r'\\Installer\\\{[0-9A-F-]{36}\}\\', caseSensitive: false);

/// Run what their arguments say, which is not theirs.
const _runtimes = {
  'java.exe',
  'javaw.exe',
  'python.exe',
  'pythonw.exe',
  'node.exe',
  'pwsh.exe',
  'wsl.exe',
  'wslg.exe',
};

/// Belong to an app that is in the list itself.
const _parts = {'private_browsing.exe', 'eaupdater.exe', 'errorreporter.exe'};

/// Tells which programs belong to an app, as a tunnel knows no apps.
///
/// An app is everything in its folder except what belongs to another one of the Start menu. So
/// its helpers and updates are covered, and picking Word does not take Outlook along. A program
/// that was picked by hand is that one file, whatever else is in its folder.
///
/// Picks change nothing about the apps of the Start menu, they only add to the list.
class WindowsApps {
  WindowsApps(
    Iterable<StartMenuEntry> entries, {
    required this.folders,
    required this.disk,
    required String ownProgram,
    Iterable<String> picked = const [],
  }) : _ownProgram = disk.resolve(ownProgram),
       _picked = {for (final id in picked) _key(id): id} {
    for (final app in entries.map(_fromStartMenu).nonNulls) {
      // No rule could tell them apart.
      final same = _apps.where(app.isSameAs).toList();
      _apps
        ..removeWhere(same.contains)
        ..add(same.fold(app, (all, it) => all.and(it)));
    }
  }

  /// In front of the ID of a program that was picked by hand.
  static const _byHandMark = 'file:';

  final WindowsFolders folders;
  final Disk disk;

  /// This app, which is never one to pick.
  final String _ownProgram;

  final Map<String, String> _picked;

  /// Those of the Start menu.
  final _apps = <_App>[];

  /// The apps of the Start menu, or [onlyPicked] ones of them, and what else was picked: programs
  /// picked by hand and apps that lost their entry. A pick keeps the ID it was made with.
  List<InstalledApp> list({bool onlyPicked = false}) => [
    for (final app in _apps)
      if (!onlyPicked || _picked.containsKey(_key(app.id))) _describe(app),
    for (final id in _picked.values)
      if (!_apps.any((app) => _same(app.id, id))) ?_withoutEntry(id),
  ];

  /// The app that the program at [path] belongs to, or the program as an app of its own. Null if
  /// it is none to pick: this app, or the one that Windows runs its services with.
  InstalledApp? pick(String path) {
    if (!_isProgram(path) ||
        _same(path, _ownProgram) ||
        _nameOf(path).toLowerCase() == 'svchost.exe' ||
        _placeholder.hasMatch(path) ||
        !disk.isFile(path)) {
      return null;
    }
    final package = _packageOf(path);
    if (package != null) {
      final app = _apps.where((app) => app.goesBy(package)).firstOrNull;
      return app == null ? null : _describe(app);
    }
    final home = _homeOf(path, listed: false);
    final app =
        _apps.where((app) => app.has(path)).firstOrNull ??
        _apps
            .where((app) => home != null && app.livesIn(home) && _covers(_programs(app), path))
            .singleOrNull;
    return app == null ? _withoutEntry(_asPicked('$_byHandMark${_idOf(path)}')) : _describe(app);
  }

  InstalledApp _describe(_App app) => InstalledApp(
    id: _asPicked(app.id),
    name: app.name,
    programs: _programs(app),
    shellName: app.shellName,
  );

  /// Windows takes paths that differ in capital letters only for the same.
  String _asPicked(String id) => _picked[_key(id)] ?? id;

  _App? _fromStartMenu(StartMenuEntry entry) {
    if (entry.packageFolder case final folder?) {
      return _isBelow(folders.windows, folder) || _isBelow(disk.resolve(folder), _ownProgram)
          ? null
          : _fromPackage(entry, folder);
    }

    final target = entry.target?.replaceAll('"', '');
    if (target == null || !_isProgram(target)) {
      return null;
    }
    // As the entry can start the app itself after an update, that is what it stands for.
    final start = _squirrelStart.firstMatch(entry.arguments ?? '');
    final started = start == null
        ? null
        : _versions('${_folderOf(target)}\\*\\${start[2]}').lastOrNull;
    final arguments = started == null
        ? (entry.arguments ?? '').trim()
        : entry.arguments!.replaceFirst(start![0]!, '').trim();
    final program = started ?? target;
    final file = disk.resolve(program);
    final name = _nameOf(program).toLowerCase();
    if ((_isBelow(folders.windows, file) && name != 'mstsc.exe') ||
        _same(file, _ownProgram) ||
        _uninstaller.hasMatch(name) ||
        // The arguments tell it in every language.
        '${entry.name} $arguments'.toLowerCase().contains('uninstall') ||
        (_setup.hasMatch(name) && (arguments.isNotEmpty || !_setsUp.hasMatch(entry.name))) ||
        _placeholder.hasMatch(program) ||
        name.endsWith('_proxy.exe') ||
        _parts.contains(name) ||
        // The entry of PowerShell itself only says where to start.
        (_runtimes.contains(name) && !const {'', '-WorkingDirectory ~'}.contains(arguments)) ||
        !_isProgram(file) ||
        !disk.isFile(file)) {
      return null;
    }
    return _app(
      // Has the links in the path of the entry, which stay when versions change.
      _idOf(program),
      program,
      _Entry(entry.name, entry.shellName, starts: file, arguments: arguments),
    );
  }

  _App? _fromPackage(StartMenuEntry entry, String folder) {
    final family = _nameOf(entry.shellName).split('!').first;
    final entries = [_Entry(entry.name, entry.shellName, starts: entry.shellName)];
    final programs = _registered.allMatches(disk.read('$folder\\AppxManifest.xml') ?? '');
    // Some are only registered as a package and live in a folder like any other program.
    if (!_isInStoreFolder(folder)) {
      final home = disk.resolve(folder);
      final here = disk.list(home).files.where(_isProgram).toSet();
      final registered = {
        for (final it in programs) ..._versions('$home\\${it[1]}').map(disk.resolve),
      };
      return here.isEmpty
          ? null
          : _App(
              [family],
              entries,
              files: registered.isEmpty ? here : registered,
              homes: {if (!_isShared(home)) home},
            );
    }
    // Web apps have none, they run in the browser.
    return programs.isEmpty
        ? null
        : _App(
            [family],
            entries,
            // Of whatever version, as an update can come any time.
            package: '${folder.substring(0, folder.indexOf('_', _folderOf(folder).length) + 1)}*',
            // What it has downloaded itself, such as a game.
            homes: {disk.resolve('${folders.localData}\\Packages\\$family')},
          );
  }

  _App _app(String id, String program, _Entry entry) {
    final files = {..._files(id), ..._files(_idOf(disk.resolve(program)))};
    final homes = {
      for (final path in [program, ...files]) ?_realHomeOf(path),
      for (final folder in _elsewhere(entry).map(disk.resolve).where(disk.isFolder))
        if (!_isShared(folder)) folder,
    };
    return _App([id], [entry], files: files, homes: homes);
  }

  /// Where else a launcher has something of its own: its games, or what loads them.
  Iterable<String> _elsewhere(_Entry entry) => switch (_nameOf(entry.starts).toLowerCase()) {
    'battle.net launcher.exe' => ['${folders.programData}\\Battle.net\\Agent'],
    'galaxyclient.exe' => [?_gogGame.firstMatch(entry.arguments)?[1]],
    'riotclientservices.exe' =>
      _riotGame
          .allMatches(
            disk.read('${folders.programData}\\Riot Games\\RiotClientInstalls.json') ?? '',
          )
          .map((match) => match[1]!.replaceAll('/', r'\')),
    _ => const [],
  };

  String? _realHomeOf(String program) {
    final home = _homeOf(program, listed: true);
    final folder = home == null ? null : disk.resolve(home);
    return folder != null && _isBelow(folder, disk.resolve(program)) && !_isShared(folder)
        ? folder
        : null;
  }

  /// What was picked with [id] and has no entry with that ID, null if it is not there any more.
  InstalledApp? _withoutEntry(String id) {
    final isByHand = id.startsWith(_byHandMark);
    final files = _files(isByHand ? id.substring(_byHandMark.length) : id);
    final listed = [
      for (final app in _apps)
        if (app.goesBy(id) || files.any(app.has)) app,
    ];
    final insteadOf = {for (final app in listed) _asPicked(app.id)};
    if (listed.isNotEmpty && !isByHand) {
      return InstalledApp(
        id: id,
        name: listed.reduce((all, it) => all.and(it)).name,
        programs: {for (final app in listed) ..._programs(app)}.toList(),
        shellName: listed.first.shellName,
        isOnlyPicked: true,
        insteadOf: insteadOf,
      );
    }
    if (files.isEmpty) {
      return null;
    }
    final program = files.last;
    final name = disk.describe(program) ?? _nameOf(program);
    return InstalledApp(
      id: id,
      name: name,
      programs: isByHand
          ? files.toList()
          : _programs(_app(id, program, _Entry(name, program, starts: program))),
      shellName: program,
      file: isByHand ? _nameOf(program) : null,
      isOnlyPicked: true,
      insteadOf: insteadOf,
    );
  }

  /// Where the program that [id] stands for is now, in every version.
  Set<String> _files(String id) {
    if (!_isProgram(id)) {
      return const {};
    }
    // One beside the versions starts the one of the same name in them.
    final (folder, name) = (_folderOf(id), _nameOf(id));
    final isVersion = const {'*', 'current'}.contains(_nameOf(folder).toLowerCase());
    final root = isVersion ? _folderOf(folder) : folder;
    return {
      if (!_isShared(root))
        for (final it in const ['', r'*\', r'current\']) ..._versions('$root\\$it$name'),
      ..._versions(id),
    }.map(disk.resolve).toSet();
  }

  /// What [id] stands for now: a file, or one of each version that is there.
  List<String> _versions(String id) {
    final star = id.indexOf(r'\*\');
    if (star < 0) {
      return [if (disk.isFile(id)) id];
    }
    final (files: _, :folders, :links) = disk.list(id.substring(0, star));
    return [
      for (final folder in [...folders, ...links.keys])
        if (_versionFolder.hasMatch(_nameOf(folder))) ..._versions(folder + id.substring(star + 2)),
    ];
  }

  List<String> _programs(_App app) {
    final others = _apps.where((it) => it != app).toList();
    final seen = <String>{};
    final rules = {
      ?app.package,
      for (final home in app.homes)
        if (!_isOthers(home, app, others))
          for (final folder in [home, ..._steamLibraries(home)])
            ..._within(folder, app, others, seen),
    };
    return [...rules, ...app.files.where((file) => !_covers(rules, file))];
  }

  /// Whether [home], a game of Riot's client if [app] is that, is left to another app that lives
  /// there: the client knows where all of its games are, and has no shortcut for this one.
  bool _isOthers(String home, _App app, List<_App> others) =>
      app.files.any((it) => _nameOf(it).toLowerCase() == 'riotclientservices.exe') &&
      !app.isIn(home) &&
      others.any((it) => it.livesIn(home)) &&
      !app.entries.any((it) => _key(home).contains(_key(it.name)));

  /// Where Steam, if this is its [home], has games: on other drives too, and in its own folder,
  /// where one can be a link to where it was moved.
  Iterable<String> _steamLibraries(String home) => _steamLibrary
      .allMatches(disk.read('$home\\steamapps\\libraryfolders.vdf') ?? '')
      .map((match) => '${match[1]}\\steamapps\\common'.replaceAll(RegExp(r'\\+'), r'\'))
      .map(disk.resolve)
      .where(disk.isFolder);

  /// All that [app] has in [folder], so without [others], in as few entries as possible.
  List<String> _within(String folder, _App app, List<_App> others, Set<String> seen) {
    if (!seen.add(_key(folder))) {
      return const [];
    }
    final (:files, :folders, :links) = disk.list(folder);
    // A tunnel follows these as well when it is told to take the whole folder.
    final linked = {
      for (final target in links.values)
        if (!_isBelow(folder, target)) target,
    };
    bool isApart(String target) =>
        _isCommon(target) ||
        _isBelow(target, folder) ||
        others.any((it) => it.has(target) || it.livesAround(target));
    final near = [
      for (final it in others)
        if (it.isIn(folder) || linked.any(it.isIn)) it,
    ];
    if (near.isEmpty && !linked.any(isApart)) {
      return ['$folder\\*'];
    }
    linked.removeWhere(isApart);
    return [
      for (final file in _programsAmong([...files, ...linked.where(disk.isFile)]))
        if (!near.any((it) => it.has(file))) file,
      for (final inner in [...folders, ...linked.where(disk.isFolder)])
        if (app.isIn(inner) || !near.any((it) => it.livesIn(inner)))
          ..._within(inner, app, others, seen),
    ];
  }

  /// The folder that is [program]'s alone, null if there is none.
  String? _homeOf(String program, {required bool listed}) {
    final game = _steamGame.firstMatch(program)?[1];
    if (game != null) {
      return game;
    }
    var home = _folderOf(program);
    var hasVersions = false;
    for (var parent = _folderOf(home); !_isShared(parent); parent = _folderOf(home)) {
      final isVersion = _versionFolder.hasMatch(_nameOf(home));
      if (!isVersion && !_innerFolder.hasMatch(_nameOf(home)) && !_besideGames.hasMatch(home)) {
        // The Unreal Engine keeps a game in a folder beside its own.
        if (!disk.isFolder('$home\\Engine') && disk.isFolder('$parent\\Engine')) {
          return parent;
        }
        // What an app has in the folder of a version is a part of it, whatever that is called.
        if (!listed || !_versionFolder.hasMatch(_nameOf(parent)) || _isShared(_folderOf(parent))) {
          break;
        }
      }
      hasVersions |= isVersion;
      home = parent;
    }
    if (_isShared(home)) {
      return null;
    }
    // Elsewhere a folder can hold programs of all kinds, which someone who picks one does not
    // expect to come along.
    final isItsOwn =
        listed ||
        hasVersions ||
        _isInContainer(home) ||
        _isNamedAfter(program, home) ||
        disk.isFolder('$home\\Engine');
    return isItsOwn ? home : null;
  }

  bool _isShared(String folder) =>
      _isCommon(folder) ||
      (_collection.hasMatch(_nameOf(folder)) &&
          _isShared(_folderOf(folder)) &&
          !_isInContainer(folder));

  /// Whether every PC has [folder] for unrelated things, whatever people call others.
  bool _isCommon(String folder) =>
      !folder.contains(r'\') ||
      _isBelow(folders.windows, '$folder\\') ||
      folders.shared.any((it) => _same(it, folder));

  bool _isInContainer(String folder) => folders.containers.any((it) => _isBelow(it, folder));

  /// Stays the same when a new version comes in a new folder.
  String _idOf(String program) {
    var folder = _folderOf(program);
    var id = _nameOf(program);
    // Among unrelated things a folder called like a version is not one of the same app.
    while (!_isShared(folder) && !_isShared(_folderOf(folder))) {
      final name = _nameOf(folder);
      id = '${_versionFolder.hasMatch(name) ? '*' : name}\\$id';
      folder = _folderOf(folder);
    }
    return '$folder\\$id';
  }

  /// The app from the Store that [path] is in.
  String? _packageOf(String path) {
    for (var folder = _folderOf(path); folder.contains(r'\'); folder = _folderOf(folder)) {
      if (_isInStoreFolder(folder)) {
        return _familyOf(_nameOf(folder));
      }
    }
    return null;
  }
}

/// What an entry [starts]: a program, or the app of a package.
class _Entry {
  const _Entry(this.name, this.shellName, {required this.starts, this.arguments = ''});

  final String name;
  final String shellName;
  final String starts;
  final String arguments;

  /// The one without extras names best what it starts.
  bool isPlainerThan(_Entry other) => [
    arguments.length - other.arguments.length,
    name.length - other.name.length,
    name.compareTo(other.name),
    shellName.compareTo(other.shellName),
  ].firstWhere((it) => it != 0, orElse: () => 0).isNegative;
}

/// The entries for one program, in whatever versions, and what is behind them.
class _App {
  _App(this.ids, this.entries, {this.files = const {}, this.homes = const {}, this.package});

  /// That of the plainest entry first, as in [entries].
  final List<String> ids;
  final List<_Entry> entries;

  /// Its program, in every version that is there.
  final Set<String> files;

  /// Where all is its own that belongs to no other app.
  final Set<String> homes;

  /// What stands for every version of an app from the Store.
  final String? package;

  late final _files = {...files.map(_key)};
  late final _homes = {...homes.map(_key)};

  String get id => ids.first;
  String get shellName => entries.first.shellName;

  /// The names of all that it stands for.
  String get name {
    final byProgram = <String, List<_Entry>>{};
    for (final entry in entries) {
      (byProgram[_key(entry.starts)] ??= []).add(entry);
    }
    final own = {
      for (final entries in byProgram.values)
        if (entries.first.arguments.isEmpty)
          entries.first.name
        else
          ...entries.map((it) => it.name),
    };
    // Those of Riot's and GOG's games too, but not of a safe mode or a page in the browser.
    final started = {
      for (final entry in entries)
        if ((entry.arguments.isEmpty || _startsGame.hasMatch(entry.arguments)) &&
            !own.any((it) => _key(entry.name).contains(_key(it))))
          entry.name,
    };
    return [..._byName(own), ..._byName(started)].join(', ');
  }

  static List<String> _byName(Set<String> names) =>
      names.toList()..sort((a, b) => _key(a).compareTo(_key(b)));

  bool goesBy(String id) => ids.any((it) => _same(it, id));
  bool has(String file) => _files.contains(_key(file));
  bool livesIn(String folder) => _homes.contains(_key(folder));
  bool livesAround(String path) => livesIn(path) || homes.any((it) => _isBelow(it, path));

  bool isIn(String folder) {
    final start = _key('$folder\\');
    return _files.any((it) => it.startsWith(start));
  }

  bool isSameAs(_App other) => ids.any(other.goesBy) || files.any(other.has);

  _App and(_App other) {
    final (first, second) = other.entries.first.isPlainerThan(entries.first)
        ? (other, this)
        : (this, other);
    return _App(
      [...first.ids, ...second.ids],
      [...first.entries, ...second.entries],
      files: {...files, ...other.files},
      homes: {...homes, ...other.homes},
      package: package ?? other.package,
    );
  }
}

/// Whether [folder] has the name of the [program] in it, as `Telegram Desktop\Telegram.exe` does.
bool _isNamedAfter(String program, String folder) {
  String plain(String name) => name.toLowerCase().replaceAll(_punctuation, '');
  final file = _nameOf(program);
  final name = plain(file.substring(0, file.length - '.exe'.length));
  return name.length > 2 && plain(_nameOf(folder)).startsWith(name);
}

final _punctuation = RegExp(r'[^\p{L}\p{N}]', unicode: true);

/// Whether the drive with this [target], such as `\Device\HarddiskVolume3`, is there for every
/// user, unlike one that is mapped, `\Device\LanmanRedirector\;Z:…`, or from SUBST, `\??\C:\…`.
bool isDriveForAll(String target) => !target.startsWith(r'\??\') && !target.contains(r'\;');

/// Whether one of [rules] stands for the program at [path].
bool _covers(Iterable<String> rules, String path) => rules.any(
  (rule) => rule.endsWith('*')
      ? _key(path).startsWith(_key(rule.substring(0, rule.length - 1)))
      : _same(rule, path),
);

/// Whether [folder] is one of those that the Store gives to each version of an app.
bool _isInStoreFolder(String folder) =>
    _nameOf(_folderOf(folder)).toLowerCase() == 'windowsapps' && _nameOf(folder).contains('_');

/// A package is called `Name_Version_Architecture_Resource_Publisher`, its family `Name_Publisher`.
String _familyOf(String package) =>
    '${package.substring(0, package.indexOf('_'))}${package.substring(package.lastIndexOf('_'))}';

/// LibreOffice for one runs in the `soffice.bin` that its `soffice.exe` starts.
Iterable<String> _programsAmong(List<String> files) {
  final programs = {...files.where(_isProgram).map(_key)};
  return files.where((file) => programs.contains(_key(file).replaceFirst(_bin, '.exe')));
}

final _bin = RegExp(r'\.bin$');

String _key(String id) => id.toLowerCase();
bool _same(String a, String b) => a.toLowerCase() == b.toLowerCase();
bool _isBelow(String folder, String path) =>
    path.toLowerCase().startsWith('${folder.toLowerCase()}\\');
bool _isProgram(String path) => path.toLowerCase().endsWith('.exe') && path.startsWith(_drive);
final _drive = RegExp(r'[A-Za-z]:\\');

String _folderOf(String path) {
  final end = path.lastIndexOf(r'\');
  return end < 0 ? '' : path.substring(0, end);
}

String _nameOf(String path) => path.substring(path.lastIndexOf(r'\') + 1);
