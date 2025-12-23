import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../providers/nfc_provider.dart';
import '../widgets/scan_details_modal.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(nfcProvider.select((s) => s.history));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: () => _confirmClearHistory(context),
          ),
          IconButton(
            icon: const Icon(Icons.file_download),
            onPressed: () => _exportHistory(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search by UID or content...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (query) {
                ref.read(nfcProvider.notifier).searchHistory(query);
              },
            ),
          ),
          Expanded(
            child: history.isEmpty
                ? const Center(child: Text('No scans yet'))
                : ListView.builder(
                    itemCount: history.length,
                    itemBuilder: (context, index) {
                      final scan = history[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: ListTile(
                          leading: const Icon(Icons.nfc),
                          title: Text(scan.summary),
                          subtitle: Text(
                            DateFormat.yMd()
                                .add_jm()
                                .format(scan.tag.scannedAt),
                          ),
                          onTap: () => _showScanDetails(context, scan),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showScanDetails(BuildContext context, scan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => ScanDetailsModal(tag: scan.tag),
    );
  }

  void _confirmClearHistory(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Clear History?'),
        content: const Text('This will delete all scan records.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(nfcProvider.notifier).clearHistory();
              Navigator.pop(context);
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _exportHistory() {
    final json = ref.read(nfcProvider.notifier).exportHistory();
    Share.share(json, subject: 'NFC Scan History');
  }
}
