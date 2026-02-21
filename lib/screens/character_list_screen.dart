import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../models/character_card.dart';
import '../services/storage_service.dart';

class CharacterListScreen extends StatefulWidget {
  const CharacterListScreen({super.key});

  @override
  State<CharacterListScreen> createState() => _CharacterListScreenState();
}

class _CharacterListScreenState extends State<CharacterListScreen> {
  List<CharacterCard> _characters = [];
  String? _activeId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final storage = context.read<StorageService>();
    setState(() {
      _characters = storage.loadAllCharacters();
      _activeId = storage.getActiveCharacterId();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0EB),
      appBar: AppBar(
        title: const Text('角色卡'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF1A1A1A),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: '新建角色卡',
            onPressed: () => _editCharacter(null),
          ),
        ],
      ),
      body: Column(
        children: [
          // Active character indicator
          if (_activeId != null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.person, size: 18, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '當前角色：${_characters.firstWhere((c) => c.id == _activeId, orElse: () => CharacterCard(name: '未知')).name}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () async {
                      await context.read<StorageService>().setActiveCharacter(null);
                      _load();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('已取消角色卡'), duration: Duration(seconds: 1)),
                        );
                      }
                    },
                    child: Text(
                      '取消',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Character list
          Expanded(
            child: _characters.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _characters.length,
                    itemBuilder: (context, index) => _buildCard(_characters[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_outline, size: 64, color: Colors.black.withValues(alpha: 0.2)),
          const SizedBox(height: 16),
          Text(
            '還沒有角色卡',
            style: TextStyle(fontSize: 16, color: Colors.black.withValues(alpha: 0.4)),
          ),
          const SizedBox(height: 8),
          Text(
            '點擊右上角 ＋ 創建角色卡',
            style: TextStyle(fontSize: 13, color: Colors.black.withValues(alpha: 0.3)),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(CharacterCard card) {
    final isActive = card.id == _activeId;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isActive ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isActive
            ? Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.4), width: 1.5)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _activateCharacter(card),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Avatar
                _buildAvatar(card),
                const SizedBox(width: 14),
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              card.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                          ),
                          if (isActive)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                '使用中',
                                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500),
                              ),
                            ),
                        ],
                      ),
                      if (card.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          card.description,
                          style: TextStyle(
                            fontSize: 13,
                            color: const Color(0xFF1A1A1A).withValues(alpha: 0.5),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                // Actions
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, color: Colors.black.withValues(alpha: 0.3)),
                  onSelected: (action) {
                    if (action == 'edit') _editCharacter(card);
                    if (action == 'delete') _deleteCharacter(card);
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'edit', child: Text('編輯')),
                    const PopupMenuItem(value: 'delete', child: Text('刪除', style: TextStyle(color: Colors.red))),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(CharacterCard card) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
      ),
      child: card.avatarPath != null && File(card.avatarPath!).existsSync()
          ? ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.file(File(card.avatarPath!), fit: BoxFit.cover),
            )
          : Center(
              child: Text(
                card.name.isNotEmpty ? card.name[0].toUpperCase() : '?',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
    );
  }

  void _activateCharacter(CharacterCard card) async {
    final storage = context.read<StorageService>();
    if (_activeId == card.id) {
      // Deactivate
      await storage.setActiveCharacter(null);
    } else {
      await storage.setActiveCharacter(card.id);
    }
    _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_activeId == card.id ? '已取消角色卡' : '已啟用「${card.name}」'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  void _editCharacter(CharacterCard? card) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => CharacterEditScreen(character: card)),
    );
    if (result == true) _load();
  }

  void _deleteCharacter(CharacterCard card) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('刪除角色卡'),
        content: Text('確定要刪除「${card.name}」嗎？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<StorageService>().deleteCharacter(card.id);
              _load();
            },
            child: const Text('刪除'),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════
// Character Edit Screen
// ═══════════════════════════════════════════
class CharacterEditScreen extends StatefulWidget {
  final CharacterCard? character;
  const CharacterEditScreen({super.key, this.character});

  @override
  State<CharacterEditScreen> createState() => _CharacterEditScreenState();
}

class _CharacterEditScreenState extends State<CharacterEditScreen> {
  late TextEditingController _nameController;
  late TextEditingController _descController;
  late TextEditingController _sysPromptController;
  late TextEditingController _firstMsgController;
  String? _avatarPath;
  bool _isNew = false;

  @override
  void initState() {
    super.initState();
    _isNew = widget.character == null;
    _nameController = TextEditingController(text: widget.character?.name ?? '');
    _descController = TextEditingController(text: widget.character?.description ?? '');
    _sysPromptController = TextEditingController(text: widget.character?.systemPrompt ?? '');
    _firstMsgController = TextEditingController(text: widget.character?.firstMessage ?? '');
    _avatarPath = widget.character?.avatarPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _sysPromptController.dispose();
    _firstMsgController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0EB),
      appBar: AppBar(
        title: Text(_isNew ? '新建角色卡' : '編輯角色卡'),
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
          // Avatar
          Center(
            child: GestureDetector(
              onTap: _pickAvatar,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                    width: 2,
                  ),
                ),
                child: _avatarPath != null && File(_avatarPath!).existsSync()
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Image.file(File(_avatarPath!), fit: BoxFit.cover),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.camera_alt_outlined,
                              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5), size: 28),
                          const SizedBox(height: 2),
                          Text('頭像',
                              style: TextStyle(
                                  fontSize: 10, color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5))),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          _buildField('角色名稱', _nameController, Icons.person_outline, hint: '例如：Alice'),
          const SizedBox(height: 12),
          _buildField('簡短描述', _descController, Icons.description_outlined, hint: '簡單介紹這個角色'),
          const SizedBox(height: 12),
          _buildMultilineField('系統提示詞', _sysPromptController, hint: '角色的完整設定和行為指南...'),
          const SizedBox(height: 12),
          _buildMultilineField('開場白', _firstMsgController, hint: '角色的第一句話（新對話時自動發送）'),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller, IconData icon, {String? hint}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildMultilineField(String label, TextEditingController controller, {String? hint}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: TextField(
        controller: controller,
        maxLines: 6,
        minLines: 3,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          alignLabelWithHint: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }

  void _pickAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 512);
    if (picked != null) {
      final appDir = await getApplicationDocumentsDirectory();
      final avatarDir = Directory('${appDir.path}/character_avatars');
      if (!await avatarDir.exists()) await avatarDir.create(recursive: true);
      final newPath = '${avatarDir.path}/${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(picked.path).copy(newPath);
      setState(() => _avatarPath = newPath);
    }
  }

  void _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('請填寫角色名稱')),
      );
      return;
    }

    final card = widget.character ?? CharacterCard(name: name);
    card.name = name;
    card.description = _descController.text.trim();
    card.systemPrompt = _sysPromptController.text.trim();
    card.firstMessage = _firstMsgController.text.trim();
    card.avatarPath = _avatarPath;

    await context.read<StorageService>().saveCharacter(card);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已保存「$name」'), duration: const Duration(seconds: 1)),
      );
      Navigator.pop(context, true);
    }
  }
}
