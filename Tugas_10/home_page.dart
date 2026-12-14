import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class TodoRepository {
  TodoRepository({FirebaseAuth? auth, FirebaseFirestore? db})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  // path: users/{uid}/todos
  CollectionReference<Map<String, dynamic>> get _ref {
    final uid = _auth.currentUser!.uid;
    return _db.collection('users').doc(uid).collection('todos');
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchAll() {
    return _ref.orderBy('createdAt', descending: true).snapshots();
  }

  Future<void> add(String text) {
    return _ref.add({
      'task': text,
      'isDone': false,
      'createdAt': Timestamp.now(),
    });
  }

  Future<void> setDone(String id, bool value) {
    return _ref.doc(id).update({'isDone': value});
  }

  Future<void> rename(String id, String text) {
    return _ref.doc(id).update({'task': text});
  }

  Future<void> remove(String id) => _ref.doc(id).delete();

  Future<void> logout() => _auth.signOut();
}

class TodoPage extends StatefulWidget {
  const TodoPage({super.key});

  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  final _repo = TodoRepository();
  final _inputCtrl = TextEditingController();

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  void _onSubmit() {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    _repo.add(text);
    _inputCtrl.clear();
  }

  Future<void> _openEditDialog(String id, String currentText) async {
    final ctrl = TextEditingController(text: currentText);

    final newText = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah tugas'),
        content: TextField(controller: ctrl, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    ctrl.dispose();
    if (newText != null && newText.isNotEmpty) {
      _repo.rename(id, newText);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey.shade100,
      appBar: AppBar(
        title: const Text(
          'Daftar Tugas Anda',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: _repo.logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _HeaderBanner(),
            const SizedBox(height: 12),
            _InputBar(controller: _inputCtrl, onSubmit: _onSubmit),
            const SizedBox(height: 12),
            const Text(
              'Daftar tugas dan aktivitas kamu',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _repo.watchAll(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(child: Text('Error: ${snap.error}'));
                  }
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final items = snap.data!.docs;
                  if (items.isEmpty) {
                    return const Center(child: Text('Belum ada tugas nih'));
                  }

                  return ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, i) {
                      final item = items[i];
                      final data = item.data();
                      return _TodoTile(
                        text: data['task'] as String? ?? '',
                        isDone: data['isDone'] as bool? ?? false,
                        onToggle: (v) => _repo.setDone(item.id, v),
                        onEdit: () => _openEditDialog(
                          item.id,
                          data['task'] as String? ?? '',
                        ),
                        onDelete: () => _repo.remove(item.id),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderBanner extends StatelessWidget {
  const _HeaderBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.indigo,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.assignment, color: Colors.white),
        title: Text('Ini tugas kerjain, hei!',
            style: TextStyle(color: Colors.white)),
        subtitle: Text('Catat aktivitasmu di sini ya',
            style: TextStyle(color: Colors.white70)),
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({required this.controller, required this.onSubmit});

  final TextEditingController controller;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          children: [
            const Icon(Icons.edit_note),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                onSubmitted: (_) => onSubmit(),
                decoration: const InputDecoration(
                  hintText: 'Tulis tugas baru...',
                  border: InputBorder.none,
                ),
              ),
            ),
            IconButton(
              onPressed: onSubmit,
              icon: const Icon(Icons.add_circle, color: Colors.teal),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodoTile extends StatelessWidget {
  const _TodoTile({
    required this.text,
    required this.isDone,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final String text;
  final bool isDone;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Checkbox(
          value: isDone,
          activeColor: Colors.green,
          onChanged: (v) => onToggle(v ?? false),
        ),
        title: Text(
          text,
          style: TextStyle(
            decoration:
                isDone ? TextDecoration.lineThrough : TextDecoration.none,
            color: isDone ? Colors.grey : Colors.black87,
          ),
        ),
        onTap: onEdit,
        trailing: IconButton(
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
        ),
      ),
    );
  }
}