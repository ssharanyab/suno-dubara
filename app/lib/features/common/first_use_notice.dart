import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';

class FirstUseNotice extends ConsumerStatefulWidget {
  const FirstUseNotice({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<FirstUseNotice> createState() => _FirstUseNoticeState();
}

class _FirstUseNoticeState extends ConsumerState<FirstUseNotice> {
  bool _loading = true;
  bool _accepted = false;
  bool _adult = false;
  bool _madeUpDetails = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAcknowledgement();
  }

  Future<void> _loadAcknowledgement() async {
    try {
      final accepted =
          await ref.read(databaseProvider).hasAcknowledgedDemoNotice();
      if (mounted) {
        setState(() {
          _accepted = accepted;
          _loading = false;
          _error = null;
        });
      }
    } on Exception {
      if (mounted) {
        setState(() {
          _error =
              'Could not check this notice on your device. Please try again.';
          _loading = false;
        });
      }
    }
  }

  Future<void> _continue() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(databaseProvider).acknowledgeDemoNotice();
      if (mounted) {
        setState(() {
          _accepted = true;
          _saving = false;
        });
      }
    } on Exception {
      if (mounted) {
        setState(() {
          _saving = false;
          _error =
              'Could not save your acknowledgement. Check browser storage and try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_accepted) return widget.child;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 12),
                Icon(Icons.shield_outlined, size: 52, color: AppColors.teal),
                const SizedBox(height: 16),
                Text(
                  'Before you begin',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                const SizedBox(height: 20),
                const AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Demo only',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.danger,
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'For adults 18 and older. Use made-up details only; do not enter real medical or financial information.',
                        style: TextStyle(fontSize: 18, height: 1.45),
                      ),
                      SizedBox(height: 14),
                      Text(
                        'Audio and text you submit are sent to Google for processing and may be used by Google to improve its products and services.',
                        style: TextStyle(fontSize: 18, height: 1.45),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  value: _adult,
                  onChanged:
                      _loading || _saving
                          ? null
                          : (value) => setState(() => _adult = value ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    'I confirm I am 18 or older.',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
                CheckboxListTile(
                  value: _madeUpDetails,
                  onChanged:
                      _loading || _saving
                          ? null
                          : (value) =>
                              setState(() => _madeUpDetails = value ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    'I will use made-up details only, not real medical or financial information.',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 16,
                    ),
                  ),
                  if (_error!.startsWith('Could not check'))
                    TextButton(
                      onPressed: _loadAcknowledgement,
                      child: const Text('Try again'),
                    ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  height: 60,
                  child: FilledButton(
                    onPressed:
                        _loading || _saving || !_adult || !_madeUpDetails
                            ? null
                            : _continue,
                    child: Text(
                      _loading
                          ? 'Checking…'
                          : _saving
                          ? 'Saving…'
                          : 'I understand — continue',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
