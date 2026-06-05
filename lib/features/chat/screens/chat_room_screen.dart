import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:lottie/lottie.dart';
import '../services/chat_service.dart';
import '../../calls/services/call_service.dart';
import '../../../config/routes/app_routes.dart';

class ChatRoomScreen extends StatefulWidget {
  final String chatId;
  final String chatName;

  const ChatRoomScreen({super.key, required this.chatId, required this.chatName});

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _messageController = TextEditingController();
  final _chatService = ChatService();
  final _callService = CallService();
  final String _myUid = FirebaseAuth.instance.currentUser?.uid ?? '';
  String _myDisplayName = 'Usuario Lince';
  bool _isUploadingMedia = false;
  List<String> _chatMembers = [];
  bool _isGroup = false;
  String _creatorUid = ''; // Almacena el UID del creador del grupo/profesor

  @override
  void initState() {
    super.initState();
    _loadMyName();
    _loadChatMetadata();
  }

  void _loadMyName() async {
    final doc = await FirebaseFirestore.instance.collection('profiles').doc(_myUid).get();
    if (doc.exists && doc.data() != null) {
      setState(() {
        _myDisplayName = doc.data()!['display_name'] ?? 'Usuario Lince';
      });
    }
  }

  void _loadChatMetadata() async {
    final doc = await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).get();
    if (doc.exists && doc.data() != null) {
      final data = doc.data()!;
      setState(() {
        _isGroup = data['is_group'] ?? false;
        _chatMembers = List<String>.from(data['members'] ?? []);
        _creatorUid = data['created_by'] ?? ''; // Recuperamos quién creó el chat
      });
    }
  }

  void _send(String type, String content) async {
    if (content.isEmpty) return;
    _messageController.clear();
    try {
      await _chatService.sendMessage(widget.chatId, content, type, _myDisplayName);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  // Actualiza el mensaje fijado en la base de datos de Firestore
  void _updatePinnedMessage(String message) async {
    try {
      await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).update({
        'pinned_message': message,
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al fijar mensaje: $e')));
    }
  }

  // Remueve el mensaje fijado
  void _unpinMessage() async {
    try {
      await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).update({
        'pinned_message': FieldValue.delete(),
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al desfijar: $e')));
    }
  }

  Future<void> _pickMedia(String type, ImageSource source) async {
    final picker = ImagePicker();
    XFile? pickedFile;

    if (type == 'image') {
      pickedFile = await picker.pickImage(source: source, imageQuality: 70);
    } else if (type == 'video') {
      pickedFile = await picker.pickVideo(source: source, maxDuration: const Duration(minutes: 2));
    }

    if (pickedFile == null) return;
    setState(() => _isUploadingMedia = true);

    try {
      final file = File(pickedFile.path);
      final ext = type == 'image' ? 'jpg' : 'mp4';
      final downloadUrl = await _chatService.uploadChatMedia(file, widget.chatId, ext);
      _send(type, downloadUrl);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isUploadingMedia = false);
    }
  }

  void _initiateVideoCall() async {
    final receivers = _chatMembers.where((uid) => uid != _myUid).toList();
    if (receivers.isEmpty) return;

    final String nombreParaLlamada = _isGroup ? widget.chatName : _myDisplayName;

    final callId = await _callService.startCall(
      chatId: widget.chatId,
      chatName: nombreParaLlamada,
      receiverIds: receivers,
      isGroup: _isGroup,
    );

    if (!mounted) return;

    await Navigator.pushNamed(
      context, 
      AppRoutes.videoCall, 
      arguments: {
        'callId': callId,
        'contactName': widget.chatName,
        'isCaller': true,
        'chatId': widget.chatId
      },
    );
  }

  void _showMediaOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Color(0xFF1B4D3E)),
              title: const Text('Tomar Foto'),
              onTap: () { Navigator.pop(context); _pickMedia('image', ImageSource.camera); },
            ),
            ListTile(
              leading: const Icon(Icons.image, color: Color(0xFF1B4D3E)),
              title: const Text('Imagen de Galería'),
              onTap: () { Navigator.pop(context); _pickMedia('image', ImageSource.gallery); },
            ),
            ListTile(
              leading: const Icon(Icons.video_call, color: Color(0xFFB89047)),
              title: const Text('Grabar Video'),
              onTap: () { Navigator.pop(context); _pickMedia('video', ImageSource.camera); },
            ),
            ListTile(
              leading: const Icon(Icons.video_library, color: Color(0xFFB89047)),
              title: const Text('Video de Galería'),
              onTap: () { Navigator.pop(context); _pickMedia('video', ImageSource.gallery); },
            ),
            ListTile(
              leading: const Icon(Icons.animation, color: Colors.blue),
              title: const Text('Enviar Animación Lince (Felicidades)'),
              onTap: () {
                Navigator.pop(context);
                _send('animation', 'https://assets5.lottiefiles.com/packages/lf20_tou9at9t.json');
              },
            ),
          ],
        ),
      ),
    );
  }

  // Muestra opciones adicionales al dejar presionado un mensaje
  void _showMessageOptions(String content, String senderId, String type) {
    // Solo permitimos fijar mensajes si son de tipo 'text' y el usuario actual es el creador/profesor del grupo
    final bool canPin = type == 'text' && (_myUid == _creatorUid || senderId == _myUid);
    
    if (!canPin) return;

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.push_pin, color: Color(0xFFB89047)),
              title: const Text('Fijar como Anuncio del Grupo'),
              onTap: () {
                Navigator.pop(context);
                _updatePinnedMessage(content);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.chatName),
        backgroundColor: const Color(0xFF1B4D3E),
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.video_call), onPressed: _initiateVideoCall)
        ],
      ),
      body: Column(
        children: [
          if (_isUploadingMedia)
            const LinearProgressIndicator(backgroundColor: Color(0xFFB89047), color: Color(0xFF1B4D3E)),
          
          // StreamBuilder dinámico para escuchar el estado del mensaje fijado en tiempo real
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('chats').doc(widget.chatId).snapshots(),
            builder: (context, chatSnapshot) {
              if (!chatSnapshot.hasData || !chatSnapshot.data!.exists) return const SizedBox.shrink();
              
              final chatData = chatSnapshot.data!.data() as Map<String, dynamic>?;
              final pinnedMessage = chatData?['pinned_message'] as String?;

              if (pinnedMessage == null || pinnedMessage.isEmpty) {
                return const SizedBox.shrink();
              }

              // Contenedor visual del Anuncio Fijado (Estilo Lince TecNM Celaya)
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: const BoxDecoration(
                  color: Color(0xFFF4F6F4),
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFB89047), width: 2),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.push_pin, color: Color(0xFFB89047), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Anuncio Importante / Mensaje Fijado',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1B4D3E),
                            ),
                          ),
                          Text(
                            pinnedMessage,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, color: Colors.black87),
                          ),
                        ],
                      ),
                    ),
                    // Solo el creador/profesor puede quitar el anuncio directamente desde la tachuela
                    if (_myUid == _creatorUid)
                      IconButton(
                        icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                        onPressed: _unpinMessage,
                      ),
                  ],
                ),
              );
            },
          ),
          
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _chatService.getMessages(widget.chatId),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Error al cargar mensajes hito.'));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data!.docs;

                return ListView.builder(
                  reverse: true,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index].data() as Map<String, dynamic>;
                    final type = msg['type'] ?? 'text';
                    final content = msg['content'] ?? '';
                    final senderId = msg['sender_id'] ?? '';
                    final senderName = msg['sender_name'] ?? 'Usuario';
                    final bool isMe = senderId == _myUid;

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: GestureDetector(
                        // Al dejar presionado el mensaje, abrimos las opciones para poder fijarlo
                        onLongPress: () => _showMessageOptions(content, senderId, type),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: type == 'call' 
                                ? Colors.black12 
                                : (isMe ? const Color(0xFF1B4D3E) : Colors.grey[200]),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                          child: Column(
                            crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                            children: [
                              if (!isMe && type != 'call')
                                Text(senderName, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                              const SizedBox(height: 3),
                              _buildMessageContent(type, content, isMe),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            color: Colors.white,
            child: Row(
              children: [
                IconButton(icon: const Icon(Icons.attach_file, color: Color(0xFF1B4D3E)), onPressed: _showMediaOptions),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(hintText: 'Escribe un mensaje...', border: InputBorder.none),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Color(0xFF1B4D3E)),
                  onPressed: () => _send('text', _messageController.text.trim()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageContent(String type, String content, bool isMe) {
    final textStyle = TextStyle(fontSize: 15, color: isMe ? Colors.white : Colors.black87);
    
    if (type == 'text') {
      return Text(content, style: textStyle);
    } else if (type == 'image') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(content, fit: BoxFit.cover),
      );
    } else if (type == 'video') {
      return _ChatVideoPlayer(videoUrl: content);
    } else if (type == 'animation') {
      return SizedBox(
        height: 140,
        width: 140,
        child: Lottie.network(content, errorBuilder: (_, __, ___) => const Icon(Icons.play_circle_fill, size: 50)),
      );
    } else if (type == 'call') {
      final isMissed = content.contains('perdida');
      final isEnded = content.contains('finalizada');
      
      IconData iconCall = Icons.phone_disabled;
      Color iconColor = Colors.grey;
      
      if (isMissed) {
        iconCall = Icons.phone_missed;
        iconColor = Colors.red;
      } else if (isEnded) {
        iconCall = Icons.videocam;
        iconColor = Colors.green;
      }

      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconCall, color: iconColor, size: 18),
          const SizedBox(width: 8),
          Text(content, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87)),
        ],
      );
    }
    return Text(content, style: textStyle);
  }
}

class _ChatVideoPlayer extends StatefulWidget {
  final String videoUrl;
  const _ChatVideoPlayer({required this.videoUrl});

  @override
  State<_ChatVideoPlayer> createState() => _ChatVideoPlayerState();
}

class _ChatVideoPlayerState extends State<_ChatVideoPlayer> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..initialize().then((_) {
        setState(() { _isInitialized = true; });
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) return const SizedBox(height: 150, child: Center(child: CircularProgressIndicator()));
    return Stack(
      alignment: Alignment.center,
      children: [
        AspectRatio(aspectRatio: _controller.value.aspectRatio, child: VideoPlayer(_controller)),
        IconButton(
          icon: Icon(_controller.value.isPlaying ? Icons.pause_circle : Icons.play_circle, size: 45, color: Colors.white70),
          onPressed: () {
            setState(() { _controller.value.isPlaying ? _controller.pause() : _controller.play(); });
          },
        )
      ],
    );
  }
}