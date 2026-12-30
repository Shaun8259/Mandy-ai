import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../firebase_options.dart';

class FirebaseService {
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late final FirebaseDatabase _database = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: Firebase.app().options.databaseURL,
  );

  String? _activeUid;
  String? _currentConversationId;
  bool _newConversationRequested = false;
  bool _googleReady = false;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();
  String? get currentConversationId => _currentConversationId;

  String _requireUid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Please sign in to continue.');
    if (_activeUid != uid) {
      _activeUid = uid;
      _currentConversationId = null;
      _newConversationRequested = false;
    }
    return uid;
  }

  DatabaseReference _userRoot(String uid) => _database.ref('users/$uid');
  DocumentReference<Map<String, dynamic>> _profileRef(String uid) =>
      _firestore.collection('users').doc(uid);

  Future<void> _saveProfile(User user, {String? preferredName}) async {
    final profile = _profileRef(user.uid);
    final fields = <String, dynamic>{
      'uid': user.uid,
      'email': user.email,
      'photoUrl': user.photoURL,
      'provider':
          user.providerData.map((item) => item.providerId).toSet().join(','),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(profile);
      final data = {...fields};
      if (!existing.exists) data['createdAt'] = FieldValue.serverTimestamp();
      if (preferredName != null ||
          (existing.data()?['name']?.toString().trim().isEmpty ?? true)) {
        data['name'] = preferredName?.trim() ?? _defaultName(user);
      }
      transaction.set(profile, data, SetOptions(merge: true));
    });
  }

  static String _defaultName(User user) {
    final displayName = user.displayName?.trim();
    return displayName != null && displayName.isNotEmpty
        ? displayName
        : user.email?.split('@').first ?? 'MANDY user';
  }

  Stream<Map<String, dynamic>> watchProfile() {
    final uid = _requireUid();
    final user = _auth.currentUser!;
    return _profileRef(uid).snapshots().map(
          (snapshot) => <String, dynamic>{
            'name': _defaultName(user),
            'email': user.email,
            ...?snapshot.data(),
          },
        );
  }

  Future<void> updateProfile(
      {required String name, required String bio}) async {
    final cleanName = name.trim();
    final cleanBio = bio.trim();
    if (cleanName.isEmpty || cleanName.length > 100 || cleanBio.length > 200) {
      throw ArgumentError('Enter a name and a bio of up to 200 characters.');
    }
    final uid = _requireUid();
    await _profileRef(uid).set({
      'name': cleanName,
      'bio': cleanBio,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<UserCredential> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = result.user;
    if (user == null)
      throw StateError('Firebase did not return the new account.');
    await user.updateDisplayName(name.trim());
    await _saveProfile(user, preferredName: name);
    _activeUid = user.uid;
    return result;
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = result.user;
    if (user != null) {
      await _saveProfile(user);
      _activeUid = user.uid;
    }
    return result;
  }

  Future<UserCredential> signInWithGoogle() async {
    if (!_googleReady) {
      await GoogleSignIn.instance.initialize(
        clientId: defaultTargetPlatform == TargetPlatform.iOS
            ? DefaultFirebaseOptions.iosGoogleClientId
            : null,
        serverClientId: DefaultFirebaseOptions.googleServerClientId,
      );
      _googleReady = true;
    }
    final googleUser = await GoogleSignIn.instance.authenticate();
    final googleAuth = googleUser.authentication;
    final credential =
        GoogleAuthProvider.credential(idToken: googleAuth.idToken);
    final result = await _auth.signInWithCredential(credential);
    final user = result.user;
    if (user != null) {
      await _saveProfile(user);
      _activeUid = user.uid;
    }
    return result;
  }

  Future<void> signOut() async {
    try {
      if (!_googleReady) {
        await GoogleSignIn.instance.initialize();
        _googleReady = true;
      }
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Firebase Auth remains the source of truth if Google has no cached session.
    }
    await _auth.signOut();
    _activeUid = null;
    _currentConversationId = null;
    _newConversationRequested = false;
  }

  Future<Map<String, dynamic>> getProfile() async {
    final uid = _requireUid();
    final snapshot = await _profileRef(uid).get();
    if (snapshot.exists)
      return <String, dynamic>{...?snapshot.data(), 'id': uid};
    final user = _auth.currentUser!;
    await _saveProfile(user);
    return <String, dynamic>{
      'id': uid,
      'name': user.displayName ?? 'MANDY user',
      'email': user.email,
      'photoUrl': user.photoURL,
    };
  }

  Future<List<Map<String, dynamic>>> getMemories() async {
    final uid = _requireUid();
    final snapshot = await _profileRef(uid)
        .collection('memories')
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => <String, dynamic>{'id': doc.id, ...doc.data()})
        .toList();
  }

  Future<void> addMemory(String content, {String category = 'Personal'}) async {
    final uid = _requireUid();
    await _profileRef(uid).collection('memories').add({
      'category': category,
      'content': content.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteMemory(String id) async {
    final uid = _requireUid();
    await _profileRef(uid).collection('memories').doc(id).delete();
  }

  Future<void> deleteAccountData() async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in again.');
    final uid = _requireUid();
    final memories = await _profileRef(uid).collection('memories').get();
    final batch = _firestore.batch();
    for (final doc in memories.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_profileRef(uid));
    await batch.commit();
    await _userRoot(uid).remove();
    await user.delete();
    _activeUid = null;
    _currentConversationId = null;
  }

  Future<Map<String, dynamic>> getChatPreferences() async {
    final uid = _requireUid();
    final snapshot = await _userRoot(uid).child('chatPreferences').get();
    final preferences = _asStringMap(snapshot.value);
    if (preferences['language'] == null) {
      preferences['language'] = 'auto';
      await saveChatPreferences({'language': 'auto'});
    }
    return preferences;
  }

  Future<void> saveChatPreferences(Map<String, dynamic> preferences) async {
    final uid = _requireUid();
    await _userRoot(uid).child('chatPreferences').update({
      ...preferences,
      'updatedAt': ServerValue.timestamp,
    });
  }

  Future<String?> prepareCurrentConversation() async {
    final uid = _requireUid();
    if (_newConversationRequested) return null;
    if (_currentConversationId != null) return _currentConversationId;

    final prefs = await getChatPreferences();
    final preferredId = prefs['lastConversationId']?.toString();
    if (preferredId != null && preferredId.isNotEmpty) {
      final preferred =
          await _userRoot(uid).child('conversations/$preferredId').get();
      if (preferred.exists) {
        _currentConversationId = preferredId;
        return preferredId;
      }
    }

    final conversations = await getConversations();
    if (conversations.isEmpty) return null;
    final id = conversations.first['id']?.toString();
    if (id == null) return null;
    await selectConversation(id);
    return id;
  }

  Future<String> createConversation(String firstMessage) async {
    final uid = _requireUid();
    final ref = _userRoot(uid).child('conversations').push();
    final id = ref.key;
    if (id == null) throw StateError('Could not create a conversation.');
    final title = firstMessage.trim().replaceAll(RegExp(r'\s+'), ' ');
    await ref.set({
      'title': title.length > 80 ? '${title.substring(0, 77)}…' : title,
      'createdAt': ServerValue.timestamp,
      'updatedAt': ServerValue.timestamp,
      'messages': <String, Object?>{},
    });
    _currentConversationId = id;
    _newConversationRequested = false;
    await saveChatPreferences({'lastConversationId': id});
    return id;
  }

  Future<void> selectConversation(String id) async {
    final uid = _requireUid();
    final conversation = await _userRoot(uid).child('conversations/$id').get();
    if (!conversation.exists) {
      throw StateError('Conversation no longer exists.');
    }
    await saveChatPreferences({'lastConversationId': id});
    _currentConversationId = id;
    _newConversationRequested = false;
  }

  Future<void> startNewConversation() async {
    _requireUid();
    await saveChatPreferences({'lastConversationId': null});
    _currentConversationId = null;
    _newConversationRequested = true;
  }

  Future<void> appendMessage({
    required String conversationId,
    required String role,
    required String content,
  }) async {
    final uid = _requireUid();
    final conversation = _userRoot(uid).child('conversations/$conversationId');
    await conversation.child('messages').push().set({
      'role': role,
      'content': content,
      'createdAt': ServerValue.timestamp,
    });
    await conversation.update({'updatedAt': ServerValue.timestamp});
  }

  Stream<List<Map<String, dynamic>>> watchMessages(String conversationId) {
    final uid = _requireUid();
    return _userRoot(uid)
        .child('conversations/$conversationId/messages')
        .onValue
        .map((event) => _messageRows(event.snapshot.value));
  }

  Future<List<Map<String, dynamic>>> getMessages(String conversationId) async {
    final uid = _requireUid();
    final snapshot = await _userRoot(uid)
        .child('conversations/$conversationId/messages')
        .get();
    return _messageRows(snapshot.value);
  }

  Future<List<Map<String, dynamic>>> getConversations() async {
    final uid = _requireUid();
    final snapshot = await _userRoot(uid).child('conversations').get();
    return _conversationRows(snapshot.value);
  }

  Stream<List<Map<String, dynamic>>> watchRecentConversations() {
    final uid = _requireUid();
    return _userRoot(uid)
        .child('conversations')
        .orderByChild('updatedAt')
        .limitToLast(50)
        .onValue
        .map((event) => _conversationRows(event.snapshot.value));
  }

  List<Map<String, dynamic>> _conversationRows(Object? data) {
    final value = _asStringMap(data);
    final rows = value.entries.map((entry) {
      final item = _asStringMap(entry.value);
      return <String, dynamic>{'id': entry.key, ...item};
    }).toList();
    rows.sort(
        (a, b) => _number(b['updatedAt']).compareTo(_number(a['updatedAt'])));
    return rows;
  }

  Future<Map<String, dynamic>> getConversation(String id) async {
    final uid = _requireUid();
    final snapshot = await _userRoot(uid).child('conversations/$id').get();
    if (!snapshot.exists) throw StateError('Conversation no longer exists.');
    final item = _asStringMap(snapshot.value);
    return <String, dynamic>{
      'id': id,
      ...item,
      'messages': _messageRows(item['messages'])
    };
  }

  List<Map<String, dynamic>> _messageRows(Object? value) {
    final rows = _asStringMap(value).entries.map((entry) {
      return <String, dynamic>{'id': entry.key, ..._asStringMap(entry.value)};
    }).toList();
    rows.sort(
        (a, b) => _number(a['createdAt']).compareTo(_number(b['createdAt'])));
    return rows;
  }

  static double _number(Object? value) => value is num ? value.toDouble() : 0;

  static Map<String, dynamic> _asStringMap(Object? value) {
    if (value is! Map) return <String, dynamic>{};
    return value.map((key, value) => MapEntry(key.toString(), value));
  }
}
