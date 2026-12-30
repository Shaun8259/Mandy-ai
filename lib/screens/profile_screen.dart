import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/firebase_service.dart';
import '../theme.dart';
import '../widgets/mandy_ui.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.onSignOut,
    required this.onOpenSettings,
    required this.name,
    required this.email,
    required this.bio,
  });
  final VoidCallback onSignOut;
  final VoidCallback onOpenSettings;
  final String name, email, bio;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> _editProfile() async {
    final saved = await Navigator.of(context).push<bool>(MandyPageRoute<bool>(
      builder: (_) => _EditProfileScreen(name: widget.name, bio: widget.bio),
    ));
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated.')),
      );
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
                backgroundColor: panel2,
                title: const Text('Delete your account?'),
                content: const Text(
                    'This permanently deletes your account, conversations, and saved memories.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Delete account'))
                ]));
    if (confirmed != true || !mounted) return;
    try {
      await ApiService().deleteAccount();
      widget.onSignOut();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not delete your account: $error')));
    }
  }

  @override
  Widget build(BuildContext context) =>
      ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 28), children: [
        Row(children: [
          Icon(Icons.arrow_back_ios_new_rounded,
              color: Theme.of(context).colorScheme.secondary, size: 16),
          const SizedBox(width: 5),
          const Text('Profile', style: TextStyle(color: Colors.white70)),
          const Spacer(),
          MandyIconButton(
              icon: Icons.settings_outlined, onTap: widget.onOpenSettings)
        ]),
        const SizedBox(height: 14),
        MandyPanel(
            glow: true,
            padding: const EdgeInsets.fromLTRB(14, 15, 14, 16),
            child: Column(children: [
              Row(children: [
                Expanded(
                    child: _PortraitCard(
                        asset: 'assets/images/mandy_original.webp',
                        title: 'MANDY',
                        detail: 'Your AI companion')),
                const SizedBox(width: 10),
                Expanded(
                    child: _PortraitCard(
                        asset: 'assets/images/boyfriend_original.webp',
                        title: widget.name,
                        detail: 'Character profile',
                        boy: true))
              ]),
              const SizedBox(height: 12),
              Icon(Icons.favorite, color: pink, size: 23),
              const Text('In a Relationship',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              Text('My special one… 💗',
                  style: TextStyle(color: softPink, fontSize: 12)),
            ])),
        const SizedBox(height: 17),
        const Text('Your MANDY',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 9),
        _InfoTile(
            icon: Icons.favorite_border_rounded,
            title: 'Relationship',
            detail: 'A fictional character story'),
        _InfoTile(
            icon: Icons.auto_awesome,
            title: 'Assistant',
            detail: 'Chat, voice and shared MANDY knowledge'),
        MandyPanel(
          padding: EdgeInsets.zero,
          child: ListTile(
            leading: Icon(Icons.person_outline_rounded, color: pink),
            title: Text(widget.name),
            subtitle: widget.email.isEmpty ? null : Text(widget.email),
            trailing: Icon(Icons.edit_outlined, color: softPink),
            onTap: _editProfile,
          ),
        ),
        if (widget.bio.isNotEmpty) ...[
          const SizedBox(height: 8),
          _InfoTile(
              icon: Icons.notes_rounded,
              title: 'About you',
              detail: widget.bio),
        ],
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _editProfile,
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Edit profile'),
        ),
        const SizedBox(height: 16),
        MandyPanel(
            padding: EdgeInsets.zero,
            child: ListTile(
                leading: Icon(Icons.palette_outlined, color: pink),
                title: const Text('Settings'),
                subtitle: Text(
                    '${mandyPalette.name} · Voice · Language · Memory',
                    style:
                        const TextStyle(color: Colors.white60, fontSize: 11)),
                trailing: Icon(Icons.chevron_right, color: softPink),
                onTap: widget.onOpenSettings)),
        const SizedBox(height: 18),
        OutlinedButton.icon(
            onPressed: widget.onSignOut,
            icon: const Icon(Icons.logout),
            label: const Text('Sign out')),
        const SizedBox(height: 7),
        TextButton(
            onPressed: _deleteAccount,
            child: const Text('Delete my account',
                style: TextStyle(color: Colors.redAccent))),
        const SizedBox(height: 8),
        const Text(
            'MANDY is an AI assistant. The character relationship is fictional.',
            style: TextStyle(color: Colors.white54, fontSize: 11),
            textAlign: TextAlign.center),
      ]);
}

class _EditProfileScreen extends StatefulWidget {
  const _EditProfileScreen({required this.name, required this.bio});
  final String name, bio;

  @override
  State<_EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<_EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.name);
  late final _bio = TextEditingController(text: widget.bio);
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await FirebaseService.instance.updateProfile(
        name: _name.text,
        bio: _bio.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error =
            'Could not save your profile. Check your connection and try again.';
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Edit profile')),
        body: SafeArea(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                TextFormField(
                  controller: _name,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: 'Display name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter your display name.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bio,
                  enabled: !_saving,
                  maxLength: 200,
                  minLines: 3,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration:
                      const InputDecoration(labelText: 'Bio (optional)'),
                ),
                if (_error != null)
                  Text(_error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Saving…' : 'Save changes'),
                ),
              ],
            ),
          ),
        ),
      );
}

class _PortraitCard extends StatelessWidget {
  const _PortraitCard(
      {required this.asset,
      required this.title,
      required this.detail,
      this.boy = false});
  final String asset, title, detail;
  final bool boy;
  @override
  Widget build(BuildContext context) => Column(children: [
        Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: pink.withOpacity(.5)),
                boxShadow: [
                  BoxShadow(color: pink.withOpacity(.12), blurRadius: 15)
                ]),
            child: ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: Image.asset(asset,
                    fit: BoxFit.cover, alignment: const Alignment(0, -.83)))),
        const SizedBox(height: 7),
        Text(title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        Text(detail,
            style: const TextStyle(color: Colors.white54, fontSize: 10))
      ]);
}

class _InfoTile extends StatelessWidget {
  const _InfoTile(
      {required this.icon, required this.title, required this.detail});
  final IconData icon;
  final String title, detail;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MandyPanel(
          padding: EdgeInsets.zero,
          child: ListTile(
              leading: Icon(icon, color: pink),
              title: Text(title,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(detail,
                  style:
                      const TextStyle(color: Colors.white60, fontSize: 11)))));
}
