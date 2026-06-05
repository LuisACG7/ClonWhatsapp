import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../../../shared/widgets/custom_textfield.dart';
import '../../../config/routes/app_routes.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _authService = AuthService();
  bool _isLoading = false;

  void _requestOtp() async {
    setState(() => _isLoading = true);
    String phone = _phoneController.text.trim();
    if (!phone.startsWith('+')) phone = '+$phone'; // Asegurar código de país

    await _authService.sendOtp(
      phone,
      (verId) {
        setState(() => _isLoading = false);
        // CORRECCIÓN: Ahora pasamos un Map con el teléfono y el ID juntos
        Navigator.pushNamed(
          context, 
          AppRoutes.otp, 
          arguments: {
            'phone': phone,
            'verificationId': verId,
          },
        );
      },
      (errorMsg) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMsg)));
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.school, size: 80, color: Color(0xFF1B4D3E)),
            const SizedBox(height: 16),
            const Text(
              'WhatsApp Lince\nTec Celaya',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF1B4D3E)),
            ),
            const SizedBox(height: 32),
            CustomTextField(
              controller: _phoneController,
              label: 'Número de Teléfono (con código de país ej: 52...)',
              icon: Icons.phone,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 20),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _requestOtp,
                    child: const Text('Autenticar Celular por SMS'),
                  ),
          ],
        ),
      ),
    );
  }
}