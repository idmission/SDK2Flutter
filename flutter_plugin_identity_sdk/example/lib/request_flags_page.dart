import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_plugin_identity_sdk/flutter_plugin_identity_sdk.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Saves the request flags between launches.
class RequestFlagsStore {
  static const _key = 'idmission.requestFlags';

  static Future<IdmAdditionalFlags> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return const IdmAdditionalFlags();
    try {
      return IdmAdditionalFlags.fromMap(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return const IdmAdditionalFlags();
    }
  }

  static Future<void> save(IdmAdditionalFlags flags) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(flags.toMap()));
  }
}

/// Every request flag (the SDK's `AdditionalCustomerFlagData` on Android and
/// the request options on iOS), sent with each service call. Built from
/// [IdmAdditionalFlags.fields]; a flag left at "Default" is not sent, so the
/// account's configuration applies.
class RequestFlagsPage extends StatefulWidget {
  const RequestFlagsPage({super.key});

  @override
  State<RequestFlagsPage> createState() => _RequestFlagsPageState();
}

class _RequestFlagsPageState extends State<RequestFlagsPage> {
  // Flags in IdmAdditionalFlags.toMap() form: 'Y' / 'N' / 'F' / text / map.
  Map<String, dynamic> _map = {};
  bool _loaded = false;
  int _generation = 0;

  static const _dedup = [
    'deDuplicationRequired',
    'deduplicationSynchronous',
    'deDupDataRequiredInResponse',
  ];

  @override
  void initState() {
    super.initState();
    RequestFlagsStore.load().then((f) {
      if (!mounted) return;
      setState(() {
        _map = Map<String, dynamic>.from(f.toMap());
        _loaded = true;
      });
    });
  }

  void _set(String key, Object? value) => setState(() {
    if (value == null || (value is String && value.isEmpty)) {
      _map.remove(key);
    } else {
      _map[key] = value;
    }
  });

  Future<void> _save() async {
    await RequestFlagsStore.save(IdmAdditionalFlags.fromMap(_map));
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<IdmFlagField>>{};
    for (final f in IdmAdditionalFlags.fields) {
      groups.putIfAbsent(f.group, () => []).add(f);
    }
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Request Flags',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: _loaded
                ? () => setState(() {
                    _map = {};
                    _generation++;
                  })
                : null,
            child: const Text('Reset', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      key: ValueKey(_generation),
                      padding: const EdgeInsets.only(bottom: 16),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.bolt),
                            label: const Text(
                              'Deduplication: required, synchronous, data in response',
                            ),
                            onPressed: () => setState(() {
                              for (final k in _dedup) {
                                _map[k] = 'Y';
                              }
                              _generation++;
                            }),
                          ),
                        ),
                        for (final e in groups.entries)
                          ExpansionTile(
                            initiallyExpanded: e.key == 'Deduplication',
                            title: Text(
                              e.key,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(_summary(e.value)),
                            children: [for (final f in e.value) _field(f)],
                          ),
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
                          'Save (${_map.length} set)',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  String _summary(List<IdmFlagField> fields) {
    final set = fields.where((f) => _map.containsKey(f.key)).length;
    return '${fields.length} flags${set > 0 ? ', $set set' : ''}';
  }

  // Where the flag works, e.g. "Android: all · iOS: 20, 10, 50, 175".
  String _where(IdmFlagField f) {
    final parts = <String>[
      f.android ? 'Android: all services' : 'Android: no',
      f.iosServices.isEmpty
          ? 'iOS: no'
          : f.iosServices.length == 7
          ? 'iOS: all services'
          : 'iOS: ${f.iosServices.join(', ')}',
    ];
    return parts.join(' · ');
  }

  Widget _field(IdmFlagField f) {
    final value = _map[f.key];
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          f.label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        Text(
          _where(f),
          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
        ),
      ],
    );
    switch (f.type) {
      case IdmFlagType.yesNo:
      case IdmFlagType.manualReview:
        final options = f.type == IdmFlagType.manualReview
            ? const ['Y', 'N', 'F']
            : const ['Y', 'N'];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              Expanded(child: title),
              SegmentedButton<String>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: [
                  const ButtonSegment(value: '', label: Text('Default')),
                  for (final o in options)
                    ButtonSegment(
                      value: o,
                      label: Text(switch (o) {
                        'Y' => 'Yes',
                        'N' => 'No',
                        _ => 'Forced',
                      }),
                    ),
                ],
                selected: {value as String? ?? ''},
                onSelectionChanged: (s) => _set(f.key, s.first),
              ),
            ],
          ),
        );
      case IdmFlagType.map:
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              title,
              const SizedBox(height: 6),
              TextFormField(
                initialValue: value == null ? null : jsonEncode(value),
                decoration: _decoration('JSON, e.g. {"name": "Y"}'),
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (v) =>
                    v == null || v.trim().isEmpty || _parse(v) != null
                    ? null
                    : 'Use a JSON object of names to values',
                onChanged: (v) => _set(f.key, _parse(v)),
              ),
            ],
          ),
        );
      case IdmFlagType.text:
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              title,
              const SizedBox(height: 6),
              TextFormField(
                initialValue: value as String?,
                decoration: _decoration('Default'),
                onChanged: (v) => _set(f.key, v.trim()),
              ),
            ],
          ),
        );
    }
  }

  Map<String, String>? _parse(String v) {
    try {
      final m = jsonDecode(v);
      return m is Map ? m.map((k, v) => MapEntry('$k', '$v')) : null;
    } catch (_) {
      return null;
    }
  }

  InputDecoration _decoration(String hint) => InputDecoration(
    hintText: hint,
    isDense: true,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
    ),
  );
}
