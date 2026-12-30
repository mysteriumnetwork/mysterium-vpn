# installed_apps

Lists the launchable apps on an Android device, with their icons, for the split tunneling picker.

```dart
import 'package:installed_apps/installed_apps.dart';

const installedApps = InstalledApps();
final apps = await installedApps.launchable();
final png = await installedApps.icon(apps.first.packageName, size: 96);
```

Android only. An app counts as not installed without a launcher icon or the network permission, and
while it shares its user ID with the system or another app: Android leaves whole user IDs out of a
VPN. On Android 11 and later apps are visible through a `<queries>` element.
