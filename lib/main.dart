import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'config/theme/lince_theme.dart';
import 'config/routes/app_routes.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ClonWhatsAppApp());
}

class ClonWhatsAppApp extends StatelessWidget {
  const ClonWhatsAppApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ClonWhatsApp Tec Celaya',
      debugShowCheckedModeBanner: false,
      theme: LinceTheme.lightTheme,
      navigatorKey: navigatorKey,
      initialRoute: AppRoutes.login,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      builder: (context, child) {
        return CallListenerOverlay(child: child!);
      },
    );
  }
}

class CallListenerOverlay extends StatefulWidget {
  final Widget child;
  const CallListenerOverlay({super.key, required this.child});

  @override
  State<CallListenerOverlay> createState() => _CallListenerOverlayState();
}

class _CallListenerOverlayState extends State<CallListenerOverlay> {
  String? _activeCallId; 

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),
          builder: (context, authSnapshot) {
            if (!authSnapshot.hasData || authSnapshot.data == null) {
              _activeCallId = null;
              return const SizedBox.shrink();
            }
            
            final currentUid = authSnapshot.data!.uid;

            return StreamBuilder<QuerySnapshot>(
              // SOLUCIÓN SCREEN NEGRO: Monitorear la sesión durante toda la llamada activa sin interrumpir el Stream
              stream: FirebaseFirestore.instance
                  .collection('calls')
                  .where('receiver_ids', arrayContains: currentUid)
                  .where('status', whereIn: ['dialing', 'ringing', 'accepted'])
                  .snapshots(),
              builder: (context, callSnapshot) {
                if (callSnapshot.hasData && callSnapshot.data!.docs.isNotEmpty) {
                  final callDoc = callSnapshot.data!.docs.first;
                  final callData = callDoc.data() as Map<String, dynamic>;
                  final callId = callDoc.id;
                  final status = callData['status'] ?? 'dialing';

                  // Si ya desplegamos la pantalla para esta ID, ignorar construcciones repetidas
                  if (_activeCallId == callId) {
                    return const SizedBox.shrink();
                  }

                  // Solo lanzar el push si la llamada está timbrando inicialmente
                  if (status == 'dialing') {
                    _activeCallId = callId; 

                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      navigatorKey.currentState?.pushNamed(
                        AppRoutes.videoCall, 
                        arguments: {
                          'callId': callId,
                          'contactName': callData['caller_name'] ?? 'Videollamada Entrante',
                          'isCaller': false,
                          'chatId': callData['chat_id'] ?? ''
                        },
                      ).then((_) {
                        // Liberar el candado de sesión solo tras desensamblar el Navigator por completo
                        _activeCallId = null;
                      });
                    });
                  }
                } else {
                  // Si el documento se borró o pasó a ended/rejected, liberamos el control de id activa
                  _activeCallId = null;
                }
                return const SizedBox.shrink();
              },
            );
          },
        ),
      ],
    );
  }
}