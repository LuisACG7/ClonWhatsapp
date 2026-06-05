import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isValidAcademicContent(String text) {
    final forbiddenWords = ['reprobar', 'comprar examen', 'insulto1', 'insulto2'];
    final lowerText = text.toLowerCase();
    for (var word in forbiddenWords) {
      if (lowerText.contains(word)) return false;
    }
    return true;
  }

  Stream<QuerySnapshot> getRecentChats() {
    final uid = _auth.currentUser?.uid;
    return _firestore.collection('chats')
        .where('members', arrayContains: uid)
        .snapshots();
  }

  Stream<QuerySnapshot> getMessages(String chatId) {
    return _firestore.collection('chats').doc(chatId).collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Sube archivos (Imágenes o Videos) directamente a Firebase Storage
  Future<String> uploadChatMedia(File file, String chatId, String extension) async {
    final fileName = 'media_${DateTime.now().millisecondsSinceEpoch}.$extension';
    final storageRef = FirebaseStorage.instance.ref().child('chats/$chatId/$fileName');
    final uploadTask = await storageRef.putFile(file);
    return await uploadTask.ref.getDownloadURL();
  }

  Future<void> sendMessage(String chatId, String content, String type, String senderName) async {
    if (type == 'text' && !_isValidAcademicContent(content)) {
      throw Exception('El mensaje contiene palabras no permitidas en el canal institucional.');
    }

    final uid = _auth.currentUser?.uid ?? '';
    final msgDoc = _firestore.collection('chats').doc(chatId).collection('messages').doc();
    final now = FieldValue.serverTimestamp();

    await msgDoc.set({
      'id': msgDoc.id,
      'sender_id': uid,
      'sender_name': senderName,
      'content': content,
      'type': type, // 'text', 'image', 'video', 'animation', 'call'
      'timestamp': now,
    });

    String previewText = content;
    if (type == 'image') previewText = '📷 Foto';
    if (type == 'video') previewText = '🎥 Video';
    if (type == 'animation') previewText = '✨ Animación';
    if (type == 'call') previewText = content; // Ej: "📹 Videollamada perdida"

    await _firestore.collection('chats').doc(chatId).set({
      'last_message': previewText,
      'last_message_time': now,
    }, SetOptions(merge: true));
  }

  Future<void> createTeacherGroup(String groupName, List<String> memberIds, bool hidePhones) async {
    final uid = _auth.currentUser?.uid ?? '';
    final allMembers = List<String>.from(memberIds);
    if (!allMembers.contains(uid)) {
      allMembers.add(uid);
    }
    
    final chatDoc = _firestore.collection('chats').doc();

    await chatDoc.set({
      'id': chatDoc.id,
      'is_group': true,
      'group_name': groupName,
      'created_by': uid,
      'hide_phones': hidePhones, 
      'members': allMembers,
      'last_message': 'Grupo docente creado con éxito',
      'last_message_time': FieldValue.serverTimestamp(),
    });
  }
}