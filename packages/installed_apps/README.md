# installed_apps

Lists the launchable apps on an Android device, with their icons, for the split tunneling picker.

```dart
import 'package:installed_apps/installed_apps.dart';

const installedApps = InstalledApps();
final apps = await installedApps.launchable();
final png = await installedApps.icon(apps.first.packageName, size: 96);
```

Android only. An app without a launcher icon, without the network permission or running as the system
counts as not installed. On Android 11 and later apps are visible through a `<queries>` element.
