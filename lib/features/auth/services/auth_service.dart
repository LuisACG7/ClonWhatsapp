import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Requerimiento: Envío de OTP de 2 pasos usando Firebase Auth nativo
  Future<void> sendOtp(String phone, Function(String) onCodeSent, Function(String) onError) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phone,
      verificationCompleted: (PhoneAuthCredential credential) async {
        await _auth.signInWithCredential(credential);
      },
      verificationFailed: (FirebaseAuthException e) {
        onError(e.message ?? 'Error en la verificación celular');
      },
      codeSent: (String verificationId, int? resendToken) {
        onCodeSent(verificationId);
      },
      codeAutoRetrievalTimeout: (String verificationId) {},
    );
  }

  // VALIDACIÓN: Ahora recibe de forma segura el token y el ID de verificación
  Future<UserCredential> verifyOtp(String verificationId, String token) async {
    PhoneAuthCredential credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: token,
    );
    return await _auth.signInWithCredential(credential);
  }

  // Requerimiento: Guardado de datos del Perfil Lince en Cloud Firestore
  Future<void> saveProfile({
    required String name,
    required String email,
    required String role,
    String? avatarUrl,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore.collection('profiles').doc(user.uid).set({
      'id': user.uid,
      'phone_number': user.phoneNumber ?? '',
      'email': email,
      'display_name': name,
      'role': role,
      'avatar_url': avatarUrl ?? '',
      'contacts': [], // Inicialmente sin contactos agregados
    }, SetOptions(merge: true));
  }

  Future<Map<String, dynamic>?> getCurrentProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    
    final doc = await _firestore.collection('profiles').doc(user.uid).get();
    return doc.data();
  }
}