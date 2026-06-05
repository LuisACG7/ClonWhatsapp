import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/call_service.dart';
import '../../chat/services/chat_service.dart';

class VideoCallScreen extends StatefulWidget {
  final Map<String, dynamic> arguments;

  const VideoCallScreen({super.key, required this.arguments});

  @override
  State<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends State<VideoCallScreen> {
  final _callService = CallService();
  final _chatService = ChatService();
  
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  StreamSubscription? _callSubscription;
  
  bool _isInitialized = false;
  int _cameraIndex = 1;
  
  late String _callId;
  late String _contactName;
  late bool _isCaller;
  late String _chatId;
  
  bool _wasCallAnswered = false;
  // Bandera de control para blindar contra el doble pop y asegurar permanencia en el chat
  bool _isExiting = false; 

  @override
  void initState() {
    super.initState();
    _callId = widget.arguments['callId'] ?? '';
    _contactName = widget.arguments['contactName'] ?? 'Llamada Universitaria';
    _isCaller = widget.arguments['isCaller'] ?? false;
    _chatId = widget.arguments['chatId'] ?? '';
    
    _initCamera();
    _listenToCallStatus();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras![_cameras!.length > 1 ? _cameraIndex : 0],
          ResolutionPreset.medium,
          enableAudio: true,
        );
        await _cameraController!.initialize();
        if (mounted) setState(() => _isInitialized = true);
      }
    } catch (e) {
      debugPrint("Error abriendo lentes físicos: $e");
    }
  }

  void _listenToCallStatus() {
    if (_callId.isEmpty) return;
    _callSubscription = _callService.listenToCallSession(_callId).listen((snapshot) {
      if (!snapshot.exists && mounted) {
        _cleanAndExit();
        return;
      }
      final data = snapshot.data() as Map<String, dynamic>?;
      if (data == null) return;

      final status = data['status'];
      
      if (status == 'accepted' && !_wasCallAnswered) {
        setState(() {
          _wasCallAnswered = true;
        });
      }

      // Si cuelgan desde el otro extremo
      if ((status == 'rejected' || status == 'ended') && mounted) {
        _cleanAndExit();
      }
    });
  }

  void _acceptCall() async {
    setState(() {
      _wasCallAnswered = true;
    });
    await _callService.updateCallStatus(_callId, 'accepted');
  }

  void _rejectOrEndCall() async {
    if (_isExiting) return; // Si ya se está cerrando, ignorar clicks extras
    
    if (_isCaller) {
      if (_wasCallAnswered) {
        await _chatService.sendMessage(_chatId, '📹 Videollamada finalizada', 'call', 'Sistema');
        await _callService.updateCallStatus(_callId, 'ended');
      } else {
        await _chatService.sendMessage(_chatId, '📹 Videollamada perdida', 'call', 'Sistema');
        await _callService.updateCallStatus(_callId, 'rejected');
      }
    } else {
      if (_wasCallAnswered) {
        await _chatService.sendMessage(_chatId, '📹 Videollamada finalizada', 'call', 'Sistema');
        await _callService.updateCallStatus(_callId, 'ended');
      } else {
        await _chatService.sendMessage(_chatId, '📹 Videollamada perdida', 'call', 'Sistema');
        await _callService.updateCallStatus(_callId, 'rejected');
      }
    }
    _cleanAndExit();
  }

  void _cleanAndExit() async {
    if (_isExiting) return; // Freno de mano: Evita duplicidad
    
    // CORRECCIÓN PRIORITARIA: Cambiar estados visuales ANTES del proceso asíncrono
    if (mounted) {
      setState(() {
        _isExiting = true;
        _isInitialized = false; // Al apagar esto, el build descarta inmediatamente el CameraPreview
      });
    }

    _callSubscription?.cancel();
    
    // Matar la instancia física de la cámara de forma segura
    if (_cameraController != null) {
      final controllerToDispose = _cameraController;
      _cameraController = null; // Rompemos la referencia antes del await
      await controllerToDispose!.dispose();
    }

    if (mounted) {
      Navigator.of(context).pop(); // Regresa de forma limpia a la pantalla del chat
    }
  }

  void _toggleCamera() async {
    if (_cameras == null || _cameras!.length < 2) return;
    _cameraIndex = _cameraIndex == 0 ? 1 : 0;
    setState(() => _isInitialized = false);
    await _cameraController?.dispose();
    _cameraController = CameraController(_cameras![_cameraIndex], ResolutionPreset.medium);
    await _cameraController!.initialize();
    if (mounted) setState(() => _isInitialized = true);
  }

  @override
  void dispose() {
    _callSubscription?.cancel();
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          stream: _callId.isNotEmpty ? _callService.listenToCallSession(_callId) : null,
          builder: (context, snapshot) {
            String currentStatus = 'Conectando...';
            String displayNameToRender = _contactName;

            if (snapshot.hasData && snapshot.data!.exists) {
              final data = snapshot.data!.data() as Map<String, dynamic>?;
              final st = data?['status'] ?? 'dialing';
              final callerName = data?['caller_name'] ?? 'Usuario Lince';

              if (!_isCaller) {
                displayNameToRender = callerName;
              }

              if (st == 'dialing' || st == 'ringing') {
                currentStatus = _isCaller ? 'Llamando...' : 'Videollamada entrante...';
              }
              if (st == 'accepted') currentStatus = 'En llamada activa';
            }

            return Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 30.0),
                  child: Column(
                    children: [
                      Text(
                        displayNameToRender, 
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(currentStatus, style: const TextStyle(color: Color(0xFFB89047), fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                
                Container(
                  height: 360,
                  width: 250,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF1B4D3E), width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    // CORRECCIÓN CLAVE: Agregamos verificaciones estrictas antes de pintar la preview
                    child: _isInitialized && _cameraController != null && !_isExiting
                        ? CameraPreview(_cameraController!)
                        : const Center(child: CircularProgressIndicator(color: Color(0xFFB89047))),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.only(bottom: 40.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (!_isCaller && snapshot.hasData && snapshot.data!.exists && 
                          ((snapshot.data!.data() as Map)['status'] == 'dialing' || 
                           (snapshot.data!.data() as Map)['status'] == 'ringing')) ...[
                        CircleAvatar(
                          radius: 32,
                          backgroundColor: Colors.green,
                          child: IconButton(icon: const Icon(Icons.call, color: Colors.white), onPressed: _acceptCall),
                        ),
                        const SizedBox(width: 40),
                      ],
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: Colors.red,
                        child: IconButton(icon: const Icon(Icons.call_end, color: Colors.white), onPressed: _rejectOrEndCall),
                      ),
                      if (_isCaller || (snapshot.hasData && snapshot.data!.exists && (snapshot.data!.data() as Map)['status'] == 'accepted')) ...[
                        const SizedBox(width: 30),
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.white24,
                          child: IconButton(icon: const Icon(Icons.switch_camera, color: Colors.white), onPressed: _toggleCamera),
                        ),
                      ]
                    ],
                  ),
                )
              ],
            );
          },
        ),
      ),
    );
  }
}