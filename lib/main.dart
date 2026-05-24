import 'package:app_volei/app/routing/app_routes.dart'; // Atualizado
import 'package:app_volei/app/navigation/navigation_screen.dart'; // Atualizado
import 'package:app_volei/features/auth/screens/login_screen.dart'; // Atualizado
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:app_volei/core/config/firebase_options.dart'; // Atualizado
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:app_volei/app/utils/pending_invite.dart'; // Atualizado
import 'package:app_volei/app/theme/app_colors.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Carrega variáveis do arquivo .env
  await dotenv.load(fileName: ".env");
  
  await initializeDateFormatting('pt_BR', null);
  if (kIsWeb) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.web,
    );
  } else {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.android,
    );
  }
  runApp(const InitialLinkHandler());
}

class InitialLinkHandler extends StatefulWidget {
  const InitialLinkHandler({super.key});

  @override
  State<InitialLinkHandler> createState() => _InitialLinkHandlerState();
}

class _InitialLinkHandlerState extends State<InitialLinkHandler> {
  late AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initDeepLinks() async {
    _appLinks = AppLinks();

    final initialUri = await _appLinks.getInitialAppLink();
    if (initialUri != null) {
      PendingInvite.inviteUri = initialUri;
    }

    _linkSubscription = _appLinks.uriLinkStream.listen((uri) {
      PendingInvite.inviteUri = uri;
    });
  }

  @override
  Widget build(BuildContext context) {
    return const MyApp();
  }
}


class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'App Vôlei',
      theme: ThemeData(
        primarySwatch: createMaterialColor(corPrincipal),
        textTheme: GoogleFonts.interTextTheme(
          Theme.of(context).textTheme,
        ),
      ),
      initialRoute: AppRoutes.authWrapper,
      onGenerateRoute: AppRoutes.generateRoute,
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    // Adicionado debugPrint para ver quando este widget é construído
    debugPrint("[AuthWrapper] Build method called.");
    
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        debugPrint("[AuthWrapper] StreamBuilder rebuilding. Connection state: ${snapshot.connectionState}");
        
        if (snapshot.connectionState == ConnectionState.waiting) {
          debugPrint("[AuthWrapper] State: Waiting for auth state...");
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        
        if (snapshot.hasData) {
          debugPrint("[AuthWrapper] State: User is LOGGED IN (uid: ${snapshot.data!.uid}). Building NavigationScreen.");
          // A ValueKey força o Flutter a reconstruir o NavigationScreen do zero
          // sempre que o ID do utilizador muda (o que acontece num novo login),
          // resolvendo o problema da barra de navegação que desaparece.
          return NavigationScreen(key: ValueKey(snapshot.data!.uid));
        }
        
        debugPrint("[AuthWrapper] State: User is LOGGED OUT. Building LoginScreen.");
        return const LoginScreen();
      },
    );
  }
}


MaterialColor createMaterialColor(Color color) {
  List strengths = <double>[.05];
  Map<int, Color> swatch = {};
  final int r = color.red, g = color.green, b = color.blue;

  for (int i = 1; i < 10; i++) {
    strengths.add(0.1 * i);
  }
  for (var strength in strengths) {
    final double ds = 0.5 - strength;
    swatch[(strength * 1000).round()] = Color.fromRGBO(
      r + ((ds < 0 ? r : (255 - r)) * ds).round(),
      g + ((ds < 0 ? g : (255 - g)) * ds).round(),
      b + ((ds < 0 ? b : (255 - b)) * ds).round(),
      1,
    );
  }
  return MaterialColor(color.value, swatch);
}