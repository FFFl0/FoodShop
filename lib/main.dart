import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'data/price_db.dart';
import 'data/settings.dart';
import 'scraping/background.dart';
import 'ui/screens/catalog_screen.dart';
import 'ui/screens/plan_form_screen.dart';
import 'ui/screens/settings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await Settings.load();
  final db = await PriceDb.open();
  try {
    await BackgroundUpdates.init();
    await BackgroundUpdates.schedule(settings);
  } catch (_) {
    // Background updates are unavailable (e.g. in tests) — not critical.
  }
  final state = AppState(settings, db);
  runApp(ChangeNotifierProvider.value(value: state, child: const FoodShopApp()));
  state.init();
}

class FoodShopApp extends StatelessWidget {
  const FoodShopApp({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) => ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32), brightness: b),
          useMaterial3: true,
        );
    return MaterialApp(
      title: 'Корзинка',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [PlanFormScreen(), CatalogScreen(), SettingsScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.shopping_basket_outlined),
              selectedIcon: Icon(Icons.shopping_basket), label: 'Подбор'),
          NavigationDestination(icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront), label: 'Магазины'),
          NavigationDestination(icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings), label: 'Настройки'),
        ],
      ),
    );
  }
}
