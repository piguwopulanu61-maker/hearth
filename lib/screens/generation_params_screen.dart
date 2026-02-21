import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/storage_service.dart';

class GenerationParamsScreen extends StatefulWidget {
  const GenerationParamsScreen({super.key});

  @override
  State<GenerationParamsScreen> createState() => _GenerationParamsScreenState();
}

class _GenerationParamsScreenState extends State<GenerationParamsScreen> {
  double _temperature = 0.7;
  double _topP = 0.95;
  int _topK = 40;
  int _maxTokens = 4096;
  double _frequencyPenalty = 0.0;
  double _presencePenalty = 0.0;
  String _apiFormat = 'anthropic';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    final storage = context.read<StorageService>();
    setState(() {
      _temperature = storage.getTemperature();
      _topP = storage.getTopP();
      _topK = storage.getTopK();
      _maxTokens = storage.getMaxTokens();
      _frequencyPenalty = storage.getFrequencyPenalty();
      _presencePenalty = storage.getPresencePenalty();
      _apiFormat = storage.getApiFormat();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0EB),
      appBar: AppBar(
        title: const Text('生成參數'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF1A1A1A),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Info card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '調整這些參數會影響模型的輸出風格。不確定的話保持預設即可。',
                    style: TextStyle(
                      color: const Color(0xFF1A1A1A).withValues(alpha: 0.6),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Temperature
          _buildParamCard(
            title: 'Temperature',
            subtitle: '越高越隨機有創意，越低越穩定可預測',
            value: _temperature,
            min: 0.0,
            max: 2.0,
            divisions: 40,
            displayValue: _temperature.toStringAsFixed(2),
            onChanged: (v) {
              setState(() => _temperature = v);
              context.read<StorageService>().saveTemperature(v);
            },
          ),

          // Top P
          _buildParamCard(
            title: 'Top P',
            subtitle: '核取樣：只考慮累積機率前 P% 的 token',
            value: _topP,
            min: 0.0,
            max: 1.0,
            divisions: 20,
            displayValue: _topP.toStringAsFixed(2),
            onChanged: (v) {
              setState(() => _topP = v);
              context.read<StorageService>().saveTopP(v);
            },
          ),

          // Top K (Anthropic & Google only)
          if (_apiFormat != 'openai')
            _buildParamCard(
              title: 'Top K',
              subtitle: '只考慮機率最高的 K 個 token（Anthropic/Google）',
              value: _topK.toDouble(),
              min: 1,
              max: 100,
              divisions: 99,
              displayValue: _topK.toString(),
              onChanged: (v) {
                setState(() => _topK = v.round());
                context.read<StorageService>().saveTopK(v.round());
              },
            ),

          // Max Tokens
          _buildParamCard(
            title: 'Max Tokens',
            subtitle: '模型單次最大輸出長度',
            value: _maxTokens.toDouble(),
            min: 256,
            max: 16384,
            divisions: 63,
            displayValue: _maxTokens.toString(),
            onChanged: (v) {
              setState(() => _maxTokens = (v / 256).round() * 256);
              context.read<StorageService>().saveMaxTokens(_maxTokens);
            },
          ),

          // Frequency Penalty (OpenAI only)
          if (_apiFormat == 'openai')
            _buildParamCard(
              title: 'Frequency Penalty',
              subtitle: '重複懲罰：降低已出現 token 的機率',
              value: _frequencyPenalty,
              min: -2.0,
              max: 2.0,
              divisions: 40,
              displayValue: _frequencyPenalty.toStringAsFixed(2),
              onChanged: (v) {
                setState(() => _frequencyPenalty = v);
                context.read<StorageService>().saveFrequencyPenalty(v);
              },
            ),

          // Presence Penalty (OpenAI only)
          if (_apiFormat == 'openai')
            _buildParamCard(
              title: 'Presence Penalty',
              subtitle: '存在懲罰：鼓勵模型談論新話題',
              value: _presencePenalty,
              min: -2.0,
              max: 2.0,
              divisions: 40,
              displayValue: _presencePenalty.toStringAsFixed(2),
              onChanged: (v) {
                setState(() => _presencePenalty = v);
                context.read<StorageService>().savePresencePenalty(v);
              },
            ),

          const SizedBox(height: 16),

          // Reset button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _resetToDefaults,
              icon: const Icon(Icons.restore),
              label: const Text('恢復預設值'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildParamCard({
    required String title,
    required String subtitle,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String displayValue,
    required ValueChanged<double> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  displayValue,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.primary,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: const Color(0xFF1A1A1A).withValues(alpha: 0.5),
            ),
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: Theme.of(context).colorScheme.primary,
              inactiveTrackColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
              thumbColor: Theme.of(context).colorScheme.primary,
              overlayColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  void _resetToDefaults() {
    final storage = context.read<StorageService>();
    setState(() {
      _temperature = 0.7;
      _topP = 0.95;
      _topK = 40;
      _maxTokens = 4096;
      _frequencyPenalty = 0.0;
      _presencePenalty = 0.0;
    });
    storage.saveTemperature(0.7);
    storage.saveTopP(0.95);
    storage.saveTopK(40);
    storage.saveMaxTokens(4096);
    storage.saveFrequencyPenalty(0.0);
    storage.savePresencePenalty(0.0);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已恢復預設值'), duration: Duration(seconds: 1)),
    );
  }
}
