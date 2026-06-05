import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../../../shared/widgets/custom_textfield.dart';
import '../../../config/routes/app_routes.dart';

class OtpScreen extends StatefulWidget {
  final String phoneNumber;
  final String verificationId; // CORRECCIÓN: Recibimos de forma segura el ID

  const OtpScreen({super.key, required this.phoneNumber, required this.verificationId});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _codeController = TextEditingController();
  final _authService = AuthService();
  bool _isLoading = false;

  void _verify() async {
    setState(() => _isLoading = true);
    try {
      // CORRECCIÓN: Enviamos tanto el ID heredado como el código SMS introducido
      await _authService.verifyOtp(widget.verificationId, _codeController.text.trim());
      final profile = await _authService.getCurrentProfile();
      
      if (!mounted) return;

      if (profile == null) {
        Navigator.pushNamedAndRemoveUntil(context, AppRoutes.profileSetup, (route) => false);
      } else {
        Navigator.pushNamedAndRemoveUntil(context, AppRoutes.chatList, (route) => false);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Código de Verificación')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Se envió un código SMS al ${widget.phoneNumber}', 
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),
            CustomTextField(
              controller: _codeController,
              label: 'Código de 6 dígitos',
              icon: Icons.lock_clock,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 20),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _verify, 
                    child: const Text('Verificar Código'),
                  ),
          ],
        ),
      ),
    );
  }
}