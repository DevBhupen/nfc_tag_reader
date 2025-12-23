// presentation/screens/home_screen.dart
// Main screen showing NFC status and handling tag scans

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/nfc_provider.dart';
import '../widgets/scan_details_modal.dart';
import 'history_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startScanning();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ref.read(nfcProvider.notifier).stopScanning();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Handle lifecycle changes
    if (state == AppLifecycleState.resumed) {
      ref.read(nfcProvider.notifier).checkNfcStatus();
      _startScanning();
    } else if (state == AppLifecycleState.paused) {
      ref.read(nfcProvider.notifier).stopScanning();
    }
  }

  Future<void> _startScanning() async {
    await ref.read(nfcProvider.notifier).startScanning();
  }

  @override
  Widget build(BuildContext context) {
    final nfcState = ref.watch(nfcProvider);

    // Show modal when tag is scanned
    ref.listen<NfcState>(nfcProvider, (previous, next) {
      if (next.lastScannedTag != null &&
          previous?.lastScannedTag != next.lastScannedTag) {
        _showTagDetails(context, next.lastScannedTag!);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('NFC Tag Reader'),
        actions: [
          IconButton(
            icon: Icon(
                nfcState.privacyMode ? Icons.visibility_off : Icons.visibility),
            onPressed: () => ref.read(nfcProvider.notifier).togglePrivacyMode(),
            tooltip: 'Privacy Mode',
          ),
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HistoryScreen()),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(nfcProvider.notifier).checkNfcStatus();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildStatusCard(nfcState),
              const SizedBox(height: 24),
              _buildScanCard(nfcState),
              const SizedBox(height: 24),
              _buildTroubleshootButton(),
              const SizedBox(height: 32),
              _buildUseCasesSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard(NfcState state) {
    final supportColor = state.isSupported ? Colors.green : Colors.red;
    final enableColor = state.isEnabled ? Colors.green : Colors.orange;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.nfc, size: 32, color: supportColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.isSupported
                            ? 'NFC Supported'
                            : 'NFC Not Supported',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: supportColor,
                        ),
                      ),
                      if (state.isSupported)
                        Text(
                          state.isEnabled ? 'Enabled' : 'Disabled',
                          style: TextStyle(
                            fontSize: 14,
                            color: enableColor,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (!state.isEnabled && state.isSupported) ...[
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => ref.read(nfcProvider.notifier).openSettings(),
                icon: const Icon(Icons.settings),
                label: const Text('Enable NFC in Settings'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildScanCard(NfcState state) {
    return Card(
      elevation: 4,
      child: Container(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              Icons.tap_and_play,
              size: 80,
              color: state.isEnabled
                  ? Theme.of(context).primaryColor
                  : Colors.grey,
            )
                .animate(onPlay: (controller) => controller.repeat())
                .scale(
                  duration: 2.seconds,
                  begin: const Offset(0.9, 0.9),
                  end: const Offset(1.1, 1.1),
                )
                .then()
                .scale(
                  duration: 2.seconds,
                  begin: const Offset(1.1, 1.1),
                  end: const Offset(0.9, 0.9),
                ),
            const SizedBox(height: 16),
            Text(
              state.isEnabled ? 'Tap an NFC tag' : 'NFC Disabled',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              state.isEnabled
                  ? 'Hold your phone near an NFC tag'
                  : 'Enable NFC to start scanning',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTroubleshootButton() {
    return OutlinedButton.icon(
      onPressed: () => _showTroubleshootDialog(context),
      icon: const Icon(Icons.help_outline),
      label: const Text('Troubleshoot NFC'),
    );
  }

  Widget _buildUseCasesSection() {
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.info_outline),
        title: const Text('What can I scan?'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildUseCase('📇 Business Cards', 'Contact info (vCard/Text)'),
                _buildUseCase(
                    '🔗 URL Tags', 'Website links from posters/products'),
                _buildUseCase('📡 WiFi Tags', 'Auto-connect credentials'),
                _buildUseCase('🏠 Smart Home', 'Automation triggers'),
                _buildUseCase('🏛️ Museums', 'Educational content'),
                _buildUseCase(
                    '🔐 Access Cards', 'UID only (encrypted data needs keys)'),
                _buildUseCase('🚇 Transit Cards',
                    '⚠️ Basic info only (balance is encrypted)'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUseCase(String icon, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          Expanded(child: Text(description)),
        ],
      ),
    );
  }

  void _showTagDetails(BuildContext context, NfcTag tag) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => ScanDetailsModal(tag: tag),
    ).then((_) {
      ref.read(nfcProvider.notifier).clearLastTag();
    });
  }

  void _showTroubleshootDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Troubleshoot NFC'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Common Issues:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('• NFC is disabled\n  → Enable in Settings'),
              SizedBox(height: 8),
              Text('• Phone case interference\n  → Remove thick cases'),
              SizedBox(height: 8),
              Text(
                  '• Wrong tag position\n  → Try different locations on back of phone'),
              SizedBox(height: 8),
              Text('• Tag not NDEF formatted\n  → Only UID/tech will show'),
              SizedBox(height: 8),
              Text('• Multiple tags detected\n  → Move away from other tags'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
