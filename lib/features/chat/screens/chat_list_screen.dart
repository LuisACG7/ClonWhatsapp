import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/chat_service.dart';
import 'package:clonwhats/features/auth/services/auth_service.dart';
import '../../../config/routes/app_routes.dart';
import '../../../shared/widgets/lince_avatar.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final _chatService = ChatService();
  final _authService = AuthService();
  Map<String, dynamic>? _userProfile;
  bool _isLoadingProfile = true;
  final String _currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  void _loadUserProfile() async {
    final profile = await _authService.getCurrentProfile();
    if (mounted) {
      setState(() {
        _userProfile = profile;
        _isLoadingProfile = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTeacher = _userProfile?['role'] == 'Profesor';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Conversaciones Recientes'),
        backgroundColor: const Color(0xFF1B4D3E),
        foregroundColor: Colors.white,
        actions: [
          if (!_isLoadingProfile && isTeacher)
            IconButton(
              key: const Key('createGroupButton'),
              icon: const Icon(Icons.group_add),
              onPressed: () => Navigator.pushNamed(context, AppRoutes.createGroup).then((_) => _loadUserProfile()),
            )
        ],
      ),
      drawer: Drawer(
        child: _isLoadingProfile
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  UserAccountsDrawerHeader(
                    decoration: const BoxDecoration(color: Color(0xFF1B4D3E)),
                    currentAccountPicture: LinceAvatar(
                      url: _userProfile?['avatar_url'],
                      name: _userProfile?['display_name'] ?? 'Lince',
                      radius: 36,
                    ),
                    accountName: Text(_userProfile?['display_name'] ?? 'Usuario Lince', style: const TextStyle(fontWeight: FontWeight.bold)),
                    accountEmail: Text(_userProfile?['email'] ?? 'sin_correo@itcelaya.edu.mx'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.person, color: Color(0xFF1B4D3E)),
                    title: const Text('Editar mi Perfil Lince'),
                    subtitle: Text('Rol actual: ${_userProfile?['role'] ?? 'No definido'}'),
                    onTap: () {
                      Navigator.pop(context); 
                      Navigator.pushNamed(context, AppRoutes.profileSetup).then((_) => _loadUserProfile());
                    },
                  ),
                  const Divider(),
                  const Spacer(),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Colors.red),
                    title: const Text('Cerrar Sesión', style: TextStyle(color: Colors.red)),
                    onTap: () async {
                      await FirebaseAuth.instance.signOut();
                      if (!mounted) return;
                      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (route) => false);
                    },
                  ),
                  const SizedBox(height: 20),
                ],
              ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _chatService.getRecentChats(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No tienes chats académicos activos.'));
          }
          
          final List<DocumentSnapshot> chats = List.from(snapshot.data!.docs);
          chats.sort((a, b) {
            final tA = (a.data() as Map<String, dynamic>)['last_message_time'] as Timestamp?;
            final tB = (b.data() as Map<String, dynamic>)['last_message_time'] as Timestamp?;
            if (tA == null) return 1;
            if (tB == null) return -1;
            return tB.compareTo(tA);
          });

          return ListView.builder(
            itemCount: chats.length,
            itemBuilder: (context, index) {
              final chatDoc = chats[index];
              final chat = chatDoc.data() as Map<String, dynamic>;
              final isGroup = chat['is_group'] ?? false;
              
              if (isGroup) {
                final String groupName = chat['group_name'] ?? 'Grupo Lince';
                final String? groupAvatar = chat['group_avatar'];

                return ListTile(
                  leading: LinceAvatar(
                    url: groupAvatar,
                    name: groupName,
                    radius: 24,
                  ),
                  title: Text(groupName, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(chat['last_message'] ?? 'Sin mensajes', maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.chevron_right, color: Color(0xFFB89047)),
                  onTap: () => Navigator.pushNamed(
                    context, 
                    AppRoutes.chatRoom, 
                    arguments: {'chatId': chatDoc.id, 'chatName': groupName},
                  ).then((_) => _loadUserProfile()),
                );
              } else {
                // IDENTIFICAR AL COMPAÑERO 1-A-1 USANDO EL ARREGLO DE MEMBERS OFICIAL
                String peerUid = '';
                if (chat['members'] != null && chat['members'] is List) {
                  final List membersList = chat['members'];
                  peerUid = membersList.firstWhere((id) => id != _currentUid, orElse: () => '');
                }

                // Si por alguna razón 'members' falló, aplicamos el respaldo de control
                if (peerUid.isEmpty && chat['chat_names'] != null && chat['chat_names'] is Map) {
                  final Map namesMap = chat['chat_names'];
                  namesMap.forEach((key, value) {
                    if (key != _currentUid && key.toString().isNotEmpty) {
                      peerUid = key.toString();
                    }
                  });
                }

                // Si no hay ID válido de compañero, evitamos la consulta asíncrona corrupta
                if (peerUid.trim().isEmpty) {
                  final String fallbackName = chat['chat_name'] ?? 'Compañero Lince';
                  return ListTile(
                    leading: LinceAvatar(
                      url: chat['avatar_url'],
                      name: fallbackName,
                      radius: 24,
                    ),
                    title: Text(fallbackName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(chat['last_message'] ?? 'Sin mensajes', maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: const Icon(Icons.chevron_right, color: Color(0xFFB89047)),
                    onTap: () => Navigator.pushNamed(
                      context, 
                      AppRoutes.chatRoom, 
                      arguments: {'chatId': chatDoc.id, 'chatName': fallbackName},
                    ).then((_) => _loadUserProfile()),
                  );
                }

                // CORRECCIÓN CLAVE: Consultar la colección real 'profiles' en lugar de 'users'
                return FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance.collection('profiles').doc(peerUid).get(),
                  builder: (context, userSnapshot) {
                    String finalName = 'Chat Universitario';
                    String? finalAvatar;

                    if (userSnapshot.hasData && userSnapshot.data!.exists) {
                      final userData = userSnapshot.data!.data() as Map<String, dynamic>;
                      finalName = userData['display_name'] ?? 'Usuario Lince';
                      finalAvatar = userData['avatar_url'];
                    } else {
                      // Respaldos dinámicos en lo que Firestore resuelve la petición
                      finalName = chat['chat_name'] ?? 'Chat Universitario';
                      finalAvatar = chat['avatar_url'];
                    }

                    return ListTile(
                      leading: LinceAvatar(
                        url: finalAvatar,
                        name: finalName,
                        radius: 24,
                      ),
                      title: Text(finalName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(chat['last_message'] ?? 'Sin mensajes', maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: const Icon(Icons.chevron_right, color: Color(0xFFB89047)),
                      onTap: () => Navigator.pushNamed(
                        context, 
                        AppRoutes.chatRoom, 
                        arguments: {'chatId': chatDoc.id, 'chatName': finalName},
                      ).then((_) => _loadUserProfile()),
                    );
                  },
                );
              }
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF1B4D3E),
        child: const Icon(Icons.chat, color: Colors.white),
        onPressed: () => Navigator.pushNamed(context, AppRoutes.contactList).then((_) => _loadUserProfile()),
      ),
    );
  }
}