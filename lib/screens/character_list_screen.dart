import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../models/character_card.dart';
import '../services/storage_service.dart';
import '../utils/png_metadata_reader.dart';
import 'memory_screen.dart';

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
          PopupMenuButton<String>(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: '新增/匯入角色卡',
            onSelected: (action) {
              if (action == 'new') {
                _editCharacter(null);
              } else if (action == 'import_png') {
                _importFromPng();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'new', child: Text('新建角色卡 (空白)')),
              const PopupMenuItem(value: 'import_png', child: Text('從 PNG 圖片匯入 (TavernCard)')),
            ],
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
                    if (action == 'memory') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MemoryScreen(characterId: card.id),
                        ),
                      );
                    }
                    if (action == 'edit') _editCharacter(card);
                    if (action == 'delete') _deleteCharacter(card);
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'memory', child: Text('查看專屬記憶')),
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

  void _importFromPng() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile == null) return;
    
    final file = File(pickedFile.path);
    final card = await PngMetadataReader.readCharacterCard(file);
    
    if (mounted) {
      if (card == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('讀取失敗：這張圖片中沒有 TavernCard (chara) 資料。')),
        );
      } else {
        // Save the image as the avatar for this imported card
        final appDir = await getApplicationDocumentsDirectory();
        final avatarDir = Directory('${appDir.path}/character_avatars');
        if (!await avatarDir.exists()) await avatarDir.create(recursive: true);
        final newPath = '${avatarDir.path}/${DateTime.now().millisecondsSinceEpoch}.png';
        await file.copy(newPath);
        card.avatarPath = newPath;
        
        await context.read<StorageService>().saveCharacter(card);
        _load();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('成功匯入卡片：「${card.name}」')),
        );
      }
    }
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
  late TextEditingController _personalityController;
  late TextEditingController _scenarioController;
  late TextEditingController _mesExampleController;
  late TextEditingController _creatorNotesController;
  late TextEditingController _postHistoryInstructionsController;
  late TextEditingController _alternateGreetingsController;
  late TextEditingController _tagsController;

  String? _avatarPath;
  bool _isNew = false;

  @override
  void initState() {
    super.initState();
    _isNew = widget.character == null;
    final char = widget.character;
    
    _nameController = TextEditingController(text: char?.name ?? '');
    _descController = TextEditingController(text: char?.description ?? '');
    _sysPromptController = TextEditingController(text: char?.systemPrompt ?? '');
    _firstMsgController = TextEditingController(text: char?.firstMessage ?? '');
    _personalityController = TextEditingController(text: char?.personality ?? '');
    _scenarioController = TextEditingController(text: char?.scenario ?? '');
    _mesExampleController = TextEditingController(text: char?.mesExample ?? '');
    _creatorNotesController = TextEditingController(text: char?.creatorNotes ?? '');
    _postHistoryInstructionsController = TextEditingController(text: char?.postHistoryInstructions ?? '');
    
    // Convert arrays back to text representation for editing
    _alternateGreetingsController = TextEditingController(text: char?.alternateGreetings.join('\n\n---\n\n') ?? '');
    _tagsController = TextEditingController(text: char?.tags.join(', ') ?? '');

    _avatarPath = char?.avatarPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _sysPromptController.dispose();
    _firstMsgController.dispose();
    _personalityController.dispose();
    _scenarioController.dispose();
    _mesExampleController.dispose();
    _creatorNotesController.dispose();
    _postHistoryInstructionsController.dispose();
    _alternateGreetingsController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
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
          bottom: const TabBar(
            labelColor: Color(0xFF1A1A1A),
            unselectedLabelColor: Colors.grey,
            indicatorColor: Color(0xFF1A1A1A),
            tabs: [
              Tab(text: '基礎'),
              Tab(text: '設定'),
              Tab(text: '進階'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Basic
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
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
                _buildField('簡短描述', _descController, Icons.description_outlined, hint: '簡單介紹角色，會顯示在列表上'),
                const SizedBox(height: 12),
                _buildMultilineField('開場白 (First Message)', _firstMsgController, hint: '開始一段新對話時，角色主動發送的第一句話。'),
                const SizedBox(height: 32),
              ],
            ),
            
            // Tab 2: Definitions
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildMultilineField('人格特質 (Personality)', _personalityController, hint: '角色的性格、外貌、說話方式等...'),
                const SizedBox(height: 12),
                _buildMultilineField('場景 (Scenario)', _scenarioController, hint: '當前所在的世界觀、時間、空間背景...'),
                const SizedBox(height: 12),
                _buildMultilineField('系統提示詞 (System Prompt)', _sysPromptController, hint: '發給 AI 的最高層級系統指令，可選填。'),
                const SizedBox(height: 12),
                _buildMultilineField('範例對話 (Mes Example)', _mesExampleController, hint: '<START>\n{{user}}: 你好嗎？\n{{char}}: [微笑] 我很好，謝謝。', lines: 8),
                const SizedBox(height: 32),
              ],
            ),
            
            // Tab 3: Advanced
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildField('標籤 (Tags)', _tagsController, Icons.tag, hint: '用逗號分隔，如：原創, 魔法, 少女'),
                const SizedBox(height: 12),
                _buildMultilineField('作者備註 (Creator Notes)', _creatorNotesController, hint: '寫給下載這張卡片的人看的筆記 (不會發送給 AI)。'),
                const SizedBox(height: 12),
                _buildMultilineField('歷史指示 (Post History Instructions)', _postHistoryInstructionsController, hint: '會安插在聊天記錄最末端的強烈指令（如：請確保用第三人稱描寫心理活動）。'),
                const SizedBox(height: 12),
                _buildMultilineField('多重開場白 (Alternate Greetings)', _alternateGreetingsController, hint: '多套不同的開局選項！\n請用「---」來分隔每個開場白。', lines: 8),
                const SizedBox(height: 32),
              ],
            ),
          ],
        ),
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

  Widget _buildMultilineField(String label, TextEditingController controller, {String? hint, int lines = 6}) {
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
        maxLines: lines,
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
    card.personality = _personalityController.text.trim();
    card.scenario = _scenarioController.text.trim();
    card.mesExample = _mesExampleController.text.trim();
    card.creatorNotes = _creatorNotesController.text.trim();
    card.postHistoryInstructions = _postHistoryInstructionsController.text.trim();
    
    // Parse arrays
    card.tags = _tagsController.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    
    // Parse alternate greetings separated by "---"
    final rawGreetings = _alternateGreetingsController.text.split(RegExp(r'\n+---\n+'));
    card.alternateGreetings = rawGreetings.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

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
