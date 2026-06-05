import 'package:flutter/material.dart';
import '../services/contact_service.dart';

class AddContactScreen extends StatefulWidget {
  const AddContactScreen({super.key});

  @override
  State<AddContactScreen> createState() => _AddContactScreenState();
}

class _AddContactScreenState extends State<AddContactScreen> {
  final _searchController = TextEditingController();
  final _contactService = ContactService();
  bool _isLoading = false;

  void _add() async {
    if (_searchController.text.isEmpty) return;
    setState(() => _isLoading = true);
    try {
      await _contactService.addContactByQuery(_searchController.text.trim());
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contacto vinculado con éxito.')));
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
      appBar: AppBar(title: const Text('Agregar Contacto Escolar')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Ingresa el número de teléfono o correo institucional del alumno o profesor para agregarlo:',
              style: TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Teléfono (+52...) o Correo (@itcelaya.edu.mx)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            _isLoading 
                ? const Center(child: CircularProgressIndicator()) 
                : ElevatedButton(onPressed: _add, child: const Text('Vincular a mi Agenda')),
          ],
        ),
      ),
    );
  }
}