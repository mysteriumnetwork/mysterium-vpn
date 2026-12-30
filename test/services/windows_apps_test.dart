// ignore_for_file: implementation_imports
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/src/windows_apps.dart';

const _local = r'C:\Users\me\AppData\Local';
const _folders = WindowsFolders(
  windows: r'C:\Windows',
  containers: [r'C:\Program Files', r'C:\Program Files (x86)', _local],
  localData: _local,
  programData: r'C:\ProgramData',
  shared: [
    r'C:\Program Files',
    r'C:\Program Files (x86)',
    r'C:\Program Files\Common Files',
    _local,
    '$_local\\Programs',
    r'C:\Users\me',
    r'C:\Users\me\Downloads',
  ],
);

const _own = r'C:\Program Files\WindowsApps\Vpn_1.0.0.0_x64__pub\vpn.exe';
const _calculator = r'C:\Program Files\WindowsApps\Calculator_11.2.0.0_x64__8wek';
const _manifest = '<Application Executable="App.exe">';

class _Disk implements Disk {
  _Disk(Iterable<String> files, this.texts, this.descriptions, this.links) {
    this.files = {...files, ...texts.keys}.map(resolve).toSet();
  }

  late final Set<String> files;
  final Map<String, String> texts;
  final Map<String, String> descriptions;

  /// Where they lead.
  final Map<String, String> links;

  @override
  String resolve(String path) {
    for (final MapEntry(key: link, value: target) in links.entries) {
      if (path == link || path.startsWith('$link\\')) {
        return resolve(target + path.substring(link.length));
      }
    }
    return path;
  }

  @override
  bool isFile(String path) => files.any((it) => it.toLowerCase() == resolve(path).toLowerCase());

  @override
  bool isFolder(String path) => files.any((it) => it.startsWith('${resolve(path)}\\'));

