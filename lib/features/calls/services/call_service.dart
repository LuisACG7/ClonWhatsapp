import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CallService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Escucha si hay una llamada entrante dirigida a mí o a mis grupos
  Stream<QuerySnapshot> listenToIncomingCalls() {
    final uid = _auth.currentUser?.uid ?? '';
    return _firestore.collection('calls')
        .where('receiver_ids', arrayContains: uid)
        .where('status', isEqualTo: 'dialing')
        .snapshots();
  }

  // Inicializa el timbre de llamada en Firestore
  Future<String> startCall({
    required String chatId,
    required String chatName,
    required List<String> receiverIds,
    required bool isGroup,
  }) async {
    final uid = _auth.currentUser?.uid ?? '';
    final callDoc = _firestore.collection('calls').doc();

    await callDoc.set({
      'id': callDoc.id,
      'chat_id': chatId,
      'chat_name': chatName,
      'caller_id': uid,
      'caller_name': chatName, // 👈 Se usa el string dinámico procesado con los datos de profiles
      'receiver_ids': receiverIds,
      'is_group': isGroup,
      'status': 'dialing', // dialing, accepted, rejected, ended
      'timestamp': FieldValue.serverTimestamp(),
    });

    return callDoc.id;
  }

  Future<void> updateCallStatus(String callId, String status) async {
    await _firestore.collection('calls').doc(callId).update({
      'status': status,
    });
  }

  Stream<DocumentSnapshot> listenToCallSession(String callId) {
    return _firestore.collection('calls').doc(callId).snapshots();
  }
}