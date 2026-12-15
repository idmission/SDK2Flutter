import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_plugin_identity_sdk/flutter_plugin_identity_sdk.dart';

import 'result_formatter.dart';
import 'request_flags_page.dart';
import 'sdk_settings_page.dart';
import 'widgets/animated_elevated_button.dart';
import 'widgets/captured_images.dart';

/// Page 2: shown only once initializeSDK() has succeeded on the SDK
/// Configuration page. Hosts every identity service call plus Submit.
class IdentityServicesPage extends StatefulWidget {
  const IdentityServicesPage({super.key});

  @override
  State<IdentityServicesPage> createState() => _IdentityServicesPageState();
}

class _IdentityServicesPageState extends State<IdentityServicesPage> {
  bool _isLoading = false;
  String _result = '';
  Map<String, Uint8List> _images = {};
  int _uniqueCustomerNumber = 0;
  // Saved on the Request Flags page; sent with every service call.
  IdmAdditionalFlags _flagsSaved = const IdmAdditionalFlags();
  // Saved on the SDK Settings page; sent with every service call.
  IdmSdkSettings _settings = const IdmSdkSettings();

  IdmAdditionalFlags? get _flags =>
      _flagsSaved.toMap().isEmpty ? null : _flagsSaved;
  IdmSdkCustomization? get _customization => _settings.toSdkCustomization();

  int get _changedSettings => countSetSettings(_settings);

  Future<void> _loadSettings() async {
    final s = await SdkSettingsStore.load();
    final f = await RequestFlagsStore.load();
    if (mounted) {
      setState(() {
        _settings = s;
        _flagsSaved = f;
      });
    }
  }

