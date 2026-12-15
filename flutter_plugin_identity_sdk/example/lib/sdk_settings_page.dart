import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_plugin_identity_sdk/flutter_plugin_identity_sdk.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Saves the SDK settings between launches.
class SdkSettingsStore {
  static const _key = 'idmission.sdkSettings';

  static Future<IdmSdkSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return const IdmSdkSettings();
    try {
      return IdmSdkSettings.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return const IdmSdkSettings();
    }
  }

  static Future<void> save(IdmSdkSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(settings.toJson()));
  }
}

/// Number of settings that are set (not left to the SDK default).
int countSetSettings(IdmSdkSettings settings) {
  final json = settings.toJson();
  return IdmSdkSettings.fields.where((f) => _read(json, f.path) != null).length;
}

Object? _read(Map<String, dynamic> json, List<String> path) {
  Object? cur = json;
  for (final p in path) {
    if (cur is! Map) return null;
    cur = cur[p];
  }
  return cur;
}

/// One settings page for both platforms, laid out like the IDentity 2.0
/// app's SDK customization screens: General, ID, Selfie and NFC tabs, each
/// grouped into capture options, texts, colours, fonts, images and layout.
///
/// The page is built from [IdmSdkSettings.fields], so every setting the
/// plugin supports is here. A setting left at "Default" is not sent.
class SdkSettingsPage extends StatefulWidget {
  const SdkSettingsPage({super.key});

  @override
  State<SdkSettingsPage> createState() => _SdkSettingsPageState();
}

class _SdkSettingsPageState extends State<SdkSettingsPage> {
  Map<String, dynamic> _json = {};
  bool _loaded = false;
  String _filter = '';
  // Rebuilds the fields after Reset.
  int _generation = 0;

  static final _hex = RegExp(r'^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$');

  static const _tabs = [
    ('General', 'general'),
    ('ID', 'idCapture'),
    ('Selfie', 'selfieCapture'),
    ('NFC', 'nfcCapture'),
  ];

  static const _groupTitles = {
    '': 'Main',
    'captureOptions': 'Capture options',
    'stringOptions': 'Texts',
    'colorOptions': 'Colours',
    'fontOptions': 'Fonts',
    'imageOptions': 'Images',
    'layoutOptions': 'Layout',
  };

  @override
  void initState() {
    super.initState();
    SdkSettingsStore.load().then((s) {
      if (!mounted) return;
      setState(() {
        _json = jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>;
        _loaded = true;
      });
    });
  }

  // Sets or (for null) removes the value at [path], dropping empty groups.
  void _set(List<String> path, Object? value) {
    setState(() {
      final chain = <Map<String, dynamic>>[_json];
      for (final p in path.take(path.length - 1)) {
        final next = chain.last[p];
        final map = next is Map<String, dynamic> ? next : <String, dynamic>{};
        chain.last[p] = map;
        chain.add(map);
      }
      if (value == null) {
        chain.last.remove(path.last);
      } else {
        chain.last[path.last] = value;
      }
      for (var i = chain.length - 1; i > 0; i--) {
        if (chain[i].isEmpty) chain[i - 1].remove(path[i - 1]);
      }
    });
  }

  Object? _get(List<String> path) => _read(_json, path);

  List<String> get _invalid => [
    for (final f in IdmSdkSettings.fields)
      if (f.type == IdmSettingType.color &&
          _get(f.path) is String &&
          !_hex.hasMatch(_get(f.path) as String))
        f.label,
  ];

