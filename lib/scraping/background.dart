import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../data/cities.dart';
import '../data/price_db.dart';
import '../data/settings.dart';
import 'price_updater.dart';

const kUpdateTaskName = 'foodshop.price_update';
const _kUniqueName = 'foodshop.periodic_price_update';

/// Background task entry point (runs in a separate isolate).
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, _) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      final settings = await Settings.load();
      if (!settings.autoUpdate) return true;
      final db = await PriceDb.open();
      await PriceUpdater(db).updateAll(cityById(settings.cityId));
      return true;
    } catch (_) {
      return false; // WorkManager will retry later
    }
  });
}

class BackgroundUpdates {
  static Future<void> init() async {
    await Workmanager().initialize(callbackDispatcher);
  }

  /// (Re)registers the periodic task according to the settings.
  static Future<void> schedule(Settings s) async {
    if (!s.autoUpdate) {
      await Workmanager().cancelByUniqueName(_kUniqueName);
      return;
    }
    await Workmanager().registerPeriodicTask(
      _kUniqueName,
      kUpdateTaskName,
      frequency: Duration(days: s.intervalDays),
      initialDelay: const Duration(hours: 1),
      constraints: Constraints(
        networkType: s.wifiOnly ? NetworkType.unmetered : NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
  }

  /// Is the network suitable for an update right now (respecting "Wi‑Fi only")?
  static Future<bool> networkAllowed(Settings s) async {
    final r = await Connectivity().checkConnectivity();
    if (r.contains(ConnectivityResult.none) || r.isEmpty) return false;
    if (!s.wifiOnly) return true;
    return r.contains(ConnectivityResult.wifi) || r.contains(ConnectivityResult.ethernet);
  }
}
