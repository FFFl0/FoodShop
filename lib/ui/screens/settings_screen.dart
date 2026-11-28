import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../data/catalog.dart';
import '../../data/cities.dart';
import '../../data/recipes.dart';
import '../format.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.settings;
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.location_city),
            title: const Text('Город'),
            subtitle: Text(app.city.name),
            onTap: () async {
              final id = await showDialog<String>(
                context: context,
                builder: (_) => SimpleDialog(
                  title: const Text('Город'),
                  children: [
                    for (final c in kCities)
                      SimpleDialogOption(
                        onPressed: () => Navigator.pop(context, c.id),
                        child: Text(c.name,
                            style: c.id == app.city.id
                                ? const TextStyle(fontWeight: FontWeight.bold)
                                : null),
                      ),
                  ],
                ),
              );
              if (id != null && id != app.city.id) {
                await app.setCity(id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Город изменён. Обновите цены на вкладке «Магазины».')));
                }
              }
            },
          ),
          const Divider(),
          SwitchListTile(
            secondary: const Icon(Icons.update),
            title: const Text('Автообновление цен'),
            subtitle: const Text('Приложение само заходит на сайты магазинов в фоне'),
            value: s.autoUpdate,
            onChanged: (v) {
              s.autoUpdate = v;
              app.updateSchedule();
            },
          ),
          ListTile(
            enabled: s.autoUpdate,
            leading: const Icon(Icons.timer_outlined),
            title: const Text('Как часто обновлять'),
            trailing: DropdownButton<int>(
              value: s.intervalDays,
              onChanged: s.autoUpdate
                  ? (v) {
                      if (v == null) return;
                      s.intervalDays = v;
                      app.updateSchedule();
                    }
                  : null,
              items: [
                for (final d in const [1, 2, 3, 5, 7, 14])
                  DropdownMenuItem(value: d, child: Text('раз в $d ${plural(d, 'день', 'дня', 'дней')}')),
              ],
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.wifi),
            title: const Text('Только по Wi‑Fi'),
            value: s.wifiOnly,
            onChanged: s.autoUpdate
                ? (v) {
                    s.wifiOnly = v;
                    app.updateSchedule();
                  }
                : null,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.edit_off_outlined),
            title: const Text('Сбросить цены, введённые вручную'),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Сбросить ручные цены?'),
                  content: const Text('Будут использоваться цены с сайтов или стартовой базы.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Отмена')),
                    FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Сбросить')),
                  ],
                ),
              );
              if (ok == true) await app.resetAllManual();
            },
          ),
          const Divider(),
          AboutListTile(
            icon: const Icon(Icons.info_outline),
            applicationName: 'Корзинка',
            applicationVersion: '1.1.0',
            aboutBoxChildren: [
              Text('В базе ${kProducts.length} продуктов и ${kRecipes.length} рецептов.\n\n'
                  'Цены загружаются с сайтов магазинов «Пятёрочка», «Магнит», «Перекрёсток», '
                  '«Лента» и «Ашан». Если сайт недоступен или изменился, используются последние '
                  'загруженные цены, а если их нет — стартовая база средних цен.'),
            ],
          ),
        ],
      ),
    );
  }
}