  Future<void> _save() async {
    final bad = _invalid;
    if (bad.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Use #RRGGBB or #AARRGGBB: ${bad.join(', ')}')),
      );
      return;
    }
    await SdkSettingsStore.save(IdmSdkSettings.fromJson(_json));
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final count = IdmSdkSettings.fields
        .where((f) => _get(f.path) != null)
        .length;
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: const Text(
            'SDK Settings',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            TextButton(
              onPressed: _loaded
                  ? () => setState(() {
                      _json = {};
                      _generation++;
                    })
                  : null,
              child: const Text('Reset', style: TextStyle(color: Colors.white)),
            ),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.cyan,
            tabs: [
              Tab(text: 'General'),
              Tab(text: 'ID'),
              Tab(text: 'Selfie'),
              Tab(text: 'NFC'),
            ],
          ),
        ),
        body: !_loaded
            ? const Center(child: CircularProgressIndicator())
            : GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: TextField(
                        decoration: _decoration(
                          'Search settings',
                          prefix: const Icon(Icons.search),
                        ),
                        onChanged: (v) =>
                            setState(() => _filter = v.trim().toLowerCase()),
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          for (final (_, section) in _tabs) _buildTab(section),
                        ],
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.cyan,
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _save,
                          child: Text(
                            'Save ($count set)',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildTab(String section) {
    final fields = IdmSdkSettings.fields.where((f) {
      final inSection = section == 'general'
          ? f.path.length == 1
          : f.path.first == section;
      return inSection &&
          (_filter.isEmpty ||
              f.label.toLowerCase().contains(_filter) ||
              f.key.toLowerCase().contains(_filter));
    }).toList();
    if (fields.isEmpty) {
      return const Center(child: Text('No matching settings'));
    }
    if (section == 'general') {
      return ListView(
        key: ValueKey('$section$_generation'),
        padding: const EdgeInsets.only(bottom: 16),
        children: [for (final f in fields) _buildField(f)],
      );
    }
    final groups = <String, List<IdmSettingField>>{};
    for (final f in fields) {
      groups.putIfAbsent(f.path.length == 2 ? '' : f.path[1], () => []).add(f);
    }
    return ListView(
      key: ValueKey('$section$_generation'),
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        for (final e in groups.entries)
          ExpansionTile(
            initiallyExpanded: _filter.isNotEmpty || e.key.isEmpty,
            title: Text(
              _groupTitles[e.key] ?? e.key,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(_groupSummary(e.value)),
            children: [for (final f in e.value) _buildField(f)],
          ),
      ],
    );
  }

  String _groupSummary(List<IdmSettingField> fields) {
    final set = fields.where((f) => _get(f.path) != null).length;
    return '${fields.length} settings${set > 0 ? ', $set set' : ''}';
  }

  Widget _platformChip(IdmSettingField f) {
    if (f.onAndroid && f.onIos) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: f.onAndroid ? const Color(0xFFDCFCE7) : const Color(0xFFE0E7FF),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        f.onAndroid ? 'Android only' : 'iOS only',
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _title(IdmSettingField f) => Row(
    children: [
      Flexible(
        child: Text(
          f.label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
      _platformChip(f),
    ],
  );

  Widget _buildField(IdmSettingField f) {
    final key = ValueKey('${f.path.join('.')}#$_generation');
    final value = _get(f.path);
    Widget editor;
    switch (f.type) {
      case IdmSettingType.boolean:
        return Padding(
          key: key,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Expanded(child: _title(f)),
              SegmentedButton<int>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(value: 0, label: Text('Default')),
                  ButtonSegment(value: 1, label: Text('On')),
                  ButtonSegment(value: 2, label: Text('Off')),
                ],
                selected: {value == null ? 0 : (value == true ? 1 : 2)},
                onSelectionChanged: (s) => _set(f.path, switch (s.first) {
                  1 => true,
                  2 => false,
                  _ => null,
                }),
              ),
            ],
          ),
        );
      case IdmSettingType.choice:
        editor = DropdownButtonFormField<String>(
          initialValue: value as String?,
          isExpanded: true,
          decoration: _decoration('Value'),
          items: [
            const DropdownMenuItem(value: null, child: Text('Default')),
            for (final c in f.choices)
              DropdownMenuItem(
                value: c,
                child: Text(
                  f.onIos && !f.iosChoices.containsKey(c) && f.onAndroid
                      ? '$c (Android only)'
                      : c,
                ),
              ),
          ],
          onChanged: (v) => _set(f.path, v),
        );
      case IdmSettingType.font:
        final font = IdmFont.fromJson(value);
        editor = Row(
          children: [
            Expanded(
              flex: 3,
              child: TextFormField(
                initialValue: font?.name,
                decoration: _decoration('Font name', hint: 'Default'),
                onChanged: (v) => _setFont(f, name: v, size: _fontSize(f)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: TextFormField(
                initialValue: font?.size?.toString(),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: _decoration('Size', hint: 'Default'),
                onChanged: (v) => _setFont(
                  f,
                  name: IdmFont.fromJson(_get(f.path))?.name,
                  size: double.tryParse(v.trim()),
                ),
              ),
            ),
          ],
        );
      case IdmSettingType.color:
        editor = TextFormField(
          initialValue: value as String?,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (v) =>
              v == null || v.trim().isEmpty || _hex.hasMatch(v.trim())
              ? null
              : 'Use #RRGGBB or #AARRGGBB',
          decoration: _decoration(
            'Colour',
            hint: 'Default, e.g. #FFB74D',
            prefix: Padding(
              padding: const EdgeInsets.all(10),
              child: _swatch(value),
            ),
          ),
          onChanged: (v) => _set(f.path, v.trim().isEmpty ? null : v.trim()),
        );
      case IdmSettingType.integer:
      case IdmSettingType.decimal:
        final decimal = f.type == IdmSettingType.decimal;
        editor = TextFormField(
          initialValue: value?.toString(),
          keyboardType: TextInputType.numberWithOptions(
            decimal: decimal,
            signed: true,
          ),
          decoration: _decoration(
            decimal ? 'Number' : 'Whole number',
            hint: 'Default',
          ),
          onChanged: (v) {
            final t = v.trim();
            _set(
              f.path,
              t.isEmpty
                  ? null
                  : (decimal ? double.tryParse(t) : int.tryParse(t)),
            );
          },
        );
      case IdmSettingType.imageList:
        editor = TextFormField(
          initialValue: (value as List?)?.join(', '),
          decoration: _decoration(
            'Image names, comma separated',
            hint: 'Default',
          ),
          onChanged: (v) {
            final list = v
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList();
            _set(f.path, list.isEmpty ? null : list);
          },
        );
      case IdmSettingType.image:
      case IdmSettingType.text:
        editor = TextFormField(
          initialValue: value as String?,
          decoration: _decoration(
            f.type == IdmSettingType.image ? 'Image name' : 'Text',
            hint: 'Default',
          ),
          onChanged: (v) => _set(f.path, v.isEmpty ? null : v),
        );
    }
    return Padding(
      key: key,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_title(f), const SizedBox(height: 6), editor],
      ),
    );
  }

  double? _fontSize(IdmSettingField f) => IdmFont.fromJson(_get(f.path))?.size;

  void _setFont(IdmSettingField f, {String? name, double? size}) {
    final font = IdmFont(
      name: name == null || name.trim().isEmpty ? null : name.trim(),
      size: size,
    );
    _set(f.path, font.isEmpty ? null : font.toJson());
  }

  InputDecoration _decoration(String label, {String? hint, Widget? prefix}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: prefix,
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
      );

  Widget _swatch(String? hex) {
    Color? color;
    if (hex != null && _hex.hasMatch(hex)) {
      var h = hex.substring(1);
      if (h.length == 6) h = 'FF$h';
      color = Color(int.parse(h, radix: 16));
    }
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: color ?? Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: color == null
          ? const Icon(Icons.block, size: 14, color: Color(0xFFCBD5E1))
          : null,
    );
  }
}
