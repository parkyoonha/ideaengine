import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main.dart';
import '../services/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _storage = StorageService();
  final _apiKeyController = TextEditingController();
  String _selectedModel = 'gpt-4o';
  bool _loading = true;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final key = await _storage.getApiKey();
    final model = await _storage.getModel();
    if (!mounted) return;
    setState(() {
      _apiKeyController.text = key ?? '';
      _selectedModel = model;
      _loading = false;
    });
  }

  Future<void> _save() async {
    final key = _apiKeyController.text.trim();
    await _storage.setApiKey(key);
    await _storage.setModel(_selectedModel);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('저장됨'),
        duration: Duration(seconds: 1),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('설정'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'OpenAI API 키',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  '키는 이 브라우저에만 저장됩니다. 공용 PC에서는 사용 후 삭제하세요.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _apiKeyController,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    hintText: 'sk-...',
                    border: const OutlineInputBorder(),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(_obscure
                              ? Icons.visibility
                              : Icons.visibility_off),
                          onPressed: () =>
                              setState(() => _obscure = !_obscure),
                        ),
                        IconButton(
                          icon: const Icon(Icons.paste),
                          tooltip: '붙여넣기',
                          onPressed: () async {
                            final data =
                                await Clipboard.getData(Clipboard.kTextPlain);
                            if (data?.text != null) {
                              _apiKeyController.text = data!.text!.trim();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  '테마',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  '시스템 설정을 따르거나 라이트/다크를 고정할 수 있습니다.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: appThemeMode,
                  builder: (context, mode, _) {
                    return SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('시스템'),
                          icon: Icon(Icons.brightness_auto_outlined, size: 16),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('라이트'),
                          icon: Icon(Icons.light_mode_outlined, size: 16),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('다크'),
                          icon: Icon(Icons.dark_mode_outlined, size: 16),
                        ),
                      ],
                      selected: {mode},
                      onSelectionChanged: (s) {
                        if (s.isNotEmpty) setAppThemeMode(s.first);
                      },
                      showSelectedIcon: false,
                    );
                  },
                ),
                const SizedBox(height: 32),
                Text(
                  '모델',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  '아이디어의 다양성/속도/비용 trade-off',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedModel,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  items: StorageService.availableModels
                      .map((m) => DropdownMenuItem(
                            value: m,
                            child: Text(m),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedModel = v);
                  },
                ),
                const SizedBox(height: 40),
                FilledButton(
                  onPressed: _save,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text('저장'),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await _storage.clearApiKey();
                    if (!mounted) return;
                    setState(() => _apiKeyController.text = '');
                    messenger.showSnackBar(
                      const SnackBar(content: Text('키 삭제됨')),
                    );
                  },
                  child: const Text('API 키 삭제'),
                ),
              ],
            ),
    );
  }
}
