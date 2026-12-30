import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/mandy_ui.dart';

class MemoryScreen extends StatefulWidget {
  const MemoryScreen({super.key});
  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  final api = ApiService();
  List<Map<String, dynamic>> memories = [], shared = [];
  String userName = 'You';
  bool loading = true;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final results = await Future.wait(
          [api.getMemories(), api.getSharedKnowledge(), api.getProfile()]);
      if (!mounted) return;
      setState(() {
        memories = results[0] as List<Map<String, dynamic>>;
        shared = results[1] as List<Map<String, dynamic>>;
        userName =
            (results[2] as Map<String, dynamic>)['name']?.toString() ?? 'You';
        loading = false;
        error = null;
      });
    } catch (_) {
      if (mounted)
        setState(() {
          loading = false;
          error = 'Could not load memory. Check your connection and try again.';
        });
    }
  }

  Future<void> add() async {
    final content = TextEditingController();
    final category = TextEditingController(text: 'Personal');
    final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
                backgroundColor: panel2,
                title: const Text('Add a memory'),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: category,
                      decoration: const InputDecoration(labelText: 'Category')),
                  const SizedBox(height: 10),
                  TextField(
                      controller: content,
                      maxLines: 3,
                      decoration: const InputDecoration(
                          labelText: 'What should MANDY remember?'))
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Save'))
                ]));
    if (ok == true && content.text.trim().isNotEmpty) {
      try {
        await api.addMemory(content.text.trim(),
            category: category.text.trim().isEmpty
                ? 'Personal'
                : category.text.trim());
        await load();
      } catch (_) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not save memory.')));
      }
    }
    content.dispose();
    category.dispose();
  }

  Future<void> remove(String id) async {
    try {
      await api.deleteMemory(id);
      await load();
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not delete memory.')));
    }
  }

  void openShared(Map<String, dynamic> entry) => showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
              backgroundColor: panel2,
              title: Text(entry['category']?.toString() ?? 'MANDY reference'),
              content: SingleChildScrollView(
                  child: Text(entry['content']?.toString() ?? '')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'))
              ]));

  @override
  Widget build(BuildContext context) =>
      ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 26), children: [
        Row(children: [
          Icon(Icons.arrow_back_ios_new_rounded, color: softPink, size: 16),
          const SizedBox(width: 5),
          const Text('Memory', style: TextStyle(color: Colors.white70))
        ]),
        const SizedBox(height: 15),
        Icon(Icons.psychology_alt_rounded,
            color: Theme.of(context).colorScheme.primary, size: 29),
        const SizedBox(height: 5),
        const Text('Personal Memory',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 3),
        const Text('Things I remember about you',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 22),
        MandyPanel(
            padding: EdgeInsets.zero,
            child: ListTile(
                leading: Icon(Icons.person_outline_rounded, color: pink),
                title: const Text('Your Name',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(userName, style: TextStyle(color: softPink)))),
        const SizedBox(height: 9),
        if (loading)
          const Padding(
              padding: EdgeInsets.all(22),
              child: Center(child: CircularProgressIndicator())),
        if (error != null)
          Text(error!, style: const TextStyle(color: Colors.orangeAccent)),
        ...memories.map((memory) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: MandyPanel(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: Icon(Icons.favorite_border_rounded, color: pink),
                  title: Text(memory['content']?.toString() ?? '',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                  subtitle: Text(memory['category']?.toString() ?? 'Personal',
                      style: TextStyle(color: softPink, fontSize: 11)),
                  trailing: IconButton(
                      tooltip: 'Delete memory',
                      onPressed: () => remove(memory['id'].toString()),
                      icon: const Icon(Icons.delete_outline,
                          color: Colors.white54)),
                ),
              ),
            )),
        if (!loading && memories.isEmpty && error == null)
          const Padding(
              padding: EdgeInsets.symmetric(vertical: 15),
              child: Text('No personal memories saved yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54))),
        const SizedBox(height: 7),
        FilledButton.icon(
            onPressed: add,
            icon: const Icon(Icons.add),
            label: const Text('Add New Memory'),
            style: FilledButton.styleFrom(
                backgroundColor: pink,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13))),
        const SizedBox(height: 24),
        Row(children: [
          Icon(Icons.public_rounded, color: pink, size: 20),
          const SizedBox(width: 8),
          const Expanded(
              child: Text('Shared MANDY Knowledge',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)))
        ]),
        const SizedBox(height: 3),
        const Text('Reference information MANDY can use across all accounts.',
            style: TextStyle(color: Colors.white60, fontSize: 11)),
        const SizedBox(height: 10),
        if (shared.isEmpty && !loading)
          const Text('No shared references available.',
              style: TextStyle(color: Colors.white54)),
        ...shared.map((entry) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MandyPanel(
                padding: EdgeInsets.zero,
                child: ListTile(
                    leading: Icon(Icons.menu_book_outlined, color: pink),
                    title:
                        Text(entry['category']?.toString() ?? 'MANDY reference'),
                    subtitle: Text(
                        entry['source']?.toString() ??
                            'Available to all accounts',
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 10)),
                    trailing: Icon(Icons.chevron_right, color: softPink),
                    onTap: () => openShared(entry))))),
        TextButton.icon(
            onPressed: load,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh')),
      ]);
}
