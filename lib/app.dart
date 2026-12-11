import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'state/app_state.dart';
import 'screens/home_screen.dart';
import 'screens/sala_attesa_screen.dart';
import 'screens/risultato_screen.dart';
import 'screens/offline_waiting_screen.dart';
import 'package:secret_santa_clafoss/models/stanza_locale.dart';

class SecretSantaApp extends StatelessWidget {
  const SecretSantaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Secret Santa claFoss',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFB71C1C),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF0A0F1A),
        useMaterial3: true,
      ),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [
        Locale('it', 'IT'),
        Locale('en', 'US'),
      ],
      locale: const Locale('it', 'IT'),
      builder: (context, child) {
        return MaterialUiCompatibilityBridge(child: child!);
      },
      home: const _RootRouter(),
    );
  }
}

class _RootRouter extends StatelessWidget {
  const _RootRouter();

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        if (state.stanza == null) {
          return const HomeScreen();
        }
        if (state.stanza!.stato == StatoStanza.sorteggiato && state.stanza!.risultato != null) {
          return const RisultatoScreen();
        }
        if (state.isOffline) {
          return const OfflineWaitingScreen();
        }
        return const SalaAttesaScreen();
      },
    );
  }
}