  Future<void> _openFlags() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const RequestFlagsPage()));
    await _loadSettings();
  }

  Future<void> _openSettings() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const SdkSettingsPage()));
    await _loadSettings();
  }

  late TextEditingController _uniqueCustomerNumberController;

  @override
  void initState() {
    super.initState();
    _uniqueCustomerNumberController = TextEditingController();
    _loadSettings();
  }

  @override
  void dispose() {
    _uniqueCustomerNumberController.dispose();
    super.dispose();
  }

  // The plugin returns the SDK result as JSON. It is pretty-printed here with
  // base64 masked for display, and any images in it feed the thumbnails.
  // [isCapture] is false for Submit, which keeps the last capture's images.
  void _handleServiceCall(Future<String?> call, {bool isCapture = true}) {
    setState(() {
      _isLoading = true;
      _result = '';
      if (isCapture) _images = {};
    });
    call
        .then((value) {
          final formatted = formatResult(value ?? 'Null response');
          setState(() {
            _isLoading = false;
            _result = formatted.text;
            if (isCapture) _images = formatted.images;
          });
        })
        .catchError((error) {
          setState(() {
            _isLoading = false;
            _result = 'Error: $error';
          });
        });
  }

  void idValidation() {
    _handleServiceCall(
      FlutterPluginIdentitySdk.idm_sdk_serviceID20(
        '',
        0,
        additionalFlags: _flags,
        sdkCustomization: _customization,
      ),
    );
  }

  void idValidationAndMatchFace() {
    _handleServiceCall(
      FlutterPluginIdentitySdk.idm_sdk_serviceID10(
        '',
        0,
        additionalFlags: _flags,
        sdkCustomization: _customization,
      ),
    );
  }

  void identifyCustomer() {
    _handleServiceCall(
      FlutterPluginIdentitySdk.idm_sdk_serviceID185(
        additionalFlags: _flags,
        sdkCustomization: _customization,
      ),
    );
  }

  void liveFaceCheck() {
    _handleServiceCall(
      FlutterPluginIdentitySdk.idm_sdk_serviceID660(
        additionalFlags: _flags,
        sdkCustomization: _customization,
      ),
    );
  }

  void idValidationAndcustomerEnroll() {
    _handleServiceCall(
      FlutterPluginIdentitySdk.idm_sdk_serviceID50(
        _uniqueCustomerNumber,
        additionalFlags: _flags,
        sdkCustomization: _customization,
      ),
    );
  }

  void customerEnrollBiometrics() {
    _handleServiceCall(
      FlutterPluginIdentitySdk.idm_sdk_serviceID175(
        _uniqueCustomerNumber,
        additionalFlags: _flags,
        sdkCustomization: _customization,
      ),
    );
  }

  void customerVerification() {
    _handleServiceCall(
      FlutterPluginIdentitySdk.idm_sdk_serviceID105(
        _uniqueCustomerNumber,
        additionalFlags: _flags,
        sdkCustomization: _customization,
      ),
    );
  }

  void submitResult() {
    _handleServiceCall(
      FlutterPluginIdentitySdk.submit_result(),
      isCapture: false,
    );
  }

  Widget _buildResultDisplay() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B), // Slate 800
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: Color(0xFF334155), // Slate 700
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'API RESPONSE',
                    style: TextStyle(
                      color: Colors.cyan,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                      letterSpacing: 1.2,
                    ),
                  ),
                  if (_result.isNotEmpty)
                    Row(
                      children: [
                        _buildIconButton(Icons.copy, 'Copy Result', () {
                          Clipboard.setData(ClipboardData(text: _result));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Copied to clipboard'),
                              behavior: SnackBarBehavior.floating,
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }),
                        const SizedBox(width: 8),
                        _buildIconButton(
                          Icons.clear_all,
                          'Clear',
                          () => setState(() => _result = ''),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            Container(
              height: 250,
              padding: const EdgeInsets.all(16),
              child: Scrollbar(
                thumbVisibility: true,
                child: SingleChildScrollView(
                  child: Text(
                    _result.isEmpty ? '// No response yet...' : _result,
                    style: const TextStyle(
                      color: Color(0xFF94A3B8), // Slate 400
                      fontFamily: 'monospace',
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconButton(IconData icon, String tooltip, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Tooltip(
          message: tooltip,
          child: Padding(
            padding: const EdgeInsets.all(6.0),
            child: Icon(icon, size: 18, color: Colors.cyan.withOpacity(0.9)),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(
    String text,
    VoidCallback onPressed, {
    bool secondary = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: AnimatedElevatedButton(
        text: text,
        onPressed: onPressed,
        secondary: secondary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Explicit arrow so iOS shows <- like Android (the default there is a "<" chevron).
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Identity Services',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'SDK Settings',
            onPressed: _openSettings,
          ),
          if (_result.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => setState(() => _result = ''),
            ),
        ],
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 8.0,
                    ),
                    child: TextField(
                      controller: _uniqueCustomerNumberController,
                      onChanged: (val) =>
                          _uniqueCustomerNumber = int.tryParse(val) ?? 0,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => FocusScope.of(context).unfocus(),
                      decoration: InputDecoration(
                        labelText: 'Unique Customer Number',
                        hintText: 'Unique Customer Number',
                        prefixIcon: const Icon(
                          Icons.person_outline,
                          color: Color(0xFF64748B),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFE2E8F0),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Colors.cyan,
                            width: 2,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 16,
                        ),
                      ),
                    ),
                  ),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                    leading: const Icon(Icons.tune, color: Colors.cyan),
                    title: const Text('SDK Settings'),
                    subtitle: Text(
                      _settings.isEmpty
                          ? 'SDK defaults'
                          : '$_changedSettings custom setting(s) applied',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openSettings,
                  ),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                    leading: const Icon(
                      Icons.flag_outlined,
                      color: Colors.cyan,
                    ),
                    title: const Text('Request Flags'),
                    subtitle: Text(
                      _flagsSaved.toMap().isEmpty
                          ? 'Account defaults'
                          : '${_flagsSaved.toMap().length} flag(s) sent: '
                                '${_flagsSaved.toMap().keys.take(3).join(', ')}'
                                '${_flagsSaved.toMap().length > 3 ? '…' : ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openFlags,
                  ),
                  _buildActionButton('ID Validation', idValidation),
                  _buildActionButton(
                    'ID Validation & Face Match',
                    idValidationAndMatchFace,
                  ),
                  _buildActionButton('Identify Customer', identifyCustomer),
                  _buildActionButton('Live Face Check', liveFaceCheck),
                  _buildActionButton(
                    'Customer Enrollment',
                    idValidationAndcustomerEnroll,
                  ),
                  _buildActionButton(
                    'Customer Biometric Enrollment',
                    customerEnrollBiometrics,
                  ),
                  _buildActionButton(
                    'Customer Verification',
                    customerVerification,
                  ),
                  _buildActionButton('Submit', submitResult),
                  const SizedBox(height: 24),
                  _buildResultDisplay(),
                  CapturedImagesStrip(images: _images),
                  const SizedBox(height: 32),
                ],
              ),
            ),
            if (_isLoading)
              Container(
                color: Colors.black.withOpacity(0.35),
                child: const Center(
                  child: Card(
                    elevation: 8,
                    shape: CircleBorder(),
                    child: Padding(
                      padding: EdgeInsets.all(12.0),
                      child: CircularProgressIndicator(color: Colors.cyan),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
