import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../services/storage_service.dart';
import '../models/world_book_entry.dart';

class WorldBookScreen extends StatefulWidget {
  const WorldBookScreen({super.key});

  @override
  State<WorldBookScreen> createState() => _WorldBookScreenState();
}

class _WorldBookScreenState extends State<WorldBookScreen> {
  late StorageService _storage;
  List<WorldBookEntry> _entries = [];

  @override
  void initState() {
    super.initState();
    _storage = context.read<StorageService>();
    _loadEntries();
  }

  void _loadEntries() {
    setState(() {
      _entries = _storage.loadAllWorldBookEntries();
    });
  }

  void _createNewEntry() {
    final entry = WorldBookEntry(
      id: const Uuid().v4(),
      title: '新設定條目',
      content: '',
      keywords: [],
    );
    _openEditScreen(entry, isNew: true);
  }

  void _openEditScreen(WorldBookEntry entry, {bool isNew = false}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => WorldBookEditScreen(entry: entry, isNew: isNew),
      ),
    );
    _loadEntries();
  }

  Future<void> _deleteEntry(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('刪除條目'),
        content: const Text('確定要刪除這個設定條目嗎？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('刪除'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _storage.deleteWorldBookEntry(id);
      _loadEntries();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('世界書 (Lorebook)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _createNewEntry,
          ),
        ],
      ),
      body: _entries.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.library_books_outlined, size: 64, color: Colors.grey.withValues(alpha: 0.5)),
                    const SizedBox(height: 16),
                    Text(
                      '目前沒有任何設定條目',
                      style: TextStyle(color: Colors.grey.withValues(alpha: 0.8), fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '點擊右上角新增世界觀、名詞解釋或角色設定，AI 會在對話中提及關鍵字時自動參閱。',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(8.0),
              itemCount: _entries.length,
              itemBuilder: (context, index) {
                final entry = _entries[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ExpansionTile(
                    leading: Switch(
                      value: entry.isEnabled,
                      onChanged: (value) async {
                        entry.isEnabled = value;
                        await _storage.saveWorldBookEntry(entry);
                        _loadEntries();
                      },
                    ),
                    title: Text(
                      entry.title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: entry.isEnabled ? Colors.black87 : Colors.grey,
                      ),
                    ),
                    subtitle: Text(
                      '關鍵字: ${entry.keywords.isEmpty ? "無" : entry.keywords.join(", ")}',
                      style: TextStyle(
                        color: entry.isEnabled ? Colors.grey[700] : Colors.grey,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Divider(),
                            Text(
                              entry.content.isEmpty ? '內容為空' : entry.content,
                              style: TextStyle(
                                color: Colors.grey[800],
                                fontSize: 13,
                              ),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _deleteEntry(entry.id),
                                  icon: const Icon(Icons.delete_outline, size: 18),
                                  label: const Text('刪除'),
                                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  onPressed: () => _openEditScreen(entry),
                                  icon: const Icon(Icons.edit, size: 18),
                                  label: const Text('編輯條目'),
                                  style: ElevatedButton.styleFrom(
                                    elevation: 0,
                                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                    foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class WorldBookEditScreen extends StatefulWidget {
  final WorldBookEntry entry;
  final bool isNew;

  const WorldBookEditScreen({
    super.key,
    required this.entry,
    this.isNew = false,
  });

  @override
  State<WorldBookEditScreen> createState() => _WorldBookEditScreenState();
}

class _WorldBookEditScreenState extends State<WorldBookEditScreen> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late TextEditingController _keywordsController;
  bool _isEnabled = true;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.isNew ? '' : widget.entry.title);
    _contentController = TextEditingController(text: widget.entry.content);
    _keywordsController = TextEditingController(text: widget.entry.keywords.join(', '));
    _isEnabled = widget.entry.isEnabled;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _keywordsController.dispose();
    super.dispose();
  }

  void _save() {
    // Parse keywords (split by comma, trim whitespace, remove empties)
    final keywordsStr = _keywordsController.text;
    final keywordsList = keywordsStr
        .split(',')
        .map((k) => k.trim())
        .where((k) => k.isNotEmpty)
        .toList();

    final updatedEntry = WorldBookEntry(
      id: widget.entry.id,
      title: _titleController.text.trim().isEmpty ? '未命名條目' : _titleController.text.trim(),
      content: _contentController.text.trim(),
      keywords: keywordsList,
      isEnabled: _isEnabled,
    );

    context.read<StorageService>().saveWorldBookEntry(updatedEntry);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isNew ? '新增設定條目' : '編輯條目'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _save,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status Switch
            SwitchListTile(
              title: const Text('啟用此條目'),
              subtitle: const Text('關閉後將不會掃描或插入此設定'),
              value: _isEnabled,
              contentPadding: EdgeInsets.zero,
              onChanged: (value) {
                setState(() {
                  _isEnabled = value;
                });
              },
            ),
            const Divider(),
            const SizedBox(height: 16),
            
            // Title
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: '條目標題 (例：霍格華茲魔法學校)',
                helperText: '標題本身也會附加在設定前傳給 AI',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            
            // Keywords
            TextField(
              controller: _keywordsController,
              decoration: const InputDecoration(
                labelText: '觸發關鍵字 (用英文半形逗號 , 分隔)',
                helperText: '例：霍格華茲, 學校, hogwarts, 魔法學校',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            
            // Content
            TextField(
              controller: _contentController,
              maxLines: 12,
              decoration: const InputDecoration(
                labelText: '詳細設定與內容',
                alignLabelWithHint: true,
                helperText: '當對話歷史中出現了上面的任一關鍵字時，這段設定將被作為隱藏提示詞插入，AI 就能知道這項背景設定。',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
