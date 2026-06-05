import 'package:flutter/material.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/otp_screen.dart';
import '../../features/auth/screens/profile_setup_screen.dart';
import '../../features/chat/screens/chat_list_screen.dart';
import '../../features/chat/screens/chat_room_screen.dart';
import '../../features/chat/screens/create_group_screen.dart';
import '../../features/contacts/screens/contact_list_screen.dart';
import '../../features/contacts/screens/add_contact_screen.dart';
import '../../features/calls/screens/video_call_screen.dart';

class AppRoutes {
  static const String login = '/login';
  static const String otp = '/otp';
  static const String profileSetup = '/profile-setup';
  static const String chatList = '/chat-list';
  static const String chatRoom = '/chat-room';
  static const String createGroup = '/create-group';
  static const String contactList = '/contacts';
  static const String addContact = '/add-contact';
  static const String videoCall = '/video-call';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case otp:
        final args = settings.arguments as Map<String, String>;
        return MaterialPageRoute(
          builder: (_) => OtpScreen(
            phoneNumber: args['phone']!,
            verificationId: args['verificationId']!,
          ),
        );
      case profileSetup:
        return MaterialPageRoute(builder: (_) => const ProfileSetupScreen());
      case chatList:
        return MaterialPageRoute(builder: (_) => const ChatListScreen());
      case chatRoom:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => ChatRoomScreen(chatId: args['chatId'], chatName: args['chatName']),
        );
      case createGroup:
        return MaterialPageRoute(builder: (_) => const CreateGroupScreen());
      case contactList:
        return MaterialPageRoute(builder: (_) => const ContactListScreen());
      case addContact:
        return MaterialPageRoute(builder: (_) => const AddContactScreen());
      case videoCall:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(builder: (_) => VideoCallScreen(arguments: args));
      default:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(body: Center(child: Text('Ruta no encontrada'))),
        );
    }
  }
}