import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/chat_service.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _groupNameController = TextEditingController();
  final _chatService = ChatService();
  bool _hidePhones = false;
  bool _isLoading = false;
  
  // Guardado selectivo de los alumnos agregados al canal
  final List<String> _selectedStudentIds = [];

  void _create() async {
    if (_groupNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Por favor, nombra el grupo docente.')));
      return;
    }
    if (_selectedStudentIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona al menos un alumno para el grupo.')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _chatService.createTeacherGroup(
        _groupNameController.text.trim(),
        _selectedStudentIds,
        _hidePhones,
      );
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuevo Grupo Docente'),
        backgroundColor: const Color(0xFF1B4D3E),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _groupNameController,
              decoration: const InputDecoration(
                labelText: 'Nombre de la Materia / Grupo', 
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.school, color: Color(0xFF1B4D3E)),
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Ocultar números de teléfono'),
              subtitle: const Text('Característica de privacidad para el grupo'),
              value: _hidePhones,
              activeColor: const Color(0xFF1B4D3E),
              onChanged: (val) => setState(() => _hidePhones = val),
            ),
            const SizedBox(height: 16),
            const Text(
              'Selecciona a los Alumnos Integrantes:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1B4D3E)),
            ),
            const SizedBox(height: 8),
            // BUSCADOR REACTIVO EN VIVO DE ALUMNOS REGISTRADOS
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('profiles')
                    .where('role', isEqualTo: 'Alumno')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final students = snapshot.data!.docs;

                  if (students.isEmpty) {
                    return const Center(child: Text('No hay alumnos registrados en el sistema del TecNM.'));
                  }

                  return ListView.builder(
                    itemCount: students.length,
                    itemBuilder: (context, index) {
                      final student = students[index].data() as Map<String, dynamic>;
                      final id = student['id'] ?? students[index].id;
                      final name = student['display_name'] ?? 'Sin nombre';
                      final email = student['email'] ?? '';
                      final isSelected = _selectedStudentIds.contains(id);

                      return CheckboxListTile(
                        title: Text(name),
                        subtitle: Text(email),
                        activeColor: const Color(0xFF1B4D3E),
                        value: isSelected,
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              _selectedStudentIds.add(id);
                            } else {
                              _selectedStudentIds.remove(id);
                            }
                          });
                        },
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            _isLoading 
                ? const Center(child: CircularProgressIndicator()) 
                : ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1B4D3E),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _create, 
                    child: const Text('Crear Canal Grupal Seguro'),
                  ),
          ],
        ),
      ),
    );
  }
}