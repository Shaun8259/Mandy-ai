import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:intl/intl.dart';
import '../models/chat_message.dart';
import '../services/api_service.dart';
import '../services/firebase_service.dart';
import '../services/voice_service.dart';
import '../theme.dart';
import '../widgets/mandy_ui.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen(
      {super.key,
      this.initialQuestion,
      this.onQuestionConsumed,
      required this.onOpenVoice,
      required this.onOpenRecentChats});
  final String? initialQuestion;
  final VoidCallback? onQuestionConsumed;
  final VoidCallback onOpenVoice;
  final VoidCallback onOpenRecentChats;
  @override
  ChatScreenState createState() => ChatScreenState();
}

class ChatScreenState extends State<ChatScreen> {
  final controller = TextEditingController();
  final scroll = ScrollController();
  final api = ApiService();
  final voice = VoiceService.instance;
  StreamSubscription<List<Map<String, dynamic>>>? _messagesSubscription;
  String? _watchedConversationId;
  final messages = <ChatMessage>[
    ChatMessage(
        text:
            "Hey! I'm MANDY 💗 Ask me anything. You can type or use the microphone.",
        isUser: false)
  ];
  bool loading = false, listening = false;
  bool _switchingConversation = false;
  late final Future<void> _restored;
  @override
  void initState() {
    super.initState();
    _restored = _restoreConversation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _consumeQuestion();
    });
  }

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuestion != oldWidget.initialQuestion) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _consumeQuestion();
      });
    }
  }

  void _consumeQuestion() {
    final q = widget.initialQuestion;
    if (mounted && q != null && q.isNotEmpty) {
      send(q);
      widget.onQuestionConsumed?.call();
    }
  }

  Future<void> _restoreConversation() async {
    try {
      final id = await FirebaseService.instance.prepareCurrentConversation();
      if (id != null) await _watchConversation(id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Could not restore chat history. Check your connection.')),
        );
      }
    }
  }

  Future<void> _watchConversation(String id) async {
    if (_watchedConversationId == id) return;
    await _messagesSubscription?.cancel();
    if (!mounted) return;
    _watchedConversationId = id;
    _messagesSubscription = FirebaseService.instance.watchMessages(id).listen(
      (rows) {
        if (!mounted) return;
        final restored = rows.map((row) {
          final stamp = row['createdAt'];
          final time = stamp is num
              ? DateTime.fromMillisecondsSinceEpoch(stamp.toInt())
              : DateTime.now();
          return ChatMessage(
            text: row['content']?.toString() ?? '',
            isUser: row['role'] == 'user',
            time: time,
            id: row['id']?.toString(),
          );
        }).toList();
        setState(() {
          messages
            ..clear()
            ..addAll(restored);
          if (messages.isEmpty) {
            messages.add(ChatMessage(
                text:
                    "Hey! I'm MANDY 💗 Ask me anything. You can type or use the microphone.",
                isUser: false));
          }
        });
        _scrollDown();
      },
      onError: (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Live chat sync is temporarily unavailable.')),
          );
        }
      },
    );
  }

  Future<void> send([String? value]) async {
    final q = (value ?? controller.text).trim();
    if (q.isEmpty || loading || _switchingConversation) return;
    controller.clear();
    setState(() => loading = true);
    try {
      await _restored;
      if (!mounted) return;
      final conversationId =
          await FirebaseService.instance.prepareCurrentConversation() ??
              await FirebaseService.instance.createConversation(q);
      await _watchConversation(conversationId);
      await api.sendMessage(message: q);
    } catch (error) {
      if (mounted) {
        final message = error is ChatReplyException
            ? 'Message saved. ${error.message}'
            : 'Chat couldn’t finish. Check your connection and try again.';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => loading = false);
      _scrollDown();
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients)
        scroll.animateTo(scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  Future<bool> openConversation(String? id) async {
    if (!mounted) return false;
    if (loading || _switchingConversation) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wait for the current chat to finish.')),
      );
      return false;
    }
    setState(() => _switchingConversation = true);
    try {
      await _restored;
      if (!mounted) return false;
      if (id != null &&
          id == api.currentConversationId &&
          id == _watchedConversationId) {
        return true;
      }
      if (id == null) {
        await api.startNewConversation();
      } else {
        await api.selectConversation(id);
      }
      await _messagesSubscription?.cancel();
      _messagesSubscription = null;
      _watchedConversationId = null;
      if (!mounted) return false;
      controller.clear();
      setState(() {
        messages.clear();
        if (id == null) {
          messages.add(ChatMessage(
            text: 'A fresh conversation 💗 What would you like to talk about?',
            isUser: false,
          ));
        }
      });
      if (id != null) await _watchConversation(id);
      _scrollDown();
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not switch chats. Try again.')),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _switchingConversation = false);
    }
  }

  Future<void> toggleVoice() async {
    if (listening) {
      await voice.stopListening();
      if (mounted) setState(() => listening = false);
      return;
    }
    try {
      await voice.listen(
        isActive: () => mounted,
        onWords: (words) {
          if (mounted) controller.text = words;
        },
        onListening: (active) {
          if (mounted) setState(() => listening = active);
        },
        onError: (message) {
          if (!mounted) return;
          setState(() => listening = false);
          showVoiceAccessError(context, VoiceAccessException(message));
        },
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => listening = false);
      showVoiceAccessError(context, error);
    }
  }

  @override
  void dispose() {
    _messagesSubscription?.cancel();
    controller.dispose();
    scroll.dispose();
    voice.stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Recent chats',
                  onPressed: widget.onOpenRecentChats,
                  icon: Icon(Icons.menu_rounded,
                      color: Theme.of(context).colorScheme.secondary),
                ),
                MandyAvatarBadge(size: 43),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 15),
                          children: [
                            const TextSpan(text: 'MANDY '),
                            TextSpan(text: 'AI', style: TextStyle(color: pink)),
                          ],
                        ),
                      ),
                      Text(
                        'Your personal assistant',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: softPink.withOpacity(.8), fontSize: 10),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Voice mode',
                  onPressed: widget.onOpenVoice,
                  icon: Icon(Icons.call_outlined, color: softPink, size: 20),
                ),
                IconButton(
                  tooltip: 'New chat',
                  onPressed: loading || _switchingConversation
                      ? null
                      : () => openConversation(null),
                  icon: Icon(Icons.edit_square, color: softPink, size: 20),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: pink.withOpacity(.14)),
          Expanded(
            child: ListView.builder(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(13, 16, 13, 12),
              itemCount: messages.length + (loading ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == messages.length) {
                  return Padding(
                    padding: const EdgeInsets.only(left: 50, bottom: 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: MandyPanel(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 11),
                        radius: 19,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text('MANDY is thinking',
                              style: TextStyle(color: softPink)),
                          const SizedBox(width: 8),
                          const MandyTypingIndicator()
                        ]),
                      ),
                    ),
                  );
                }
                final message = messages[index];
                final time = DateFormat('h:mm a').format(message.time);
                final showPartner = !message.isUser &&
                    index > 0 &&
                    messages[index - 1].isUser &&
                    RegExp(r'boyfriend|show (him|your boyfriend)|who is he',
                            caseSensitive: false)
                        .hasMatch(messages[index - 1].text);
                if (message.isUser) {
                  return Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * .78),
                      margin: const EdgeInsets.only(bottom: 12, left: 54),
                      padding: const EdgeInsets.fromLTRB(15, 12, 12, 7),
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                          bottomLeft: Radius.circular(20),
                          bottomRight: Radius.circular(5),
                        ),
                        gradient: LinearGradient(colors: [
                          pink,
                          Color.lerp(pink, const Color(0xFF9B245B), .38)!
                        ]),
                        boxShadow: [
                          BoxShadow(
                              color: pink.withOpacity(.15), blurRadius: 18)
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(message.text,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  height: 1.3)),
                          const SizedBox(height: 4),
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(time,
                                style: TextStyle(
                                    color: Colors.white.withOpacity(.72),
                                    fontSize: 9)),
                            const SizedBox(width: 4),
                            Icon(Icons.done_all_rounded,
                                color: Colors.white.withOpacity(.8), size: 13),
                          ]),
                        ],
                      ),
                    ),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MandyAvatarBadge(size: 34),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * .77),
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                          decoration: BoxDecoration(
                            color: panel2.withOpacity(.94),
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(5),
                              topRight: Radius.circular(20),
                              bottomLeft: Radius.circular(20),
                              bottomRight: Radius.circular(20),
                            ),
                            border: Border.all(color: pink.withOpacity(.24)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              MarkdownBody(
                                data: message.text,
                                styleSheet: MarkdownStyleSheet(
                                  p: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      height: 1.32),
                                  code: TextStyle(color: softPink),
                                ),
                              ),
                              if (showPartner) ...[
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Image.asset(
                                      'assets/images/boyfriend_original.webp',
                                      height: 220,
                                      width: 190,
                                      fit: BoxFit.cover,
                                      alignment: const Alignment(0, -.78)),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                    'MANDY’s fictional character profile',
                                    style: TextStyle(
                                        color: softPink, fontSize: 10)),
                              ],
                              const SizedBox(height: 5),
                              Align(
                                  alignment: Alignment.centerRight,
                                  child: Text(time,
                                      style: TextStyle(
                                          color: Colors.white.withOpacity(.46),
                                          fontSize: 9))),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 7, 10, 9),
              child: Row(
                children: [
                  IconButton(
                      onPressed: widget.onOpenRecentChats,
                      tooltip: 'Conversation options',
                      icon: Icon(Icons.tune_rounded, color: softPink)),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 4,
                      onSubmitted: (_) => send(),
                      decoration: const InputDecoration(
                          hintText: 'Type a message…',
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 17, vertical: 13)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: panel2,
                        border: Border.all(color: pink.withOpacity(.45))),
                    child: IconButton(
                        tooltip: listening ? 'Stop listening' : 'Voice input',
                        onPressed: toggleVoice,
                        icon: Icon(
                            listening
                                ? Icons.stop_rounded
                                : Icons.mic_none_rounded,
                            color: pink,
                            size: 20)),
                  ),
                  const SizedBox(width: 7),
                  Container(
                    width: 47,
                    height: 47,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: pink,
                        boxShadow: [
                          BoxShadow(
                              color: pink.withOpacity(.32), blurRadius: 14)
                        ]),
                    child: IconButton(
                        onPressed: () => send(),
                        icon: const Icon(Icons.arrow_upward_rounded,
                            color: Colors.white, size: 21)),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
}
