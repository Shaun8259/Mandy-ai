import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import '../theme.dart';
import '../widgets/mandy_ui.dart';
import '../widgets/petal_background.dart';
import 'chat_screen.dart';
import 'home_screen.dart';
import 'memory_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';
import 'voice_screen.dart';

class MandyShell extends StatefulWidget {
  const MandyShell({super.key, required this.onSignOut});
  final VoidCallback onSignOut;

  @override
  State<MandyShell> createState() => _MandyShellState();
}

class _MandyShellState extends State<MandyShell>
    with SingleTickerProviderStateMixin {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _chatKey = GlobalKey<ChatScreenState>();
  final _firebase = FirebaseService.instance;
  late final _profile = _firebase.watchProfile();
  late var _recentChats = _firebase.watchRecentConversations();
  int index = 0;
  int? _outgoingIndex;
  String? pendingQuestion;
  late final AnimationController _pageTransition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
    value: 1,
  );

  void _selectTab(int next) {
    if (next == index) return;
    _pageTransition.stop();
    setState(() {
      _outgoingIndex = index;
      index = next;
      _pageTransition.value = 0;
    });
    _pageTransition.forward().whenComplete(() {
      if (mounted) setState(() => _outgoingIndex = null);
    });
  }

  void _askAndOpenChat(String question) {
    setState(() => pendingQuestion = question);
    _selectTab(1);
  }

  void _showRecentChats() => _scaffoldKey.currentState?.openDrawer();

  Future<void> _openRecentChat(String? id) async {
    _scaffoldKey.currentState?.closeDrawer();
    final opened = await _chatKey.currentState?.openConversation(id);
    if (mounted && opened == true) _selectTab(1);
  }

  void _openSettings() {
    Navigator.of(context).push(MandyPageRoute<void>(
      builder: (_) => SettingsScreen(
        onOpenMemory: () {
          Navigator.of(context).pop();
          _selectTab(3);
        },
        onOpenChat: () {
          Navigator.of(context).pop();
          _selectTab(1);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _showRecentChats();
          });
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Map<String, dynamic>>(
        stream: _profile,
        builder: (context, snapshot) => _buildShell(snapshot.data ?? const {}),
      );

  Widget _buildShell(Map<String, dynamic> profile) {
    final name = profile['name']?.toString() ??
        _firebase.currentUser?.displayName ??
        _firebase.currentUser?.email?.split('@').first ??
        'MANDY user';
    final pages = [
      HomeScreen(
        name: name,
        onQuickQuestion: _askAndOpenChat,
        onOpenRecentChats: _showRecentChats,
        onOpenVoice: () => _selectTab(2),
      ),
      ChatScreen(
        key: _chatKey,
        initialQuestion: pendingQuestion,
        onQuestionConsumed: () => pendingQuestion = null,
        onOpenVoice: () => _selectTab(2),
        onOpenRecentChats: _showRecentChats,
      ),
      const VoiceScreen(),
      const MemoryScreen(),
      ProfileScreen(
        name: name,
        email:
            profile['email']?.toString() ?? _firebase.currentUser?.email ?? '',
        bio: profile['bio']?.toString() ?? '',
        onSignOut: widget.onSignOut,
        onOpenSettings: _openSettings,
      ),
    ];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.transparent,
      drawer: _RecentChatsDrawer(
        conversations: _recentChats,
        onOpenChat: _openRecentChat,
        onRetry: () => setState(() {
          _recentChats = _firebase.watchRecentConversations();
        }),
        name: name,
        onOpenProfile: () {
          _scaffoldKey.currentState?.closeDrawer();
          _selectTab(4);
        },
      ),
      drawerEnableOpenDragGesture: index == 0 || index == 1,
      body: PetalBackground(
        child: SafeArea(
          child: LayoutBuilder(
              builder: (context, constraints) => Stack(
                    fit: StackFit.expand,
                    children: List.generate(pages.length, (pageIndex) {
                      final isCurrent = pageIndex == index;
                      final isOutgoing = pageIndex == _outgoingIndex;
                      return AnimatedBuilder(
                        animation: _pageTransition,
                        child: pages[pageIndex],
                        builder: (context, child) {
                          final progress = Curves.easeOutCubic
                              .transform(_pageTransition.value);
                          final opacity = _outgoingIndex == null
                              ? (isCurrent ? 1.0 : 0.0)
                              : isCurrent
                                  ? progress
                                  : isOutgoing
                                      ? 1 - progress
                                      : 0.0;
                          final horizontalShift = isCurrent
                              ? (1 - progress) * constraints.maxWidth * .045
                              : isOutgoing
                                  ? -progress * constraints.maxWidth * .025
                                  : 0.0;
                          return Offstage(
                            offstage: !isCurrent && !isOutgoing,
                            child: TickerMode(
                              enabled: isCurrent,
                              child: IgnorePointer(
                                ignoring: !isCurrent,
                                child: Opacity(
                                  opacity: opacity.clamp(0.0, 1.0).toDouble(),
                                  child: Transform.translate(
                                      offset: Offset(horizontalShift, 0),
                                      child: child),
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    }),
                  )),
        ),
      ),
      bottomNavigationBar:
          _MandyNavigationBar(index: index, onSelect: _selectTab),
    );
  }

  @override
  void dispose() {
    _pageTransition.dispose();
    super.dispose();
  }
}

class _RecentChatsDrawer extends StatelessWidget {
  const _RecentChatsDrawer({
    required this.conversations,
    required this.onOpenChat,
    required this.onRetry,
    required this.name,
    required this.onOpenProfile,
  });

  final Stream<List<Map<String, dynamic>>> conversations;
  final ValueChanged<String?> onOpenChat;
  final VoidCallback onRetry, onOpenProfile;
  final String name;

  @override
  Widget build(BuildContext context) => Drawer(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('MANDY AI',
                          style: Theme.of(context).textTheme.titleLarge),
                    ),
                    IconButton(
                      tooltip: 'Close recent chats',
                      onPressed: () => Scaffold.of(context).closeDrawer(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: FilledButton.icon(
                  onPressed: () => onOpenChat(null),
                  icon: const Icon(Icons.edit_square),
                  label: const Text('New chat'),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
                child: Text('Recent chats',
                    style: TextStyle(
                        color: softPink, fontWeight: FontWeight.w700)),
              ),
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: conversations,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                          child: TextButton(
                        onPressed: onRetry,
                        child: const Text('Couldn’t load chats. Retry'),
                      ));
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final chats = snapshot.data!;
                    if (chats.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text('Your conversations will appear here.'),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      itemCount: chats.length,
                      itemBuilder: (context, index) {
                        final chat = chats[index];
                        final id = chat['id'] as String;
                        return ListTile(
                          key: ValueKey(id),
                          dense: true,
                          leading:
                              const Icon(Icons.chat_bubble_outline_rounded),
                          selected: id ==
                              FirebaseService.instance.currentConversationId,
                          selectedTileColor: pink.withOpacity(.13),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          title: Text(
                            chat['title']?.toString() ?? 'Conversation',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => onOpenChat(id),
                        );
                      },
                    );
                  },
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.account_circle_outlined, color: softPink),
                title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: const Text('Profile'),
                onTap: onOpenProfile,
              ),
            ],
          ),
        ),
      );
}

class _MandyNavigationBar extends StatelessWidget {
  const _MandyNavigationBar({required this.index, required this.onSelect});
  final int index;
  final ValueChanged<int> onSelect;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, 'Chat'),
    (Icons.mic_none_rounded, Icons.mic_rounded, 'Voice'),
    (Icons.favorite_border_rounded, Icons.favorite_rounded, 'Memory'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor.withOpacity(.94),
          border: Border(top: BorderSide(color: pink.withOpacity(.16))),
          boxShadow: [
            BoxShadow(
                color: pink.withOpacity(.055),
                blurRadius: 20,
                offset: const Offset(0, -5))
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 63,
            child: Row(
              children: List.generate(_items.length, (itemIndex) {
                final item = _items[itemIndex];
                final selected = index == itemIndex;
                return Expanded(
                  child: InkWell(
                    onTap: () => onSelect(itemIndex),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          width: selected ? 40 : 34,
                          height: 28,
                          decoration: BoxDecoration(
                            color: selected
                                ? pink.withOpacity(.15)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            transitionBuilder: (child, animation) =>
                                ScaleTransition(
                              scale: Tween<double>(begin: .75, end: 1)
                                  .animate(animation),
                              child: FadeTransition(
                                  opacity: animation, child: child),
                            ),
                            child: Icon(
                              selected ? item.$2 : item.$1,
                              key: ValueKey(selected),
                              color: selected ? pink : Colors.white70,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          style: TextStyle(
                              color: selected ? softPink : Colors.white60,
                              fontSize: selected ? 9.5 : 9,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w400),
                          child: Text(item.$3),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      );
}