  @override
  Listing list(String folder) {
    final start = '${resolve(folder)}\\';
    final inside = [
      for (final file in files)
        if (file.startsWith(start)) file.substring(start.length).split(r'\'),
    ];
    Set<String> entries({required bool folders}) => {
      for (final [name, ...rest] in inside)
        if (rest.isNotEmpty == folders) '$folder\\$name',
    };
    return (
      files: [...entries(folders: false)],
      folders: [...entries(folders: true)],
      links: {
        for (final link in links.keys)
          if (link.startsWith(start) && !link.substring(start.length).contains(r'\'))
            '$folder\\${link.substring(start.length)}': resolve(link),
      },
    );
  }

  @override
  String? read(String path) => texts[resolve(path)];

  @override
  String? describe(String path) => descriptions[path];
}

/// Whether a tunnel with these [rules] knows the program at [path], as its service reads them.
bool _knows(Disk disk, Iterable<String> rules, String path) => rules.any((rule) {
  if (!rule.endsWith(r'\*')) {
    return disk.resolve(rule) == path;
  }
  final folder = rule.substring(0, rule.length - 2);
  return [
    disk.resolve(folder),
    ...disk.list(folder).links.values,
  ].any((it) => path == it || path.startsWith('$it\\'));
});

StartMenuEntry _shortcut(String name, String? target, {String? arguments}) => StartMenuEntry(
  name: name,
  shellName: 'shell:AppsFolder\\$name',
  target: target,
  arguments: arguments,
);

StartMenuEntry _package(String name, String appId, String folder) =>
    StartMenuEntry(name: name, shellName: 'shell:AppsFolder\\$appId', packageFolder: folder);

void main() {
  /// The targets of [entries] exist; [files] is what else there is on the disk.
  WindowsApps create(
    List<StartMenuEntry> entries, {
    List<String> files = const [],
    Map<String, String> texts = const {},
    Map<String, String> descriptions = const {},
    Map<String, String> links = const {},
    List<String> picked = const [],
  }) => WindowsApps(
    entries,
    folders: _folders,
    disk: _Disk([...entries.map((it) => it.target).nonNulls, ...files], texts, descriptions, links),
    ownProgram: _own,
    picked: picked,
  );

  List<String> names(WindowsApps apps) => [for (final app in apps.list()) app.name];
  Map<String, Set<String>> programs(WindowsApps apps) => {
    for (final app in apps.list()) app.name: app.programs.toSet(),
  };

  group('an app', () {
    test('is its whole folder, so its helpers come along', () {
      final app = create([_shortcut('Firefox', r'C:\Program Files\Firefox\firefox.exe')]).list();

      expect(app.single.id, r'C:\Program Files\Firefox\firefox.exe');
      expect(app.single.programs, [r'C:\Program Files\Firefox\*']);
      expect(app.single.file, isNull);
    });

    test('keeps its ID and its helpers when an update brings a new folder', () {
      InstalledApp version(String folder) =>
          create([_shortcut('Chat', '$_local\\Chat\\$folder\\chat.exe')]).list().single;

      expect(version('app-1.0.9').id, '$_local\\Chat\\*\\chat.exe');
      expect(version('app-1.1.0').id, version('app-1.0.9').id);
      expect(version('app-1.0.9').programs, ['$_local\\Chat\\*']);
      for (final folder in [
        'v2.0',
        'version-0123456789abcdef',
        '0123456789abcdef0123456789ABCDEF',
      ]) {
        expect(version(folder).id, version('app-1.0.9').id, reason: folder);
      }
    });

    test('that is in a folder for a part of it has the one around it', () {
      for (final folder in [
        r'bin\x64',
        'boot',
        'cmd',
        'Launcher',
        'runtime',
        'Tools',
        'ui',
        r'Common7\IDE',
        'MTGALauncher',
        'SelfServicePlugin',
      ]) {
        final app = create([_shortcut('Tool', 'C:\\Program Files\\Tool\\$folder\\tool.exe')])
            .list();

        expect(app.single.id, 'C:\\Program Files\\Tool\\$folder\\tool.exe');
        expect(app.single.programs, [r'C:\Program Files\Tool\*']);
      }
    });

    test('that starts games has those beside it if all is in a folder of their maker', () {
      for (final (folder, home) in const [
        (r'C:\Riot Games\Riot Client', r'C:\Riot Games'),
        (r'C:\Battlestate Games\BsgLauncher', r'C:\Battlestate Games'),
        (r'D:\Escape from Tarkov\BsgLauncher', r'D:\Escape from Tarkov'),
        (r'D:\Spiele\BsgLauncher', r'D:\Spiele\BsgLauncher'),
        (r'D:\Spiele\Riot Client', r'D:\Spiele\Riot Client'),
      ]) {
        final app = create([_shortcut('Launcher', '$folder\\launcher.exe')]).list().single;

        expect(app.programs, ['$home\\*']);
      }
    });

    test('that is in a folder of a version has all versions, whatever that folder is called', () {
      const suite = '$_local\\Vendor\\Suite';
      final apps = create(
        [
          _shortcut('Suite', '$suite\\launch.exe'),
          _shortcut('Settings', '$suite\\12.2.0.1\\suite6\\settings.exe'),
        ],
        files: ['$suite\\12.2.0.1\\suite6\\writer.exe', '$suite\\12.2.0.1\\web\\web.exe'],
      );

      expect(programs(apps), {
        'Suite': {
          '$suite\\launch.exe',
          '$suite\\12.2.0.1\\suite6\\writer.exe',
          '$suite\\12.2.0.1\\web\\*',
        },
        'Settings': {'$suite\\12.2.0.1\\*'},
      });
    });

    test('in a folder called like a part has that one if there is none around it', () {
      for (final folder in [
        r'C:\Program Files\Launcher',
        '$_local\\Programs\\bin',
        r'D:\Games\Tool',
        r'D:\Games\2.0\Tool',
      ]) {
        expect(create([_shortcut('Tool', '$folder\\tool.exe')]).list().single.programs, [
          '$folder\\*',
        ]);
      }
    });

    test('that was installed elsewhere has its folder too', () {
      final app = create([_shortcut('Shooter', r'D:\Games\Shooter\play.exe')]).list();

      expect(app.single.programs, [r'D:\Games\Shooter\*']);
    });

    test('is the program alone in a folder of things that have nothing in common', () {
      expect(
        programs(
          create([
            _shortcut('Portable', r'C:\Users\me\Downloads\portable.exe'),
            _shortcut('Small', '$_local\\Programs\\small.exe'),
            _shortcut('Root', r'C:\root.exe'),
            _shortcut('Messenger', r'D:\Portable\messenger.exe'),
            _shortcut('Terminal', r'D:\Games\Tools\bin\terminal.exe'),
            _shortcut('Loaded', r'D:\Downloads\loaded.exe'),
          ]),
        ),
        {
          'Portable': {r'C:\Users\me\Downloads\portable.exe'},
          'Small': {'$_local\\Programs\\small.exe'},
          'Root': {r'C:\root.exe'},
          'Messenger': {r'D:\Portable\messenger.exe'},
          'Terminal': {r'D:\Games\Tools\bin\terminal.exe'},
          'Loaded': {r'D:\Downloads\loaded.exe'},
        },
      );
    });

    test('leaves out the others in its folder', () {
      const office = r'C:\Program Files\Office\Office16';
      expect(
        programs(
          create(
            [_shortcut('Word', '$office\\WORD.EXE'), _shortcut('Mail', '$office\\MAIL.EXE')],
            files: [
              '$office\\sync.exe',
              '$office\\sync.bin',
              '$office\\data.bin',
              '$office\\word.dll',
              '$office\\addins\\pdf.exe',
            ],
          ),
        ),
        {
          'Word': {
            '$office\\WORD.EXE',
            '$office\\sync.exe',
            '$office\\sync.bin',
            '$office\\addins\\*',
          },
          'Mail': {
            '$office\\MAIL.EXE',
            '$office\\sync.exe',
            '$office\\sync.bin',
            '$office\\addins\\*',
          },
        },
      );
    });

    test('from Steam is apart from Steam', () {
      const steam = r'C:\Program Files (x86)\Steam';
      final apps = create(
        [
          _shortcut('Steam', '$steam\\steam.exe'),
          _shortcut('Game', '$steam\\steamapps\\common\\Game\\bin\\win64\\game.exe'),
        ],
        files: [
          '$steam\\bin\\cef\\helper.exe',
          '$steam\\steamapps\\common\\Game\\crash.exe',
          '$steam\\steamapps\\common\\Other\\other.exe',
        ],
      );

      expect(programs(apps), {
        'Steam': {'$steam\\steam.exe', '$steam\\bin\\*', '$steam\\steamapps\\common\\Other\\*'},
        'Game': {'$steam\\steamapps\\common\\Game\\*'},
      });
    });

    test('Steam has its games on other drives too', () {
      const steam = r'C:\Program Files (x86)\Steam';
      final apps = create(
        [
          _shortcut('Steam', '$steam\\steam.exe'),
          _shortcut('Racer', r'D:\SteamLibrary\steamapps\common\Racer\racer.exe'),
        ],
        files: [
          '$steam\\steamapps\\common\\Chess\\chess.exe',
          r'D:\SteamLibrary\steamapps\common\Shooter\shooter.exe',
          r'E:\steamapps\common\Puzzle\puzzle.exe',
          r'H:\Moved\game.exe',
        ],
        links: {r'D:\SteamLibrary': r'F:\Moved', '$steam\\steamapps\\common\\Game': r'H:\Moved'},
        texts: {
          '$steam\\steamapps\\libraryfolders.vdf': r'''
"libraryfolders"
{
	"0" { "path"		"C:\\Program Files (x86)\\Steam" }
	"1" { "path"		"D:\\SteamLibrary" }
	"2" { "path"		"E:\\" }
	"3" { "path"		"G:\\Unplugged" }
}
''',
        },
      );

      expect(programs(apps), {
        'Steam': {
          '$steam\\*',
          '$steam\\steamapps\\common\\*',
          r'F:\Moved\steamapps\common\Shooter\*',
          r'E:\steamapps\common\*',
        },
        'Racer': {r'F:\Moved\steamapps\common\Racer\*'},
      });
      expect(_knows(apps.disk, apps.list().first.programs, r'H:\Moved\game.exe'), isTrue);
    });

    test('that starts games has them too, wherever they are, and their names', () {
      const riot = r'C:\Riot Games\Riot Client\RiotClientServices.exe';
      const galaxy = r'C:\Program Files (x86)\GOG Galaxy\GalaxyClient.exe';
      final apps = create(
        [
          _shortcut('Tactics', riot, arguments: '--launch-product=tactics --launch-patchline=live'),
          _shortcut('Riot Client', riot),
          _shortcut('Riot Client (Reset)', riot, arguments: '--reset'),
          for (final (name, folder) in [
            ('Chess', r'D:\Games\Chess'),
            ('Bridge', r'C:\Program Files (x86)\GOG Galaxy\Games\Bridge'),
            ('Heroes', r'D:\Games\HoMM'),
            ('Unplugged', r'G:\Unplugged'),
            ('Loose', r'D:\Games'),
          ])
            _shortcut(name, galaxy, arguments: '/command=runGame /gameId=1 /path="$folder"'),
          _shortcut('Older', galaxy, arguments: r'/gameId=1 /command=launch /path="D:\Older"'),
          _shortcut('GOG GALAXY', galaxy),
          _shortcut('Help', galaxy, arguments: '/help'),
          _shortcut('Map Editor', r'D:\Games\HoMM\editor.exe'),
        ],
        files: [
          r'C:\Riot Games\Arena\arena.exe',
          r'E:\Riot Games\Tactics\live\Game\Binaries\Win64\tactics.exe',
          r'D:\Games\Chess\bin\chess.exe',
          r'D:\Games\HoMM\heroes.exe',
          r'D:\Games\Tool\tool.exe',
          r'D:\Older\older.exe',
          r'C:\Program Files (x86)\GOG Galaxy\Games\Bridge\bridge.exe',
        ],
        links: {r'D:\Riot Games': r'E:\Riot Games'},
        texts: {
          r'C:\ProgramData\Riot Games\RiotClientInstalls.json': '''
{
    "associated_client": {
        "C:/Riot Games/Arena/": "C:/Riot Games/Riot Client/RiotClientServices.exe",
        "D:/Riot Games/Tactics/live/": "C:/Riot Games/Riot Client/RiotClientServices.exe"
    },
    "rc_default": "C:/Riot Games/Riot Client/RiotClientServices.exe"
}
''',
        },
      );

      expect(programs(apps), {
        'Riot Client, Tactics': {
          r'C:\Riot Games\*',
          r'C:\Riot Games\Arena\*',
          r'E:\Riot Games\Tactics\live\*',
        },
        'GOG GALAXY, Bridge, Chess, Heroes, Loose, Older, Unplugged': {
          r'C:\Program Files (x86)\GOG Galaxy\*',
          r'C:\Program Files (x86)\GOG Galaxy\Games\Bridge\*',
          r'D:\Games\Chess\*',
          r'D:\Games\HoMM\heroes.exe',
          r'D:\Older\*',
        },
        'Map Editor': {r'D:\Games\HoMM\*'},
      });
      expect(apps.pick(r'D:\Games\Chess\bin\chess.exe')!.name, contains('GOG GALAXY'));
    });

    test('that starts games leaves out one that only an entry of its own starts', () {
      const client = r'C:\Riot Games\Riot Client';
      const legends = r'D:\Riot Games\Legends';
      final entries = [
        _shortcut('Riot Client', '$client\\RiotClientServices.exe'),
        _shortcut('Support Tool', '$client\\support.exe'),
        _shortcut('Legends', '$legends\\LegendsClient.exe'),
      ];
      final both = _shortcut(
        'Legends',
        '$client\\RiotClientServices.exe',
        arguments: '--launch-product=legends',
      );
      WindowsApps appsOf(List<StartMenuEntry> entries) => create(
        entries,
        files: ['$client\\crash.exe', '$legends\\Game\\Legends.exe'],
        texts: {
          r'C:\ProgramData\Riot Games\RiotClientInstalls.json': '"D:/Riot Games/Legends/": ""',
        },
      );

      const rest = {
        'Support Tool': {'$client\\support.exe', '$client\\crash.exe'},
        'Legends': {'$legends\\*'},
      };
      expect(programs(appsOf(entries)), {
        'Riot Client': {'$client\\RiotClientServices.exe', '$client\\crash.exe'},
        ...rest,
      });
      expect(programs(appsOf([...entries, both])), {
        'Riot Client, Legends': {
          '$client\\RiotClientServices.exe',
          '$client\\crash.exe',
          '$legends\\Game\\*',
        },
        ...rest,
      });
    });

    test('that has another program load its games has that one too', () {
      const agent = r'C:\ProgramData\Battle.net\Agent';
      final apps = create(
        [_shortcut('Battle.net', r'D:\Games\Battle.net\Battle.net Launcher.exe')],
        files: ['$agent\\Agent.exe', '$agent\\Agent.9280\\Agent.exe'],
      );

      expect(apps.list().single.programs, [r'D:\Games\Battle.net\*', '$agent\\*']);
      expect(apps.pick('$agent\\Agent.9280\\Agent.exe')!.name, 'Battle.net');
    });

    test('made with the Unreal Engine has the folder with the engine', () {
      for (final home in const [r'D:\Games\Shooter', r'D:\Spiele\1.0.2']) {
        final app = create(
          [_shortcut('Shooter', '$home\\ShooterGame\\Binaries\\Win64\\Shooter.exe')],
          files: ['$home\\Engine\\Binaries\\Win64\\CrashReport.exe'],
        ).list().single;
        expect(app.programs, ['$home\\*']);
      }

      final neighbour = create(
        [_shortcut('Tool', r'C:\Program Files\Tool\tool.exe')],
        files: [r'C:\Program Files\Engine\engine.exe'],
      ).list().single;
      expect(neighbour.programs, [r'C:\Program Files\Tool\*']);
    });

    test('from the Store has the folders of all its versions, and its data', () {
      final app = create(
        [_package('Calculator', 'Calculator_8wek!App', _calculator)],
        texts: {'$_calculator\\AppxManifest.xml': _manifest},
      ).list().single;

      expect(app.id, 'Calculator_8wek');
      expect(app.programs, [
        r'C:\Program Files\WindowsApps\Calculator_*',
        '$_local\\Packages\\Calculator_8wek\\*',
      ]);
    });

    test('that is only registered as a package has its folder', () {
      const folder = r'C:\Program Files (x86)\Microsoft\Copilot';
      final app = create(
        [_package('Copilot', 'Copilot_8wek!App', folder)],
        files: ['$folder\\copilot.exe', '$folder\\1.2.3\\helper.exe'],
      ).list().single;

      expect(app.id, 'Copilot_8wek');
      expect(app.programs, ['$folder\\*']);

      const downloads = r'C:\Users\me\Downloads';
      final loose = create(
        [_package('Loose', 'Loose_pub!App', downloads)],
        files: ['$downloads\\other.exe', '$downloads\\App.exe'],
        texts: {'$downloads\\AppxManifest.xml': _manifest},
      ).list().single;
      expect(loose.programs, ['$downloads\\App.exe']);
    });

    test('that was picked keeps its folder when its entry is gone', () {
      const office = r'C:\Program Files\Office\Office16';
      final apps = create(
        [_shortcut('Mail', '$office\\MAIL.EXE')],
        files: ['$office\\WORD.EXE', '$office\\sync.exe', '$_local\\Chat\\app-1.1.0\\chat.exe'],
        descriptions: {'$_local\\Chat\\app-1.1.0\\chat.exe': 'Chat'},
        picked: [
          '$office\\WORD.EXE',
          '$_local\\Chat\\*\\chat.exe',
          r'C:\Program Files\Gone\gone.exe',
        ],
      );

      expect(programs(apps), {
        'Mail': {'$office\\*'},
        'WORD.EXE': {'$office\\WORD.EXE', '$office\\sync.exe'},
        'Chat': {'$_local\\Chat\\*'},
      });
      expect([for (final app in apps.list()) app.isOnlyPicked], [false, true, true]);
      expect([for (final app in apps.list()) ...app.insteadOf], isEmpty);
      final chat = apps.list().last;
      expect((chat.id, chat.file), ('$_local\\Chat\\*\\chat.exe', null));
      expect(chat.shellName, '$_local\\Chat\\app-1.1.0\\chat.exe');
    });

    test('is the same one when an updater starts it', () {
      const chat = '$_local\\Chat';
      final entries = [
        for (final arguments in [
          '--processStart chat.exe',
          '--processStart "chat.exe" --process-start-args "-tray"',
        ])
          _shortcut('Chat', '$chat\\Update.exe', arguments: arguments),
        _shortcut('Chat', '$chat\\app-1.1.0\\chat.exe'),
      ];
      for (final entry in entries) {
        final app = create(
          [entry],
          files: ['$chat\\Update.exe', '$chat\\app-1.0.9\\chat.exe', '$chat\\app-1.1.0\\chat.exe'],
        ).list().single;

        expect((app.id, app.name), ('$chat\\*\\chat.exe', 'Chat'));
        expect(app.programs, ['$chat\\*']);
      }
      expect(create(entries).list().single.id, '$chat\\*\\chat.exe');
    });

    test('is the same one in a beta version', () {
      const chat = '$_local\\Chat';
      for (final versions in [
        ['1.2.0-beta1'],
        ['1.2.0-beta1', '1.2.0'],
        ['1.2.0'],
      ]) {
        final app = create(
          [_shortcut('Chat', '$chat\\Update.exe', arguments: '--processStart chat.exe')],
          files: [for (final version in versions) '$chat\\app-$version\\chat.exe'],
        ).list().single;

        expect(app.id, '$chat\\*\\chat.exe');
      }
    });

    test('is apart from others that the same updater starts', () {
      const suite = '$_local\\Suite';
      final apps = create(
        [
          for (final name in ['Chat', 'Calls'])
            _shortcut(name, '$suite\\Update.exe', arguments: '--processStart $name.exe'),
        ],
        files: [
          for (final name in ['Chat', 'Calls', 'crash']) ...[
            '$suite\\$name.exe',
            '$suite\\app-1.1.0\\$name.exe',
          ],
        ],
      );

      expect(programs(apps), {
        for (final name in ['Chat', 'Calls'])
          name: {
            for (final program in [name, 'crash']) ...[
              '$suite\\$program.exe',
              '$suite\\app-1.1.0\\$program.exe',
            ],
            '$suite\\Update.exe',
          },
      });
    });

    test('that was picked stays so when something else starts it', () {
      const chat = '$_local\\Chat';
      const versions = '$chat\\*\\chat.exe';
      const starter = '$chat\\chat.exe';
      for (final (picked, id, target) in [
        (versions, starter, starter),
        (starter, versions, '$chat\\app-1.1.0\\chat.exe'),
      ]) {
        final apps = create(
          [_shortcut('Chat', target)],
          files: [starter, '$chat\\app-1.1.0\\chat.exe'],
          picked: [picked],
        ).list();

        expect([for (final app in apps) (app.id, app.name)], [(id, 'Chat'), (picked, 'Chat')]);
        expect(apps.last.insteadOf, {id});
        expect(apps.last.programs, apps.first.programs);
      }
    });

    test('that was picked stays so when one folder takes the place of its versions', () {
      const chat = '$_local\\Chat';
      const picked = '$chat\\*\\chat.exe';
      const id = '$chat\\current\\chat.exe';
      for (final starters in [
        const <String>[],
        ['$chat\\chat.exe'],
      ]) {
        final apps = create([_shortcut('Chat', id)], files: starters, picked: [picked]).list();

        expect([for (final app in apps) app.id], [id, picked]);
        expect(apps.last.insteadOf, {id});
        expect(apps.last.programs, ['$chat\\*']);
      }
    });

    test('is not picked by one of its folder that has no entry any more', () {
      const folder = r'C:\Program Files\PuTTY';
      const listed = '$folder\\putty.exe';
      for (final (gone, other) in [
        ('$folder\\psftp.exe', '$folder\\packages\\RELEASES'),
        ('$folder\\Update.exe', '$folder\\putty.chm'),
      ]) {
        Map<String, List<String>> after(List<String> files) => {
          for (final app in create(
            [_shortcut('PuTTY', listed)],
            files: files,
            picked: [gone],
          ).list())
            app.id: app.programs,
        };

        expect(after([other]).keys, [listed]);
        final programs = after([gone, other]);
        expect(programs.keys, [listed, gone]);
        expect(programs[gone], isNot(contains(listed)));
        expect(programs[listed], isNot(contains(gone)));
      }
    });

    test('stands for the same whatever was picked', () {
      const folder = r'C:\Program Files\PuTTY';
      List<List<String>> listed(List<String> picked) => [
        for (final app in create(
          [_shortcut('PuTTY', '$folder\\putty.exe'), _shortcut('Pageant', '$folder\\pageant.exe')],
          files: ['$folder\\psftp.exe', '$folder\\plink.exe'],
          picked: picked,
        ).list())
          if (!app.isOnlyPicked) app.programs,
      ];

      expect(
        listed(['$folder\\pageant.exe', '$folder\\psftp.exe', 'file:$folder\\plink.exe']),
        listed(const []),
      );
    });

    test('that was picked can be asked for without the others', () {
      final picked = [r'C:\Program Files\Editor\EDITOR.EXE', r'file:D:\Tools\tool.exe'];
      final apps = create(
        [
          _shortcut('Editor', r'C:\Program Files\Editor\editor.exe'),
          _shortcut('Chat', '$_local\\Chat\\chat.exe'),
        ],
        files: [r'D:\Tools\tool.exe'],
        picked: picked,
      ).list(onlyPicked: true);

      expect([for (final app in apps) app.id], picked);
      expect(apps.first.programs, [r'C:\Program Files\Editor\*']);
    });

    test('that starts through a link is told apart from the others behind it', () {
      const putty = r'C:\Users\me\scoop\apps\putty';
      final apps = create(
        [
          _shortcut('PuTTY', '$putty\\current\\putty.exe'),
          _shortcut('PSFTP', '$putty\\current\\psftp.exe'),
          _shortcut('PSFTP of this version', '$putty\\0.85\\psftp.exe'),
        ],
        files: ['$putty\\0.85\\plink.exe'],
        links: {'$putty\\current': '$putty\\0.85'},
      );

      expect(programs(apps), {
        'PuTTY': {'$putty\\0.85\\putty.exe', '$putty\\0.85\\plink.exe'},
        'PSFTP': {'$putty\\0.85\\psftp.exe', '$putty\\0.85\\plink.exe'},
      });
      expect(apps.list().first.id, '$putty\\current\\putty.exe', reason: 'stays with an update');
      expect(apps.pick('$putty\\0.85\\psftp.exe')!.name, 'PSFTP');
    });

    test('has what the links in its folder lead to if that is its own', () {
      const steam = r'C:\Program Files (x86)\Steam';
      const suite = r'C:\Program Files\Vendor\Suite';
      const other = r'C:\Program Files\Other';
      final apps = create(
        [
          _shortcut('Steam', '$steam\\steam.exe'),
          _shortcut('Game', '$steam\\steamapps\\common\\Game\\game.exe'),
          _shortcut('Suite', '$suite\\suite.exe'),
          _shortcut('Part', '$suite\\part\\current\\part.exe'),
          _shortcut('Other', '$other\\other.exe'),
        ],
        files: [
          r'D:\Moved\steamapps\common\More\more.exe',
          r'C:\Program Files\Vendor\update.exe',
          '$suite\\extra\\extra.exe',
          '$other\\plugins\\plugin.exe',
          r'E:\Tools\suite\helper.exe',
        ],
        links: {
          '$steam\\steamapps': r'D:\Moved\steamapps',
          '$suite\\part\\current': '$suite\\part\\1.0.0',
          '$suite\\back': suite,
          '$suite\\up': r'C:\Program Files\Vendor',
          '$suite\\neighbour': '$other\\plugins',
          '$suite\\extra\\neighbour': other,
          '$suite\\tools': r'E:\Tools\suite',
        },
      );

      expect(programs(apps), {
        'Steam': {'$steam\\steam.exe', r'D:\Moved\steamapps\common\More\*'},
        'Game': {r'D:\Moved\steamapps\common\Game\*'},
        'Suite': {'$suite\\suite.exe', '$suite\\extra\\extra.exe', r'E:\Tools\suite\*'},
        'Part': {'$suite\\part\\*'},
        'Other': {'$other\\*'},
      });
    });

    test('has nothing of a folder for all kinds of things, though a link leads there', () {
      final app = create(
        [_shortcut('Suite', r'C:\Program Files\Suite\suite.exe')],
        files: [r'C:\Program Files\Suite\helper.exe', r'C:\Users\me\Downloads\other.exe'],
        links: {r'C:\Program Files\Suite\downloads': r'C:\Users\me\Downloads'},
      ).list().single;

      expect(app.programs, [
        r'C:\Program Files\Suite\suite.exe',
        r'C:\Program Files\Suite\helper.exe',
      ]);
    });

    test('that was moved has its folder at the new place', () {
      const games = r'C:\Program Files (x86)\Steam\steamapps\common';
      final app = create(
        [_shortcut('Shooter', '$games\\Shooter\\game\\bin\\win64\\shooter.exe')],
        files: [r'D:\Games\Shooter\crash.exe'],
        links: {games: r'D:\Games'},
      ).list().single;

      expect(app.programs, contains(r'D:\Games\Shooter\*'));
    });

    test('leaves out the others in every version, and has the names of all of them', () {
      const kicad = r'C:\Program Files\KiCad';
      final apps = create([
        for (final version in ['8.0', '9.0'])
          for (final (name, file) in [('KiCad', 'kicad'), ('PCB Editor', 'pcbnew')])
            _shortcut('$name $version', '$kicad\\$version\\bin\\$file.exe'),
      ]);

      expect(programs(apps), {
        'KiCad 8.0, KiCad 9.0': {'$kicad\\8.0\\bin\\kicad.exe', '$kicad\\9.0\\bin\\kicad.exe'},
        'PCB Editor 8.0, PCB Editor 9.0': {
          '$kicad\\8.0\\bin\\pcbnew.exe',
          '$kicad\\9.0\\bin\\pcbnew.exe',
        },
      });
      for (final version in ['8.0', '9.0']) {
        expect(
          apps.pick('$kicad\\$version\\bin\\pcbnew.exe')!.name,
          'PCB Editor 8.0, PCB Editor 9.0',
        );
      }
    });

    test('and a package leave each other alone', () {
      const suite = r'C:\Program Files\Suite';
      const launcher = r'C:\Program Files\WindowsApps\Launcher_1.0.0.0_x64__pub';
      const data = '$_local\\Packages\\Launcher_pub\\LocalCache';
      final apps = create(
        [
          _shortcut('Suite', '$suite\\suite.exe'),
          _package('Part', 'Part_pub!App', '$suite\\bin'),
          _package('Launcher', 'Launcher_pub!App', launcher),
          _shortcut('Game', '$data\\Game\\game.exe'),
        ],
        files: ['$suite\\bin\\part.exe', '$suite\\bin\\x64\\helper.exe', '$data\\update.exe'],
        texts: {'$launcher\\AppxManifest.xml': _manifest},
      );

      expect(programs(apps), {
        'Suite': {'$suite\\suite.exe'},
        'Part': {'$suite\\bin\\*'},
        'Launcher': {r'C:\Program Files\WindowsApps\Launcher_*', '$data\\update.exe'},
        'Game': {'$data\\Game\\*'},
      });
      expect(apps.pick('$suite\\bin\\part.exe')!.name, 'Part');
      expect(apps.pick('$suite\\bin\\x64\\helper.exe')!.file, 'helper.exe');
    });

    test('has the helpers beside its program, though all of that folder is another one', () {
      const part = r'C:\Program Files\Suite\1.0\part';
      final apps = create(
        [_shortcut('One', '$part\\one.exe'), _package('Two', 'Two_pub!App', part)],
        files: ['$part\\two.exe', '$part\\helper.exe'],
        texts: {'$part\\AppxManifest.xml': '<Application Executable="two.exe">'},
      );

      expect(programs(apps), {
        'One': {'$part\\one.exe', '$part\\helper.exe'},
        'Two': {'$part\\two.exe', '$part\\helper.exe'},
      });
    });

    test('with a shortcut and a package, or a package with several entries, is one', () {
      const office = r'C:\Program Files\WindowsApps\Office_1.0.0.0_x64__pub';
      final apps = create(
        [
          _shortcut('Notes', r'C:\Program Files\Notes\App.exe'),
          _shortcut('Viewer', r'C:\Program Files\Notes\viewer.exe'),
          _package('Notes', 'Notes_pub!App', r'C:\Program Files\Notes'),
          _shortcut('Chat', r'C:\Program Files\Chat\1.0.0\chat.exe'),
          _package('Chat', 'Chat_pub!App', r'C:\Program Files\Chat'),
          for (final name in ['Mail', 'Calendar']) _package(name, 'Office_pub!$name', office),
        ],
        files: [r'C:\Program Files\Chat\starter.exe'],
        links: {r'C:\Program Files\Chat\current': r'C:\Program Files\Chat\1.0.0'},
        texts: {
          r'C:\Program Files\Notes\AppxManifest.xml': _manifest,
          r'C:\Program Files\Chat\AppxManifest.xml': r'<Application Executable="current\chat.exe">',
          '$office\\AppxManifest.xml': _manifest,
        },
      );

      expect(programs(apps), {
        'Notes': {r'C:\Program Files\Notes\App.exe'},
        'Viewer': {r'C:\Program Files\Notes\viewer.exe'},
        'Chat': {r'C:\Program Files\Chat\*'},
        'Calendar, Mail': {
          r'C:\Program Files\WindowsApps\Office_*',
          '$_local\\Packages\\Office_pub\\*',
        },
      });
      expect(apps.list(), hasLength(4));
    });

    test('with several shortcuts goes by the plainest, and by others for the same', () {
      const program = r'C:\Program Files\Editor\editor.exe';
      final entries = [
        _shortcut('Editor (Safe Mode)', program, arguments: '-safe'),
        _shortcut('Repair', program, arguments: '-repair'),
        _shortcut('Editor', program),
        _shortcut('Editor for Everybody', '"$program"'),
      ];

      expect(names(create(entries)), ['Editor']);
      expect(names(create([...entries, _shortcut('Notepad', program)])), ['Editor, Notepad']);
    });
  });

  test('the list has nothing that is no app to pick', () {
    const python = r'C:\Python\python.exe';
    final apps = create(
      [
        _shortcut('This app', _own),
        _shortcut('Registry Editor', r'C:\Windows\regedit.exe'),
        _shortcut('Uninstall Editor', r'C:\Program Files\Editor\unins000.exe'),
        _shortcut('Uninstall Tool', r'C:\Program Files\Tool\tool.exe'),
        _shortcut(
          'Tool deinstallieren',
          r'C:\Program Files\Tool\tool.exe',
          arguments: '--Uninstall',
        ),
        _shortcut('Tool entfernen', r'C:\Program Files\Tool\Setup.exe', arguments: '/remove'),
        _shortcut('Remove', r'C:\Program Files\Tool\installer\installer.exe'),
        _shortcut('Mail in the browser', r'C:\Program Files\Browser\browser_proxy.exe'),
        _shortcut('Private window', r'C:\Program Files\Browser\private_browsing.exe'),
        _shortcut('EA Updater', r'C:\Program Files\EA\EAUpdater.exe'),
        _shortcut('EA Error Reporter', r'C:\Program Files\EA\ErrorReporter.exe'),
        _shortcut('A script', python, arguments: 'script.py'),
        _shortcut('Linux', r'C:\Program Files\WSL\wsl.exe', arguments: '--cd ~'),
        _shortcut(
          'A program in Linux',
          r'C:\Program Files\WSL\wslg.exe',
          arguments: '-d Linux -- /usr/bin/editor',
        ),
        _shortcut(
          'Another one',
          r'C:\Program Files\PowerShell\7\pwsh.exe',
          arguments: '-WorkingDirectory ~ -File backup.ps1',
        ),
        _shortcut('A page', 'https://example.com'),
        _shortcut('A manual', r'C:\Program Files\Tool\manual.pdf'),
        _shortcut('A folder', null),
        _shortcut(
          'An icon',
          '$_local\\Installer\\{AC76BA86-7AD7-1033-7B44-AC0F074E4100}\\Reader.exe',
        ),
        _package('A web app', 'Web_pub!App', r'C:\Program Files\WindowsApps\Web_1.0_x64__pub'),
        _package('Settings', 'Settings_cw5!App', r'C:\Windows\ImmersiveControlPanel'),
        _package('This one', 'Vpn_pub!App', r'C:\Program Files\WindowsApps\Vpn_1.0.0.0_x64__pub'),
      ],
      links: {r'C:\Program Files\WindowsApps': r'D:\WindowsApps'},
      texts: {
        r'D:\WindowsApps\Vpn_1.0.0.0_x64__pub\AppxManifest.xml': _manifest,
        r'D:\WindowsApps\Web_1.0_x64__pub\AppxManifest.xml': '<Application>',
        r'C:\Windows\ImmersiveControlPanel\AppxManifest.xml': _manifest,
      },
    );
    expect(names(apps), isEmpty);

    final gone = WindowsApps(
      [_shortcut('Gone', r'C:\Program Files\Gone\gone.exe')],
      folders: _folders,
      disk: _Disk(const [], const {}, const {}, const {}),
      ownProgram: _own,
    );
    expect(names(gone), isEmpty);
  });

  test('the list has PowerShell and what sets up apps', () {
    const pwsh = r'C:\Program Files\PowerShell\7\pwsh.exe';
    final apps = create([
      _shortcut('PowerShell', pwsh, arguments: '-WorkingDirectory ~'),
      _shortcut('Studio Installer', r'C:\Program Files (x86)\Studio\Installer\setup.exe'),
    ]);
    expect(names(apps), ['PowerShell', 'Studio Installer']);
  });

  test('of what comes with Windows there is Remote Desktop, by itself', () {
    expect(programs(create([_shortcut('Remote Desktop', r'C:\Windows\System32\mstsc.exe')])), {
      'Remote Desktop': {r'C:\Windows\System32\mstsc.exe'},
    });
  });

  group('a program picked by hand', () {
    const tool = r'D:\Tools\tool.exe';
    const id = 'file:$tool';

    test('is in the list while it is picked and there', () {
      final app = create(
        const [],
        files: [tool],
        descriptions: {tool: 'The Tool'},
        picked: [id, r'file:D:\Tools\gone.exe'],
      ).list().single;

      expect((app.id, app.name, app.file), (id, 'The Tool', 'tool.exe'));
      expect(app.shellName, tool);
      expect(app.programs, [tool]);
      expect(names(create(const [], files: [tool])), isEmpty);
    });

    test('goes by its file name if it has no other', () {
      expect(names(create(const [], files: [tool], picked: [id])), ['tool.exe']);
    });

    test('is that file only, also where the folder is its own', () {
      for (final path in [
        tool,
        r'C:\Program Files\Tool\tool.exe',
        r'D:\PortableApps\FirefoxPortable\FirefoxPortable.exe',
        r'D:\Telegram Desktop\Telegram.exe',
      ]) {
        final app = create(const [], files: [path]).pick(path)!;
        expect(app.id, 'file:$path');
        expect(app.programs, [path]);
      }
    });

    test('leaves another one of its folder alone', () {
      for (final folder in [r'C:\Program Files\Tools', r'D:\First', _local]) {
        final (first, second) = ('$folder\\first.exe', '$folder\\second.exe');
        final apps = create(
          const [],
          files: [first, second],
          picked: ['file:$first', 'file:$second'],
        );

        expect(programs(apps), {
          'first.exe': {first},
          'second.exe': {second},
        });
      }
    });

    test('is still that file only when it comes into the Start menu', () {
      final apps = create(
        [_shortcut('First', r'D:\Stuff\first.exe')],
        files: [r'D:\Stuff\second.exe'],
        picked: [r'file:D:\Stuff\first.exe'],
      );

      expect(programs(apps), {
        'First': {r'D:\Stuff\*'},
        'first.exe': {r'D:\Stuff\first.exe'},
      });
      expect(
        [for (final app in apps.list()) (app.id, app.file)],
        [(r'D:\Stuff\first.exe', null), (r'file:D:\Stuff\first.exe', 'first.exe')],
      );
      expect(apps.list().last.insteadOf, {r'D:\Stuff\first.exe'});
    });

    test('beside the version that is there now has the one of the same name in it', () {
      const starter = r'D:\Stuff\Chat\chat.exe';
      const program = r'D:\Stuff\Chat\current\chat.exe';
      final apps = create(const [], files: [starter, program, r'D:\Stuff\Chat\current\crash.exe']);

      expect(apps.pick(starter)!.programs, [starter, program]);
    });

    test('is found again after an update', () {
      for (final (folder, file) in [
        ('$_local\\Chat', 'chat.exe'),
        ('$_local\\Chat', r'resources\app\git\cmd\git.exe'),
        (r'C:\Users\me\scoop\apps\ripgrep', 'rg.exe'),
        (r'C:\Users\me\scoop\apps\git', r'mingw64\bin\git.exe'),
      ]) {
        final old = '$folder\\1.0.9\\$file';
        final id = create(const [], files: [old]).pick(old)!.id;
        expect(id, 'file:$folder\\*\\$file');

        final updated = '$folder\\1.1.0\\$file';
        final app = create(const [], files: [updated], picked: [id]).list().single;
        expect((app.id, app.shellName), (id, updated));
        expect(app.programs, [updated]);

        final both = create(const [], files: [old, updated], picked: [id]).list().single;
        expect(both.programs, [old, updated], reason: 'the old one can still run');

        final moved = create(
          const [],
          files: ['D:\\Moved\\$file'],
          links: {'$folder\\1.1.0': r'D:\Moved'},
          picked: [id],
        ).list().single;
        expect(moved.programs, ['D:\\Moved\\$file']);
      }
    });

    test('is the app of the list that it belongs to', () {
      final apps = create(
        [
          _shortcut('Firefox', r'C:\Program Files\Firefox\firefox.exe'),
          _package('Calculator', 'Calculator_8wek!App', _calculator),
        ],
        files: [r'C:\Program Files\Firefox\updater.exe', '$_calculator\\App.exe'],
        texts: {'$_calculator\\AppxManifest.xml': _manifest},
      );

      for (final path in ['firefox', 'updater', 'FIREFOX']) {
        expect(apps.pick('C:\\Program Files\\Firefox\\$path.exe')!.name, 'Firefox');
      }
      expect(apps.pick('$_calculator\\App.exe')!.id, 'Calculator_8wek');
    });

    test('in a part of an app is one more, in the folder of a version as well', () {
      for (final folder in ['$_local\\Programs\\Chat', '$_local\\Chat\\app-1.0.1']) {
        final apps = create(
          [_shortcut('Chat', '$folder\\chat.exe')],
          files: ['$folder\\crash.exe', '$folder\\resources\\tool.exe'],
        );

        expect(apps.pick('$folder\\crash.exe')!.name, 'Chat');
        expect(apps.pick('$folder\\resources\\tool.exe')!.file, 'tool.exe');
      }
    });

    test('elsewhere belongs to an app only if the folder is named after it', () {
      const game = r'D:\Games\Shooter';
      final apps = create(
        [_shortcut('Shooter', '$game\\Launcher.exe')],
        files: ['$game\\Shooter.exe', '$game\\server.exe'],
      );

      expect(apps.pick('$game\\Shooter.exe')!.name, 'Shooter');
      expect(apps.pick('$game\\server.exe')!.programs, ['$game\\server.exe']);
    });

    test('of a folder with several apps is one more', () {
      const office = r'C:\Program Files\Office\Office16';
      final apps = create(
        [_shortcut('Word', '$office\\WORD.EXE'), _shortcut('Mail', '$office\\MAIL.EXE')],
        files: ['$office\\sync.exe'],
      );

      expect(apps.pick('$office\\WORD.EXE')!.name, 'Word');
      expect(apps.pick('$office\\sync.exe')!.programs, ['$office\\sync.exe']);
    });

    test('cannot be this app, one for the services of Windows, or no program', () {
      const service = r'C:\Windows\System32\svchost.exe';
      const icon = '$_local\\Installer\\{AC76BA86-7AD7-1033-7B44-AC0F074E4100}\\_SC_Reader.exe';
      const text = r'D:\Tools\readme.txt';
      const share = r'\\server\share\tool.exe';
      final apps = create(const [], files: [_own, service, icon, text, share]);

      for (final path in [_own, service, icon, text, share, r'D:\Tools\gone.exe']) {
        expect(apps.pick(path), isNull, reason: path);
      }
    });

    test('keeps the ID it was picked with, however Windows spells the path now', () {
      final apps = create(
        [_shortcut('Editor', r'C:\Program Files\Editor\Editor.exe')],
        files: [tool],
        picked: [r'c:\program files\editor\EDITOR.EXE', r'file:d:\tools\TOOL.exe'],
      );

      expect(
        [for (final app in apps.list()) app.id],
        [r'c:\program files\editor\EDITOR.EXE', r'file:d:\tools\TOOL.exe'],
      );
      expect(apps.pick(tool)!.id, r'file:d:\tools\TOOL.exe');
    });
  });

  // What the page promises, on made-up PCs whose Start menu changes after the user picked.
  test('a tunnel knows the programs of the ticked rows and of no others', () {
    for (var seed = 0; seed < 400; seed++) {
      final random = Random(seed);
      List<T> some<T>(Iterable<T> of) => of.where((_) => random.nextBool()).toList();

      final files = <String>{};
      final links = <String, String>{};
      final starts = <String, Set<String>>{};
      for (final home in some([
        r'C:\Program Files\Suite',
        r'C:\Program Files\Suite\Extra',
        '$_local\\Chat',
        r'C:\Users\me\scoop\apps\tool',
        r'D:\Stuff',
      ])) {
        final versions = some([r'\1.0.0', r'\app-2.0.0', r'\v3.1']);
        final hasLink = versions.isNotEmpty && random.nextBool();
        if (versions.isEmpty && random.nextBool()) {
          versions.add(r'\current');
        }
        if (hasLink) {
          links['$home\\current'] = home + versions.last;
        }
        final inner = ['', r'\bin', r'\resources\app'][random.nextInt(3)];
        for (final name in ['one', 'two', 'three']) {
          final programs = {
            for (final version in versions.isEmpty ? [''] : versions)
              '$home$version$inner\\$name.exe',
            // Starts the one in the newest version.
            if (inner.isEmpty && random.nextBool()) '$home\\$name.exe',
          };
          files.addAll(programs);
          starts['$name in $home'] = {...programs, if (hasLink) '$home\\current$inner\\$name.exe'};
        }
      }
      final disk = _Disk(files, const {}, const {}, links);
      WindowsApps apps(List<StartMenuEntry> menu, [Set<String> picked = const {}]) =>
          WindowsApps(menu, folders: _folders, disk: disk, ownProgram: _own, picked: picked);
      List<StartMenuEntry> menu() => [
        for (final name in some(starts.keys))
          for (final program in some(starts[name]!)) _shortcut(name, program),
      ];

      final before = apps(menu());
      final picked = {
        for (final app in some(before.list())) app.id,
        for (final file in files)
          if (random.nextInt(8) == 0) before.pick(file)!.id,
      };
      final now = menu();
      final list = apps(now, picked).list();
      final ticked = list.where((it) => picked.contains(it.id)).toList();
      final rules = {for (final app in ticked) ...app.programs};
      final standIns = {for (final app in ticked) ...app.insteadOf};
      for (final entry in now) {
        final row = list.singleWhere((it) => !it.isOnlyPicked && it.name == entry.name);
        expect(
          _knows(disk, rules, disk.resolve(entry.target!)),
          picked.contains(row.id) || standIns.contains(row.id),
          reason: 'seed $seed: ${entry.target} with $picked',
        );
      }
    }
  });

  test('a drive that only this user has is told apart', () {
    expect(isDriveForAll(r'\Device\HarddiskVolume3'), isTrue);
    expect(isDriveForAll(r'\Device\LanmanRedirector\;Z:000000000003e7a1\server\share'), isFalse);
    expect(isDriveForAll(r'\??\C:\Users\me\tools'), isFalse);
  });
}
