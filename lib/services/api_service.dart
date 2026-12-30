import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'firebase_service.dart';

class ChatReplyException implements Exception {
  const ChatReplyException(this.message);

  final String message;
}

class ApiService {
  static const String _configuredBaseUrl =
      String.fromEnvironment('MANDY_API_URL');
  static String get baseUrl => _configuredBaseUrl.isNotEmpty
      ? _configuredBaseUrl
      : 'https://mandy-relay.example';

  final FirebaseService _firebase = FirebaseService.instance;

  Future<String?> get token async =>
      await FirebaseAuth.instance.currentUser?.getIdToken();

  Future<Map<String, dynamic>> authenticate({
    required String email,
    required String password,
    String? name,
  }) async {
    final result = name == null
        ? await _firebase.signInWithEmail(email: email, password: password)
        : await _firebase.registerWithEmail(
            name: name,
            email: email,
            password: password,
          );
    final user = result.user;
    if (user == null) throw Exception('Firebase did not return an account.');
    return _firebase.getProfile();
  }

  Future<Map<String, dynamic>> signInWithGoogle() async {
    final result = await _firebase.signInWithGoogle();
    if (result.user == null)
      throw Exception('Google sign-in did not return an account.');
    return _firebase.getProfile();
  }

  Future<Map<String, String>> _headers() async {
    final value = await token;
    if (value == null) throw Exception('Please sign in again.');
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $value',
    };
  }

  Future<Map<String, dynamic>> getProfile() => _firebase.getProfile();

  String? get currentConversationId => _firebase.currentConversationId;

  Future<void> selectConversation(String id) =>
      _firebase.selectConversation(id);

  Future<void> startNewConversation() => _firebase.startNewConversation();

  Future<String> sendMessage({
    required String message,
    String language = 'auto',
    List<Map<String, String>> history = const [],
  }) async {
    final conversationId = await _firebase.prepareCurrentConversation() ??
        await _firebase.createConversation(message);
    var priorHistory = history;
    if (priorHistory.isEmpty) {
      priorHistory = (await _firebase.getMessages(conversationId))
          .where((row) => row['role'] == 'user' || row['role'] == 'assistant')
          .map((row) => <String, String>{
                'role': row['role'].toString(),
                'content': row['content']?.toString() ?? '',
              })
          .toList();
    }

    await _firebase.appendMessage(
      conversationId: conversationId,
      role: 'user',
      content: message,
    );
    final preferences = await _firebase.getChatPreferences();
    final personalMemories = await _firebase.getMemories();
    final context = <Map<String, String>>[
      ...priorHistory.where((row) =>
          (row['role'] == 'user' || row['role'] == 'assistant') &&
          (row['content']?.isNotEmpty ?? false)),
    ];
    final recentContext =
        context.length > 20 ? context.sublist(context.length - 20) : context;

    final http.Response response;
    try {
      response = await http
          .post(
            Uri.parse('$baseUrl/api/chat'),
            headers: await _headers(),
            body: jsonEncode({
              'message': message,
              'conversation_id': conversationId,
              'language': language == 'auto'
                  ? preferences['language']?.toString() ?? 'auto'
                  : language,
              'history': recentContext,
              'preferences': preferences,
              'personal_memories': personalMemories
                  .map((memory) => <String, String>{
                        'category':
                            memory['category']?.toString() ?? 'Personal',
                        'content': memory['content']?.toString() ?? '',
                      })
                  .where((memory) => memory['content']!.isNotEmpty)
                  .take(30)
                  .toList(),
            }),
          )
          .timeout(const Duration(seconds: 180));
    } on TimeoutException {
      throw const ChatReplyException(
          'MANDY took too long to reply. Try again in a moment.');
    } on http.ClientException {
      throw const ChatReplyException(
          'Could not reach MANDY. Check your connection and try again.');
    }
    final data = _decodeResponse(response);
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const ChatReplyException('Please sign in again to chat with MANDY.');
    }
    if (response.statusCode == 429) {
      throw const ChatReplyException(
          'MANDY is busy right now. Try again in a moment.');
    }
    final reply = data is Map ? data['reply'] : null;
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        reply is! String ||
        reply.trim().isEmpty) {
      throw const ChatReplyException(
          'MANDY’s chat service is temporarily unavailable.');
    }
    await _firebase.appendMessage(
      conversationId: conversationId,
      role: 'assistant',
      content: reply,
    );
    return reply;
  }

  Object? _decodeResponse(http.Response response) {
    try {
      return jsonDecode(response.body);
    } on FormatException {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getConversations() =>
      _firebase.getConversations();

  Future<Map<String, dynamic>> getConversation(String id) =>
      _firebase.getConversation(id);

  Future<List<Map<String, dynamic>>> getMemories() => _firebase.getMemories();

  Future<List<Map<String, dynamic>>> getSharedKnowledge() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/knowledge'),
      headers: await _headers(),
    );
    final data = _decodeResponse(response);
    if (response.statusCode != 200 ||
        data is! List ||
        data.any((item) => item is! Map<String, dynamic>)) {
      throw Exception('Could not load shared MANDY knowledge');
    }
    return List<Map<String, dynamic>>.from(data);
  }

  Future<void> addMemory(String content, {String category = 'Personal'}) =>
      _firebase.addMemory(content, category: category);

  Future<void> deleteAccount() async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/account'),
      headers: await _headers(),
    );
    final data = _decodeResponse(response);
    if (response.statusCode != 200 || data is! Map || data['deleted'] != true) {
      throw Exception('Could not delete account data');
    }
    await _firebase.deleteAccountData();
  }

  Future<void> deleteMemory(String id) => _firebase.deleteMemory(id);
}
