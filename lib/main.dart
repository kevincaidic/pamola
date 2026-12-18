import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_state.dart';
import 'services/local_store.dart';
import 'navigation.dart';
import 'screens/main_screens.dart';
import 'widgets/design.dart';
import 'widgets/floating_assistant.dart';
import 'models/plant.dart';
import 'data/plant_catalog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Palette.ivory,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  try {
    final app = AppState(await LocalStore.open());
    runApp(PalomaApp(app: app));
  } catch (_) {
    runApp(
      MaterialApp(
        theme: palomaTheme(),
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: EmptyState(
                  title: 'A little trouble getting started',
                  message:
                      'PAMOLA could not open its local storage. Please retry.',
                  action: 'Retry',
                  onAction: main,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PalomaApp extends StatefulWidget {
  const PalomaApp({super.key, required this.app, this.recoverPicker = true});
  final AppState app;
  final bool recoverPicker;
  @override
  State<PalomaApp> createState() => _PalomaAppState();
}

class _PalomaAppState extends State<PalomaApp> with WidgetsBindingObserver {
  final navigator = GlobalKey<NavigatorState>();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(widget.app.speech.initialize());
    if (widget.recoverPicker) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _recover());
    }
  }

  Future<void> _recover() async {
    try {
      final picker = widget.app.store.pendingChatPicker;
      final image = await widget.app.media.recoverPickerImage();
      await widget.app.store.setChatPickerContext(null);
      final context = navigator.currentState?.overlay?.context;
      if (image != null && context != null && context.mounted) {
        if (picker == null) {
          await Flows.import(context, widget.app, image, 'gallery');
        } else {
          final plant = PlantCatalog.find(picker['plantId'] as String?);
          final step = plant?.guide?.steps
              .where((step) => step.number == picker['stepNumber'])
              .firstOrNull;
          await Flows.chat(context, widget.app, ChatContext(plant: plant, step: step), initialImage: image);
        }
      }
    } catch (_) {
      final context = navigator.currentState?.overlay?.context;
      if (context != null && context.mounted) {
        await showMessage(
          context,
          'A previous gallery selection could not be recovered. Choose the photograph again.',
        );
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(widget.app.speech.stop());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'PAMOLA',
    debugShowCheckedModeBanner: false,
    navigatorKey: navigator,
    navigatorObservers: [palomaRoutes],
    theme: palomaTheme(),
    home: AnimatedBuilder(
      animation: widget.app,
      builder: (_, _) => widget.app.welcomed
          ? AppShell(app: widget.app)
          : WelcomeScreen(app: widget.app),
    ),
  );
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.app});
  final AppState app;
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return PopScope(
      canPop: app.tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) app.selectTab(0);
      },
      child: Scaffold(
        body: SafeArea(
          child: ContentWidth(
            child: IndexedStack(
              index: app.tab,
              children: [
                HomeScreen(app: app),
                TickerMode(
                  enabled: app.tab == 1,
                  child: LibraryScreen(app: app),
                ),
                HistoryScreen(app: app),
                SettingsScreen(app: app),
              ],
            ),
          ),
        ),
        floatingActionButton:
            app.tab != 1 && MediaQuery.viewInsetsOf(context).bottom == 0
            ? FloatingAssistant(
                onPressed: () => Flows.chat(context, app, const ChatContext()),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: app.tab,
          onDestinationSelected: (index) {
            FocusManager.instance.primaryFocus?.unfocus();
            app.selectTab(index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              label: 'Library',
            ),
            NavigationDestination(icon: Icon(Icons.history), label: 'History'),
            NavigationDestination(icon: Icon(Icons.tune), label: 'Settings'),
          ],
        ),
      ),
    );
  }
}
