import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ContactService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Requerimiento: Buscar y agregar contacto por teléfono o por correo institucional
  Future<void> addContactByQuery(String searchKey) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final emailQuery = await _firestore
        .collection('profiles')
        .where('email', isEqualTo: searchKey)
        .get();

    final phoneQuery = await _firestore
        .collection('profiles')
        .where('phone_number', isEqualTo: searchKey)
        .get();

    final docs = [...emailQuery.docs, ...phoneQuery.docs];

    if (docs.isEmpty) {
      throw Exception('El usuario no está registrado en el ecosistema Lince del Tec Celaya.');
    }

    final targetUserId = docs.first.id;

    await _firestore.collection('profiles').doc(uid).update({
      'contacts': FieldValue.arrayUnion([targetUserId])
    });
  }

  // Obtener lista completa de perfiles agregados como contacto
  Future<List<Map<String, dynamic>>> getMyContacts() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return [];

    final profileDoc = await _firestore.collection('profiles').doc(uid).get();
    final List<dynamic> contactIds = profileDoc.data()?['contacts'] ?? [];

    List<Map<String, dynamic>> contactProfiles = [];
    for (String cId in contactIds) {
      final doc = await _firestore.collection('profiles').doc(cId).get();
      if (doc.exists) {
        var data = doc.data()!;
        data['id'] = doc.id; // Guardamos el ID del documento explícitamente
        contactProfiles.add(data);
      }
    }
    return contactProfiles;
  }

  // Sincronizador de Conversaciones Individuales
  Future<String> getOrCreateSingleChat(String targetUid, String targetName) async {
    final myUid = _auth.currentUser?.uid ?? '';
    
    // Buscar si ya existe una conversación directa entre ambos
    final existingChat = await _firestore.collection('chats')
        .where('is_group', isEqualTo: false)
        .where('members', arrayContains: myUid)
        .get();

    for (var doc in existingChat.docs) {
      List<dynamic> members = doc.data()['members'] ?? [];
      if (members.contains(targetUid)) {
        return doc.id; 
      }
    }

    // Si no existe, creamos la sala con la estructura unificada
    final newChatDoc = _firestore.collection('chats').doc();
    await newChatDoc.set({
      'id': newChatDoc.id,
      'is_group': false,
      'chat_name': targetName,
      'members': [myUid, targetUid],
      'last_message': 'Conversación iniciada',
      'last_message_time': FieldValue.serverTimestamp(),
    });

    return newChatDoc.id;
  }
}