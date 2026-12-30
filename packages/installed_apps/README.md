# installed_apps

Lists the apps of an Android device or a Windows PC, with their icons, for the split tunneling
picker. On other systems `list`, `programs` and `icon` throw a `MissingPluginException`.
`pickProgram` and `companions` are for Windows only.

```dart
import 'package:installed_apps/installed_apps.dart';

const installedApps = InstalledApps();

final apps = await installedApps.list();
final png = await installedApps.icon(apps.first, size: 96);

// Keep the ID. What a tunnel knows the app by can change, so ask again before every connect.
final programs = await installedApps.programs([apps.first.id]);
```

## Android

An app counts as not installed without a launcher icon or the network permission, and while it
shares its user ID with the system or another app: Android leaves whole user IDs out of a VPN. On
Android 11 and later apps are visible through a `<queries>` element.

The ID is the package name, and so is the only program.

## Windows

The apps are those of the Start menu, without the ones that Windows brings along to manage itself.
Also missing are shortcuts with "uninstall" in their name, and those to something other than the
program of the app, such as a script for `python.exe` or what the Windows Installer makes for some.
`pickProgram` lets the user look for any other `.exe`.

Pass the IDs that were picked so far as `picked`. Those the Start menu has nothing for then come
along with `isOnlyPicked`: programs that were picked by hand, and apps whose entry is gone or starts
them in another way by now. Show such a one as long as it is picked, instead of the apps in its
`insteadOf`, whose program it stands for already.

A tunnel tells programs apart by their files, but an app is seldom one file: browsers and launchers
start helpers, and updates move everything to a new folder. So the programs of an app are the
folder that belongs to it alone, as in `C:\Program Files\Mozilla Firefox\*`. Apps that share a
folder each have all of it but the programs of the others, and in a folder of unrelated things, such
as Downloads, an app is only its own file. Versions side by side are one app with the names of all
of them, whether they are started directly, through a link such as Scoop's `current`, or by the
`Update.exe` of Squirrel. Steam and the client of Riot take their games along, wherever those are,
except one whose folder is that of another app in the list, such as the game by itself or a mod. GOG
GALAXY takes the games it has a shortcut for, and shares them with such an app, as the client of
Riot does with those it has a shortcut for.

A program that was picked by hand is only its own file, in the folder of every version that is
there now. So of two in one folder each can be picked without the other. The other side of it:
a helper that such a program starts has to be picked too.

`pickProgram` returns an app of the list for that app's own program, and for any other only where
the folder tells that it is that app's alone. The rest, such as a helper in its `resources` folder,
get an entry of their own, even though the app covers them.

The limits of this:

- Apps that show web pages with WebView2 use a browser engine that all of them share, and services
  that Windows runs in `svchost.exe` share that one. Neither can be told apart. `companions` has
  what must go along with apps that alone use a VPN: this app and the shared engine.
- What an app keeps far from its own folder is not found, such as the Java that a launcher of
  Minecraft loads or the engine of an Android emulator. It can be picked by hand.
- Linux programs in WSL 2 are no programs of Windows. They have the connection of the apps that are
  not picked, also when the app of their distribution is.
- A new version that comes while a tunnel is up is known from the next connect on, if its folder is
  new and the app shares the one around it with others, or was picked by hand.
- Folders are judged by their names. An app right in `D:\Programme` has all of it, as only English
  names for unrelated things are known, and one in `Windows Kits\8.1` has the other kits too. A
  program picked by hand in `jdk-17` is lost once that is `jdk-21`, which does not look like the
  folder of a version.

The package needs no native code there; it calls Windows through `package:win32`. The rules are in
`lib/src/windows_apps.dart`, which knows nothing of Windows, so its tests run on every system.
