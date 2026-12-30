// ignore_for_file: implementation_imports
import 'package:flutter_test/flutter_test.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/src/windows_apps.dart';

const _local = r'C:\Users\me\AppData\Local';
const _folders = WindowsFolders(
  windows: r'C:\Windows',
  containers: [r'C:\Program Files', r'C:\Program Files (x86)', _local],
  localData: _local,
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
  _Disk(Iterable<String> files, this.texts, this.descriptions) : files = [...files, ...texts.keys];

  final List<String> files;
  final Map<String, String> texts;
  final Map<String, String> descriptions;

  @override
  bool isFile(String path) => files.any((it) => it.toLowerCase() == path.toLowerCase());

  @override
  bool isFolder(String path) => files.any((it) => it.startsWith('$path\\'));

  @override
  ({List<String> files, List<String> folders}) list(String folder) {
    final inside = [
      for (final file in files)
        if (file.startsWith('$folder\\')) file.substring(folder.length + 1).split(r'\'),
    ];
    Set<String> entries({required bool folders}) => {
      for (final [name, ...rest] in inside)
        if (rest.isNotEmpty == folders) '$folder\\$name',
    };
    return (files: [...entries(folders: false)], folders: [...entries(folders: true)]);
  }

  @override
  String? read(String path) => texts[path];

  @override
  String? describe(String path) => descriptions[path];
}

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
    List<String> picked = const [],
  }) => WindowsApps(
    entries,
    folders: _folders,
    disk: _Disk([...entries.map((it) => it.target).nonNulls, ...files], texts, descriptions),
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
      for (final folder in [r'bin\x64', 'boot', 'cmd', 'Launcher', 'runtime', 'Tools']) {
        final app = create([_shortcut('Tool', 'C:\\Program Files\\Tool\\$folder\\tool.exe')])
            .list();

        expect(app.single.id, 'C:\\Program Files\\Tool\\$folder\\tool.exe');
        expect(app.single.programs, [r'C:\Program Files\Tool\*']);
      }
      final riot = create([_shortcut('Riot Client', r'C:\Riot Games\Riot Client\Services.exe')]);
      expect(riot.list().single.programs, [r'C:\Riot Games\*'], reason: 'its games are beside it');
    });

    test('in a folder called like a part has that one if there is none around it', () {
      for (final folder in [
        r'C:\Program Files\Launcher',
        '$_local\\Programs\\bin',
        r'D:\Games\Tool',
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
          ]),
        ),
        {
          'Portable': {r'C:\Users\me\Downloads\portable.exe'},
          'Small': {'$_local\\Programs\\small.exe'},
          'Root': {r'C:\root.exe'},
          'Messenger': {r'D:\Portable\messenger.exe'},
          'Terminal': {r'D:\Games\Tools\bin\terminal.exe'},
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
      final app = create(
        [_shortcut('Steam', '$steam\\steam.exe')],
        files: [
          r'D:\SteamLibrary\steamapps\common\Shooter\shooter.exe',
          r'E:\steamapps\common\Puzzle\puzzle.exe',
        ],
        texts: {
          '$steam\\steamapps\\libraryfolders.vdf': r'''
"libraryfolders"
{
	"0" { "path"		"C:\\Program Files (x86)\\Steam" }
	"1" { "path"		"D:\\SteamLibrary" }
	"2" { "path"		"E:\\" }
	"3" { "path"		"F:\\Unplugged" }
}
''',
        },
      ).list().single;

      expect(app.programs, [
        '$steam\\*',
        r'D:\SteamLibrary\steamapps\common\*',
        r'E:\steamapps\common\*',
      ]);
    });

    test('made with the Unreal Engine has the folder with the engine', () {
      final app = create(
        [_shortcut('Shooter', r'D:\Games\Shooter\ShooterGame\Binaries\Win64\Shooter.exe')],
        files: [r'D:\Games\Shooter\Engine\Binaries\Win64\CrashReport.exe'],
      ).list().single;
      expect(app.programs, [r'D:\Games\Shooter\*']);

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
        'Mail': {'$office\\MAIL.EXE', '$office\\sync.exe'},
        'WORD.EXE': {'$office\\WORD.EXE', '$office\\sync.exe'},
        'Chat': {'$_local\\Chat\\*'},
      });
      final chat = apps.list().last;
      expect((chat.id, chat.file), ('$_local\\Chat\\*\\chat.exe', null));
      expect(chat.shellName, '$_local\\Chat\\app-1.1.0\\chat.exe');
    });

    test('that was picked while an updater started it stays so when its entry does', () {
      final app = create(
        [_shortcut('Chat', '$_local\\Chat\\app-1.1.0\\chat.exe')],
        files: ['$_local\\Chat\\Update.exe', '$_local\\Chat\\packages\\RELEASES'],
        picked: ['$_local\\Chat\\Update.exe'],
      ).list().single;

      expect((app.id, app.name), ('$_local\\Chat\\Update.exe', 'Chat'));
      expect(app.shellName, r'shell:AppsFolder\Chat');
      expect(app.programs, ['$_local\\Chat\\*']);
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

    test('that was picked stays apart from another one of its folder that was too', () {
      for (final (folder, listed, gone) in [
        (r'C:\Program Files\PuTTY', 'putty.exe', 'psftp.exe'),
        ('$_local\\Chat', 'chat.exe', 'Update.exe'),
      ]) {
        final (first, second) = ('$folder\\$listed', '$folder\\$gone');
        for (final picked in [
          [first, second],
          [second, first],
        ]) {
          final apps = create(
            [_shortcut('First', first)],
            files: [second, '$folder\\packages\\RELEASES'],
            picked: picked,
          );

          final programs = {for (final app in apps.list()) app.id: app.programs};
          expect(programs.keys, unorderedEquals(picked));
          expect(programs[first], allOf(contains(first), isNot(contains(second))));
          expect(programs[second], allOf(contains(second), isNot(contains(first))));
        }
      }
    });

    test('with several shortcuts goes by the plainest', () {
      const program = r'C:\Program Files\Editor\editor.exe';
      final apps = create([
        _shortcut('Editor (Safe Mode)', program, arguments: '-safe'),
        _shortcut('Editor', program),
        _shortcut('Editor for Everybody', '"$program"'),
      ]);

      expect(names(apps), ['Editor']);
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
        _shortcut('Mail in the browser', r'C:\Program Files\Browser\browser_proxy.exe'),
        _shortcut('A script', python, arguments: 'script.py'),
        _shortcut('A page', 'https://example.com'),
        _shortcut('A manual', r'C:\Program Files\Tool\manual.pdf'),
        _shortcut('A folder', null),
        _shortcut(
          'An icon',
          '$_local\\Installer\\{AC76BA86-7AD7-1033-7B44-AC0F074E4100}\\Reader.exe',
        ),
        _package('A web app', 'Web_pub!App', r'C:\Program Files\WindowsApps\Web_1.0_x64__pub'),
        _package('Settings', 'Settings_cw5!App', r'C:\Windows\ImmersiveControlPanel'),
      ],
      texts: {
        r'C:\Program Files\WindowsApps\Web_1.0_x64__pub\AppxManifest.xml': '<Application>',
        r'C:\Windows\ImmersiveControlPanel\AppxManifest.xml': _manifest,
      },
    );
    expect(names(apps), isEmpty);

    final gone = WindowsApps(
      [_shortcut('Gone', r'C:\Program Files\Gone\gone.exe')],
      folders: _folders,
      disk: _Disk(const [], const {}, const {}),
      ownProgram: _own,
    );
    expect(names(gone), isEmpty);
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
    });

    test('is found again after an update', () {
      for (final (folder, file) in [
        ('$_local\\Chat', 'chat.exe'),
        (r'C:\Users\me\scoop\apps\ripgrep', 'rg.exe'),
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

  test('a drive that only this user has is told apart', () {
    expect(isDriveForAll(r'\Device\HarddiskVolume3'), isTrue);
    expect(isDriveForAll(r'\Device\LanmanRedirector\;Z:000000000003e7a1\server\share'), isFalse);
    expect(isDriveForAll(r'\??\C:\Users\me\tools'), isFalse);
  });
}
