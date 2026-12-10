import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/api/server_address.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/motion.dart';
import '../../state/finance_store.dart';
import '../../l10n/l10n.dart';

/// Lets the user point the app at the laptop's current IP address without
/// rebuilding. Returns true when a new address was saved.
Future<bool> showServerSettings(
  BuildContext context,
  FinanceStore store,
) async =>
    await showCopilotDialog<bool>(
      context: context,
      builder: (_) => ServerSettingsDialog(store: store),
    ) ==
    true;

class ServerSettingsDialog extends StatefulWidget {
  const ServerSettingsDialog({super.key, required this.store});
  final FinanceStore store;
  @override
  State<ServerSettingsDialog> createState() => _ServerSettingsDialogState();
}

enum _Status { idle, testing, ok, failed }

class _ServerSettingsDialogState extends State<ServerSettingsDialog> {
  late final _field = TextEditingController(
    text: serverLabel(widget.store.serverAddress),
  );
  _Status _status = _Status.idle;
  String? _message;
  String? _testedUrl;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _testAndSave() async {
    final url = normalizeServerAddress(_field.text);
    if (url == null) {
      setState(() {
        _status = _Status.failed;
        _message = context.tr('Enter an IP address like 192.168.1.5');
      });
      return;
    }
    setState(() {
      _status = _Status.testing;
      _message = null;
    });
    try {
      await widget.store.checkServer(url);
      if (!mounted) return;
      setState(() => _status = _Status.ok);
      await _save(url);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = _Status.failed;
        _testedUrl = url;
        _message = e is ApiException
            ? '${context.tr(e.message)}\n${context.tr('Check the IP and that XAMPP is running.')}'
            : context.tr(
                'Could not connect. Check the IP and that XAMPP is running.',
              );
      });
    }
  }

  Future<void> _save(String? url) async {
    await widget.store.setServerAddress(url);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final busy = _status == _Status.testing;
    return AlertDialog(
      icon: Icon(Icons.dns_outlined, color: context.accent),
      title: Text(context.tr('Server address')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr(
                'Type the laptop’s IP address (from ipconfig). '
                'Phone and laptop must be on the same Wi-Fi or hotspot.',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey('server-address-field'),
              controller: _field,
              enabled: !busy,
              autofocus: true,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _testAndSave(),
              // Addresses read left to right in every language.
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                labelText: context.tr('IP address'),
                hintText: '192.168.1.5',
                prefixIcon: const Icon(Icons.lan_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: switch (_status) {
                _Status.idle => Text(
                  widget.store.usingDefaultServer
                      ? context.tr('Using the built-in address.')
                      : context.tr('Using an address saved on this phone.'),
                  style: context.type.bodySmall,
                ),
                _Status.testing => Row(
                  children: [
                    const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(context.tr('Testing connection…'))),
                  ],
                ),
                _Status.ok => Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 18,
                      color: context.isDark
                          ? AppColors.mint
                          : const Color(0xFF1A7F69),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(context.tr('Connected. Saving…'))),
                  ],
                ),
                _Status.failed => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: context.colors.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_message ?? context.tr('Could not connect.')),
                    ),
                  ],
                ),
              },
            ),
          ],
        ),
      ),
      actions: [
        if (!widget.store.usingDefaultServer)
          TextButton(
            onPressed: busy ? null : () => _save(null),
            child: Text(context.tr('Use default')),
          ),
        if (_status == _Status.failed && _testedUrl != null)
          TextButton(
            onPressed: () => _save(_testedUrl),
            child: Text(context.tr('Save anyway')),
          ),
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context, false),
          child: Text(context.tr('Cancel')),
        ),
        FilledButton(
          key: const ValueKey('server-test-save'),
          onPressed: busy ? null : _testAndSave,
          child: Text(context.tr('Test & save')),
        ),
      ],
    );
  }
}
