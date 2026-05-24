import 'package:app_volei/features/events/screens/all_events_screen.dart';
import 'package:app_volei/features/events/screens/calendar_screen.dart';
import 'package:app_volei/features/groups/screens/group_screen.dart';
import 'package:app_volei/features/profile/screens/profile_screen.dart';
import 'package:app_volei/core/services/user_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:app_volei/app/theme/app_colors.dart';

class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  int _selectedIndex = 0;
  final UserService _userService = UserService();

  static final List<Widget> _widgetOptions = <Widget>[
    const GroupScreen(),
    const CalendarScreen(),
    const AllEventsScreen(),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    debugPrint("[NavigationScreen] initState EXECUTADO - Iniciando _initFCM...");
    _initFCM();
  }

  // --- INÍCIO DA LÓGICA DE NOTIFICAÇÕES ---
  Future<void> _initFCM() async {
    debugPrint("[NavigationScreen] _initFCM: Inicializando notificações...");
    final messaging = FirebaseMessaging.instance;

    // 1. Permissões no Android 13+ e iOS
    if (!kIsWeb) {
      PermissionStatus status = await Permission.notification.status;
      debugPrint("Status da permissão de notificação: $status");

      if (status.isDenied) {
        debugPrint("Solicitando permissão de notificação...");
        status = await Permission.notification.request();
        debugPrint("Novo status: $status");
      }

      if (status.isPermanentlyDenied) {
        debugPrint("Permissão permanentemente negada, notifique o usuário.");
      }
    }

    await messaging.requestPermission(alert: true, badge: true, sound: true);

    // 2. Obter Token FCM
    final String? token = await messaging.getToken();
    if (token != null) {
      debugPrint("Token FCM do Dispositivo: $token");
      try {
        await _userService.saveUserFCMToken(token);
        debugPrint("Token FCM salvo com sucesso no Firestore!");
      } catch (e) {
        debugPrint("Erro ao salvar token FCM: $e");
      }
    } else {
      debugPrint("Token FCM não pôde ser obtido.");
    }

    // 3. Notificação recebida com o app aberto
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Mensagem recebida (app aberto): ${message.notification?.title}');
      if (message.notification != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message.notification!.title ?? 'Nova Notificação'),
            backgroundColor: corPrincipal,
          ),
        );
      }
    });

    // 4. Clique na notificação (app background)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('Notificação clicada (dados): ${message.data}');
      // 🔹 Aqui você pode navegar para uma tela específica se quiser
      // if (message.data['screen'] == 'eventDetail') {
      //   Navigator.push(context, MaterialPageRoute(builder: (_) => EventDetailScreen(id: message.data['eventId'])));
      // }
    });
  }
  // --- FIM DA LÓGICA DE NOTIFICAÇÕES ---

  void _onItemTapped(int index) {
    debugPrint("[NavigationScreen] _onItemTapped: índice $index selecionado");
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    debugPrint("[NavigationScreen] build EXECUTADO - índice atual $_selectedIndex");
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _widgetOptions,
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Grupos',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: 'Calendário',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.groups),
            label: 'Eventos',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: corPrincipal,
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        elevation: 8.0,
      ),
    );
  }
}