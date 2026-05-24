import 'package:app_volei/features/events/screens/calendar_screen.dart';
import 'package:app_volei/features/events/screens/event_detail_screen.dart';
import 'package:app_volei/features/events/screens/event_record_screen.dart';
import 'package:app_volei/features/groups/screens/group_detail_screen.dart';
import 'package:app_volei/features/groups/screens/group_members_screen.dart';
import 'package:app_volei/features/groups/screens/group_screen.dart';
import 'package:app_volei/features/groups/screens/join_group_screen.dart';
import 'package:app_volei/features/auth/screens/login_screen.dart';
import 'package:app_volei/main.dart'; // Para o AuthWrapper
import 'package:app_volei/app/navigation/navigation_screen.dart';
import 'package:app_volei/features/auth/screens/register_screen.dart';
import 'package:app_volei/features/teams/screens/teams_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:app_volei/app/utils/pending_invite.dart'; // Import já corrigido

class AppRoutes {
  static const String authWrapper = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String navigation = '/navigation';
  static const String groups = '/groups';
  static const String groupDetail = '/group-detail';
  static const String groupMembers = '/group-members';
  static const String eventDetail = '/event-detail';
  static const String eventRecord = '/event-record'; // ROTA ADICIONADA
  static const String teams = '/teams';
  static const String joinGroup = '/convite';
  static const String calendar = '/calendar';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    final uri = Uri.parse(settings.name ?? '/');

    if (uri.path == joinGroup) {
      String? groupId;
      if (uri.queryParameters.containsKey('groupId')) {
        groupId = uri.queryParameters['groupId'];
      } else if (settings.arguments is String) {
        groupId = settings.arguments as String;
      }

      if (groupId == null || groupId.isEmpty) {
        return _errorRoute('Link de convite inválido: ID do grupo ausente.');
      }
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        return MaterialPageRoute(builder: (_) => JoinGroupScreen(groupId: groupId!));
      } else {
        PendingInvite.inviteUri = Uri.parse(settings.name!);
        return MaterialPageRoute(builder: (_) => const AuthWrapper());
      }
    }

    switch (uri.path) {
      case authWrapper:
        return MaterialPageRoute(builder: (_) => const AuthWrapper());
      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case register:
        return MaterialPageRoute(builder: (_) => const RegisterScreen());
      case navigation:
        return MaterialPageRoute(builder: (_) => const NavigationScreen());
      case groups:
        return MaterialPageRoute(builder: (_) => const GroupScreen());
      case calendar:
        return MaterialPageRoute(builder: (_) => const CalendarScreen());
      case groupDetail:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
            builder: (_) => GroupDetailScreen(
                groupId: args['groupId'], groupName: args['groupName']));
      
      case groupMembers:
        final groupId = settings.arguments as String?;
        if (groupId != null) {
          return MaterialPageRoute(
              builder: (_) => GroupMembersScreen(groupId: groupId));
        }
        return _errorRoute('ID do grupo não fornecida.');

      case eventDetail:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
            builder: (_) => EventDetailScreen(
                eventId: args['eventId'], groupName: args['groupName']));
      
      // ROTA ADICIONADA PARA O REGISTRO DO EVENTO
      case eventRecord:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
            builder: (_) => EventRecordScreen(
                eventId: args['eventId'], groupName: args['groupName']));

      case teams:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
            builder: (_) => TeamsScreen(
                eventId: args['eventId'], groupName: args['groupName']));
      default:
        return _errorRoute('Nenhuma rota definida para ${settings.name}');
    }
  }

  static Route<dynamic> _errorRoute(String message) {
    return MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Erro')),
        body: Center(child: Text(message)),
      ),
    );
  }
}