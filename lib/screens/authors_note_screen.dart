import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/storage_service.dart';

class AuthorsNoteScreen extends StatefulWidget {
  const AuthorsNoteScreen({super.key});

  @override
  State<AuthorsNoteScreen> createState() => _AuthorsNoteScreenState();
}

class _AuthorsNoteScreenState extends State<AuthorsNoteScreen> {
  late TextEditingController _noteController;
  late int _depth;
  late bool _enabled;

  @override
  void initState() {
    super.initState();
    final storage = context.read<StorageService>();
    _noteController = TextEditingController(text: storage.getAuthorsNote());
    _depth = storage.getAuthorsNoteDepth();
    _enabled = storage.getAuthorsNoteEnabled();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0EB),
      appBar: AppBar(
        title: const Text("Author's Note"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF1A1A1A),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('保存', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Enable toggle
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
              ],
            ),
            child: SwitchListTile(
              title: const Text('啟用 Author\'s Note'),
              subtitle: const Text('自動插入到對話上下文中'),
              value: _enabled,
              onChanged: (v) => setState(() => _enabled = v),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),

          // Note content
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
              ],
            ),
            child: TextField(
              controller: _noteController,
              maxLines: 8,
              minLines: 4,
              enabled: _enabled,
              decoration: InputDecoration(
                labelText: '內容',
                hintText: '例如：[風格：文藝、細膩。場景：夜晚，下雨]',
                alignLabelWithHint: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Insertion depth
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('插入深度', style: TextStyle(fontWeight: FontWeight.w500)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$_depth',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '從最新消息往回數第 $_depth 條消息處插入',
                  style: TextStyle(fontSize: 12, color: Colors.black.withValues(alpha: 0.4)),
                ),
                Slider(
                  value: _depth.toDouble(),
                  min: 0,
                  max: 10,
                  divisions: 10,
                  onChanged: _enabled ? (v) => setState(() => _depth = v.round()) : null,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Help text
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              "Author's Note 會作為一條隱藏的系統消息插入到對話上下文中，"
              "影響 AI 的回應風格和內容方向。插入深度決定了它出現的位置。",
              style: TextStyle(fontSize: 12, color: Colors.black.withValues(alpha: 0.4)),
            ),
          ),
        ],
      ),
    );
  }

  void _save() async {
    final storage = context.read<StorageService>();
    await storage.saveAuthorsNote(_noteController.text.trim());
    await storage.saveAuthorsNoteDepth(_depth);
    await storage.saveAuthorsNoteEnabled(_enabled);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已保存'), duration: Duration(seconds: 1)),
      );
      Navigator.pop(context);
    }
  }
}
