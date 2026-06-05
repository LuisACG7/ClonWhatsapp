import 'package:flutter/material.dart';
import '../services/contact_service.dart';
import '../../../config/routes/app_routes.dart';
import '../../../shared/widgets/lince_avatar.dart';

class ContactListScreen extends StatefulWidget {
  const ContactListScreen({super.key});

  @override
  State<ContactListScreen> createState() => _ContactListScreenState();
}

class _ContactListScreenState extends State<ContactListScreen> {
  final _contactService = ContactService();
  List<Map<String, dynamic>> _contacts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() async {
    final res = await _contactService.getMyContacts();
    if (mounted) {
      setState(() {
        _contacts = res;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contactos Universitarios'),
        backgroundColor: const Color(0xFF1B4D3E),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.addContact).then((_) => _load()),
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _contacts.isEmpty
              ? const Center(child: Text('Tu agenda Lince está vacía.'))
              : ListView.builder(
                  itemCount: _contacts.length,
                  itemBuilder: (context, index) {
                    final c = _contacts[index];
                    final String contactName = c['display_name'] ?? 'Usuario Lince';
                    final String? contactAvatar = c['avatar_url'];

                    return ListTile(
                      leading: LinceAvatar(
                        url: contactAvatar,
                        name: contactName,
                        radius: 24,
                      ),
                      title: Text(contactName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${c['email'] ?? ''}\n(${c['role'] ?? 'Alumno'})'),
                      isThreeLine: true,
                      trailing: const Icon(Icons.message, color: Color(0xFF1B4D3E)),
                      onTap: () async {
                        // 1. Mostrar un pequeño indicador de carga para evitar doble clics rápidos
                        showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (context) => const Center(
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFB89047)),
                            ),
                          ),
                        );

                        try {
                          // 2. Llamar al servicio que busca o inicializa el Chat en la colección raíz
                          final chatId = await _contactService.getOrCreateSingleChat(
                            c['id'], 
                            contactName
                          );

                          if (!mounted) return;
                          // 3. Quitar el indicador de carga
                          Navigator.pop(context);

                          // 4. Navegar a la sala de conversación con los argumentos unificados y correctos
                          Navigator.pushNamed(
                            context, 
                            AppRoutes.chatRoom, 
                            arguments: {
                              'chatId': chatId, 
                              'chatName': contactName
                            },
                          );
                        } catch (e) {
                          if (!mounted) return;
                          Navigator.pop(context); // Quitar carga en caso de error
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error al conectar con la sala: $e')),
                          );
                        }
                      },
                    );
                  },
                ),
    );
  }
}