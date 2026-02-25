import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../services/storage_service.dart';
import '../models/prompt_preset.dart';
import '../services/prompt_builder.dart';

class PromptPresetScreen extends StatefulWidget {
  const PromptPresetScreen({super.key});

  @override
  State<PromptPresetScreen> createState() => _PromptPresetScreenState();
}

class _PromptPresetScreenState extends State<PromptPresetScreen> {
  late StorageService _storage;
  List<PromptPreset> _presets = [];
  String? _activeId;

  @override
  void initState() {
    super.initState();
    _storage = context.read<StorageService>();
    _loadPresets();
  }

  void _loadPresets() {
    setState(() {
      _presets = _storage.loadAllPromptPresets();
      _activeId = _storage.getActivePromptPresetId() ?? 'default';
    });
  }

  void _createNewPreset() {
    final newId = const Uuid().v4();
    final defaultPreset = PromptPreset.defaultPreset();
    final preset = PromptPreset(
      id: newId,
      name: '新預設設定',
      blockOrder: List.from(defaultPreset.blockOrder),
      blockEnabled: Map.from(defaultPreset.blockEnabled),
    );
    _storage.savePromptPreset(preset);
    _loadPresets();
    
    _openEditScreen(preset);
  }

  void _openEditScreen(PromptPreset preset) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PromptPresetEditScreen(preset: preset),
      ),
    );
    _loadPresets();
  }

  Future<void> _deletePreset(PromptPreset preset) async {
    if (preset.id == 'default') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('無法刪除預設設定')),
      );
      return;
    }
    await _storage.deletePromptPreset(preset.id);
    _loadPresets();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('提示詞引擎預設'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _createNewPreset,
          ),
        ],
      ),
      body: ListView.builder(
        itemCount: _presets.length,
        itemBuilder: (context, index) {
          final preset = _presets[index];
          final isActive = preset.id == _activeId;
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: isActive 
                  ? BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)
                  : BorderSide.none,
            ),
            child: ListTile(
              leading: Icon(
                isActive ? Icons.check_circle : Icons.circle_outlined,
                color: isActive ? Theme.of(context).colorScheme.primary : Colors.grey,
              ),
              title: Text(preset.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('包含 ${preset.blockOrder.where((b) => preset.blockEnabled[b] == true).length} 個啟用中的區塊'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, size: 20),
                    onPressed: () => _openEditScreen(preset),
                  ),
                  if (preset.id != 'default')
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                      onPressed: () => _deletePreset(preset),
                    ),
                ],
              ),
              onTap: () async {
                await _storage.saveActivePromptPresetId(preset.id);
                _loadPresets();
              },
            ),
          );
        },
      ),
    );
  }
}

class PromptPresetEditScreen extends StatefulWidget {
  final PromptPreset preset;

  const PromptPresetEditScreen({super.key, required this.preset});

  @override
  State<PromptPresetEditScreen> createState() => _PromptPresetEditScreenState();
}

class _PromptPresetEditScreenState extends State<PromptPresetEditScreen> {
  late TextEditingController _nameController;
  late List<PromptBlock> _blockOrder;
  late Map<PromptBlock, bool> _blockEnabled;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.preset.name);
    _blockOrder = List.from(widget.preset.blockOrder);
    _blockEnabled = Map.from(widget.preset.blockEnabled);
    
    // Ensure all PromptBlock enum values exist in the list
    for (var block in PromptBlock.values) {
      if (!_blockOrder.contains(block)) {
        _blockOrder.add(block);
      }
      if (!_blockEnabled.containsKey(block)) {
        _blockEnabled[block] = false;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    final updatedPreset = PromptPreset(
      id: widget.preset.id,
      name: _nameController.text.trim().isEmpty ? '未命名' : _nameController.text.trim(),
      blockOrder: _blockOrder,
      blockEnabled: _blockEnabled,
    );
    context.read<StorageService>().savePromptPreset(updatedPreset);
    Navigator.pop(context);
  }

  String _getBlockName(PromptBlock block) {
    switch (block) {
      case PromptBlock.systemPrompt:
        return '系統提示詞 (System Prompt)';
      case PromptBlock.personality:
        return '角色人格 (Personality)';
      case PromptBlock.scenario:
        return '世界場景 (Scenario)';
      case PromptBlock.memoryBank:
        return '長期記憶庫';
      case PromptBlock.worldBook:
        return '世界書設定插片 (Lorebook)';
      case PromptBlock.exampleDialogue:
        return '範例對話 (Mes Example)';
      case PromptBlock.chatHistory:
        return '對話歷史紀錄';
      case PromptBlock.authorsNote:
        return 'Author\'s Note (作者的叮嚀)';
    }
  }

  String _getBlockDescription(PromptBlock block) {
    switch (block) {
      case PromptBlock.systemPrompt:
        return '奠定 AI 基礎人格和應對方式';
      case PromptBlock.personality:
        return '角色的特質與描寫';
      case PromptBlock.scenario:
        return '角色處於的環境、時空背景設定';
      case PromptBlock.memoryBank:
        return '自動維護的動態記憶庫，包含使用者喜好資訊 (Anthropic 限定)';
      case PromptBlock.worldBook:
        return '自動掃描對話紀錄，命中關鍵字時插入背景設定';
      case PromptBlock.exampleDialogue:
        return '提供預期對話風格的 Few-shot 參考範例';
      case PromptBlock.chatHistory:
        return '上下文歷史紀錄，用於維持連貫對話';
      case PromptBlock.authorsNote:
        return '隱藏強指令，用於影響 AI 行為軌跡';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('編輯預設'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _save,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: '預設名稱',
                border: OutlineInputBorder(),
              ),
              enabled: widget.preset.id != 'default', // Cannot rename default
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '拖曳調整區塊順序 (順序會直接影響組成給 AI 看到的最終 Context)：',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
              ),
            ),
          ),
          Expanded(
            child: ReorderableListView.builder(
              itemCount: _blockOrder.length,
              onReorder: (oldIndex, newIndex) {
                setState(() {
                  if (newIndex > oldIndex) {
                    newIndex -= 1;
                  }
                  final item = _blockOrder.removeAt(oldIndex);
                  _blockOrder.insert(newIndex, item);
                });
              },
              itemBuilder: (context, index) {
                final block = _blockOrder[index];
                final isEnabled = _blockEnabled[block] ?? false;
                
                return Card(
                  key: ValueKey(block),
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: ReorderableDragStartListener(
                      index: index,
                      child: const Icon(Icons.drag_handle, color: Colors.grey),
                    ),
                    title: Text(
                      _getBlockName(block),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isEnabled ? Colors.black87 : Colors.grey,
                      ),
                    ),
                    subtitle: Text(
                      _getBlockDescription(block),
                      style: TextStyle(
                        color: isEnabled ? Colors.grey[700] : Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                    trailing: Switch(
                      value: isEnabled,
                      onChanged: (value) {
                        setState(() {
                          _blockEnabled[block] = value;
                        });
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
