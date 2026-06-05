import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../../shared/widgets/custom_textfield.dart';
import '../../../config/routes/app_routes.dart';
import '../../../shared/widgets/lince_avatar.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _avatarController = TextEditingController();
  
  final _carreraController = TextEditingController();
  final _semestreController = TextEditingController();
  final _especialidadController = TextEditingController();

  String _selectedRole = 'Alumno';
  bool _isLoading = true;
  bool _isExistingUser = false;

  // Lista de Avatares predeterminados de la comunidad Lince (DiceBear Identicons controlados)
  final List<String> _presetAvatars = [
    'https://api.dicebear.com/7.x/bottts/png?seed=Lince1',
    'https://api.dicebear.com/7.x/bottts/png?seed=Lince2',
    'https://api.dicebear.com/7.x/bottts/png?seed=Tec1',
    'https://api.dicebear.com/7.x/bottts/png?seed=Tec2',
    'https://api.dicebear.com/7.x/bottts/png?seed=Celaya',
  ];

  @override
  void initState() {
    super.initState();
    _checkAndLoadProfile();
  }

  void _checkAndLoadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      if (user.email != null && user.email!.isNotEmpty) {
        _emailController.text = user.email!;
      }
      
      final doc = await FirebaseFirestore.instance.collection('profiles').doc(user.uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        setState(() {
          _nameController.text = data['display_name'] ?? '';
          _emailController.text = data['email'] ?? '';
          _avatarController.text = data['avatar_url'] ?? '';
          _selectedRole = data['role'] ?? 'Alumno';
          _carreraController.text = data['carrera'] ?? '';
          _semestreController.text = data['semestre'] ?? '';
          _especialidadController.text = data['especialidad'] ?? '';
          _isExistingUser = true;
        });
      }
    }
    setState(() => _isLoading = false);
  }

  Future<void> _changeAvatar(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source, imageQuality: 60);
    if (pickedFile == null) return;

    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final file = File(pickedFile.path);
      final ref = FirebaseStorage.instance.ref().child('avatars/${user.uid}.jpg');
      
      await ref.putFile(file);
      final url = await ref.getDownloadURL();
      
      setState(() {
        _avatarController.text = url;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al subir foto: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _save() async {
    final email = _emailController.text.trim();
    if (!email.endsWith('@itcelaya.edu.mx')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debe ser correo institucional @itcelaya.edu.mx')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      Map<String, dynamic> profileData = {
        'id': user.uid,
        'phone_number': user.phoneNumber ?? '',
        'email': email,
        'display_name': _nameController.text.trim(),
        'role': _selectedRole,
        'avatar_url': _avatarController.text.trim(),
      };

      if (_selectedRole == 'Alumno') {
        profileData['carrera'] = _carreraController.text.trim();
        profileData['semestre'] = _semestreController.text.trim();
      } else {
        profileData['especialidad'] = _especialidadController.text.trim();
      }

      await FirebaseFirestore.instance
          .collection('profiles')
          .doc(user.uid)
          .set(profileData, SetOptions(merge: true));

      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.chatList, (route) => false);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración del Perfil Lince'),
        backgroundColor: const Color(0xFF1B4D3E),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Stack(
                children: [
                  LinceAvatar(
                    url: _avatarController.text,
                    name: _nameController.text.isEmpty ? 'Lince' : _nameController.text,
                    radius: 55,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          builder: (context) => SafeArea(
                            child: Wrap(
                              children: [
                                ListTile(
                                  leading: const Icon(Icons.photo_camera, color: Color(0xFF1B4D3E)),
                                  title: const Text('Tomar Foto con Cámara'),
                                  onTap: () {
                                    Navigator.pop(context);
                                    _changeAvatar(ImageSource.camera);
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(Icons.photo_library, color: Color(0xFF1B4D3E)),
                                  title: const Text('Elegir de la Galería'),
                                  onTap: () {
                                    Navigator.pop(context);
                                    _changeAvatar(ImageSource.gallery);
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      child: const CircleAvatar(
                        radius: 18,
                        backgroundColor: Color(0xFFB89047),
                        child: Icon(Icons.edit, size: 18, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Selector interactivo de Avatares predeterminados cargados
            const Text(
              'O selecciona un Avatar Lince oficial:',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.grey),
            ),
            const SizedBox(height: 10),
            Center(
              child: SizedBox(
                height: 60,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  shrinkWrap: true, // Permite que el ListView se ajuste al tamaño de sus elementos
                  itemCount: _presetAvatars.length,
                  itemBuilder: (context, index) {
                    final presetUrl = _presetAvatars[index];
                    final isSelected = _avatarController.text == presetUrl;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _avatarController.text = presetUrl;
                        });
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? const Color(0xFFB89047) : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 25,
                          backgroundColor: Colors.grey[200],
                          backgroundImage: NetworkImage(presetUrl),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),
            
            CustomTextField(controller: _nameController, label: 'Nombre y Apellidos', icon: Icons.person),
            const SizedBox(height: 16),
            
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Correo Institucional (@itcelaya.edu.mx)',
                prefixIcon: Icon(Icons.email, color: Color(0xFF1B4D3E)),
              ),
            ),
            const SizedBox(height: 16),
            
            DropdownButtonFormField<String>(
              value: _selectedRole,
              decoration: const InputDecoration(
                border: OutlineInputBorder(), 
                labelText: 'Rol de la Comunidad',
                prefixIcon: Icon(Icons.security),
              ),
              items: ['Alumno', 'Profesor'].map((role) {
                return DropdownMenuItem(value: role, child: Text(role));
              }).toList(),
              onChanged: _isExistingUser ? null : (val) => setState(() => _selectedRole = val!),
            ),
            if (_isExistingUser)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 12),
                child: Text(
                  'El rol institucional no puede ser modificado.',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12, fontStyle: FontStyle.italic),
                ),
              ),
              
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),

            if (_selectedRole == 'Alumno') ...[
              CustomTextField(controller: _carreraController, label: 'Carrera (Ej. Sistemas)', icon: Icons.book),
              const SizedBox(height: 16),
              TextField(
                controller: _semestreController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Semestre',
                  prefixIcon: Icon(Icons.numbers, color: Color(0xFF1B4D3E)),
                ),
              ),
            ] else ...[
              CustomTextField(controller: _especialidadController, label: 'Especialidad / Academia', icon: Icons.workspace_premium),
            ],

            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1B4D3E),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _save, 
              child: const Text('Guardar Perfil'),
            ),
          ],
        ),
      ),
    );
  }
}