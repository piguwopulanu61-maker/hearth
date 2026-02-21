import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/api_profile.dart';
import '../services/storage_service.dart';

class ApiProfilesScreen extends StatefulWidget {
  const ApiProfilesScreen({super.key});

  @override
  State<ApiProfilesScreen> createState() => _ApiProfilesScreenState();
}

class _ApiProfilesScreenState extends State<ApiProfilesScreen> {
  List<ApiProfile> _profiles = [];

  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }

  void _loadProfiles() {
    final storage = context.read<StorageService>();
    setState(() {
      _profiles = storage.loadAllProfiles();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0EB),
      appBar: AppBar(
        title: const Text('API 方案'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF1A1A1A),
        actions: [
          // Save current as new profile
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: '將當前設定儲存為方案',
            onPressed: _saveCurrentAsProfile,
          ),
        ],
      ),
      body: _profiles.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _profiles.length,
              itemBuilder: (context, index) => _buildProfileCard(_profiles[index]),
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.dns_outlined, size: 64, color: Colors.black.withValues(alpha: 0.2)),
          const SizedBox(height: 16),
          Text(
            '還沒有保存任何 API 方案',
            style: TextStyle(
              fontSize: 16,
              color: Colors.black.withValues(alpha: 0.4),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '點擊右上角 ＋ 將當前設定儲存為方案',
            style: TextStyle(
              fontSize: 13,
              color: Colors.black.withValues(alpha: 0.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard(ApiProfile profile) {
    final formatIcon = {
      'anthropic': '🟠',
      'openai': '🟢',
      'google': '🔵',
    }[profile.apiFormat] ?? '⚪';

    final formatLabel = {
      'anthropic': 'Anthropic',
      'openai': 'OpenAI',
      'google': 'Google',
    }[profile.apiFormat] ?? profile.apiFormat;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
          onTap: () => _applyProfile(profile),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Format icon
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(formatIcon, style: const TextStyle(fontSize: 22)),
                  ),
                ),
                const SizedBox(width: 14),
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$formatLabel · ${profile.modelName.isNotEmpty ? profile.modelName : "未設定模型"}',
                        style: TextStyle(
                          fontSize: 13,
                          color: const Color(0xFF1A1A1A).withValues(alpha: 0.5),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Actions
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, color: Colors.black.withValues(alpha: 0.3)),
                  onSelected: (action) {
                    if (action == 'edit') _editProfile(profile);
                    if (action == 'delete') _deleteProfile(profile);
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

  void _saveCurrentAsProfile() {
    final nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('儲存當前設定'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: '方案名稱',
            hintText: '例如：Claude Sonnet 本地',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx);
              await context.read<StorageService>().saveCurrentAsProfile(name);
              _loadProfiles();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('已儲存方案「$name」'), duration: const Duration(seconds: 1)),
                );
              }
            },
            child: const Text('儲存'),
          ),
        ],
      ),
    );
  }

  void _applyProfile(ApiProfile profile) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('套用方案'),
        content: Text('確定要套用「${profile.name}」的 API 設定嗎？\n\n這會覆蓋當前的 API 設定。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<StorageService>().applyProfile(profile);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('已套用「${profile.name}」'), duration: const Duration(seconds: 1)),
                );
                Navigator.pop(context); // Return to settings to see the change
              }
            },
            child: const Text('套用'),
          ),
        ],
      ),
    );
  }

  void _editProfile(ApiProfile profile) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => _EditProfileScreen(profile: profile)),
    );
    if (result == true) _loadProfiles();
  }

  void _deleteProfile(ApiProfile profile) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('刪除方案'),
        content: Text('確定要刪除「${profile.name}」嗎？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<StorageService>().deleteProfile(profile.id);
              _loadProfiles();
            },
            child: const Text('刪除'),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════
// Edit Profile Screen
// ═══════════════════════════════════════════
class _EditProfileScreen extends StatefulWidget {
  final ApiProfile profile;
  const _EditProfileScreen({required this.profile});

  @override
  State<_EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<_EditProfileScreen> {
  late TextEditingController _nameController;
  late TextEditingController _baseUrlController;
  late TextEditingController _apiPathController;
  late TextEditingController _modelNameController;
  late TextEditingController _apiKeyController;
  late String _apiFormat;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.name);
    _baseUrlController = TextEditingController(text: widget.profile.baseUrl);
    _apiPathController = TextEditingController(text: widget.profile.apiPath);
    _modelNameController = TextEditingController(text: widget.profile.modelName);
    _apiKeyController = TextEditingController();
    _apiFormat = widget.profile.apiFormat;
    _loadApiKey();
  }

  void _loadApiKey() async {
    final key = await context.read<StorageService>().getProfileApiKey(widget.profile.id);
    if (key != null && mounted) {
      setState(() => _apiKeyController.text = key);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _baseUrlController.dispose();
    _apiPathController.dispose();
    _modelNameController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0EB),
      appBar: AppBar(
        title: const Text('編輯方案'),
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
          _buildField('方案名稱', _nameController, Icons.label_outline),
          const SizedBox(height: 12),

          // API Format dropdown
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: DropdownButtonFormField<String>(
              value: _apiFormat,
              decoration: const InputDecoration(
                labelText: 'API 格式',
                border: InputBorder.none,
                icon: Icon(Icons.api),
              ),
              items: const [
                DropdownMenuItem(value: 'anthropic', child: Text('Anthropic')),
                DropdownMenuItem(value: 'openai', child: Text('OpenAI')),
                DropdownMenuItem(value: 'google', child: Text('Google')),
              ],
              onChanged: (v) => setState(() => _apiFormat = v!),
            ),
          ),
          const SizedBox(height: 12),

          _buildField('Base URL', _baseUrlController, Icons.link, hint: 'https://api.anthropic.com'),
          const SizedBox(height: 12),
          _buildField('API Path', _apiPathController, Icons.route, hint: '/v1/messages'),
          const SizedBox(height: 12),
          _buildField('模型名稱', _modelNameController, Icons.memory, hint: 'claude-sonnet-4-20250514'),
          const SizedBox(height: 12),
          _buildField('API Key', _apiKeyController, Icons.key, obscure: true),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller, IconData icon, {String? hint, bool obscure = false}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }

  void _save() async {
    final profile = widget.profile;
    profile.name = _nameController.text.trim();
    profile.apiFormat = _apiFormat;
    profile.baseUrl = _baseUrlController.text.trim();
    profile.apiPath = _apiPathController.text.trim();
    profile.modelName = _modelNameController.text.trim();
    profile.apiKey = _apiKeyController.text.trim();

    await context.read<StorageService>().saveProfile(profile);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已保存'), duration: Duration(seconds: 1)),
      );
      Navigator.pop(context, true);
    }
  }
}
