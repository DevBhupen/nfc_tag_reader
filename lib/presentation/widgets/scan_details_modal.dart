// presentation/widgets/scan_details_modal.dart
// Bottom sheet modal showing complete tag details with copy/share actions

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_constants.dart';
import '../providers/nfc_provider.dart';

class ScanDetailsModal extends ConsumerWidget {
  final NfcTag tag;

  const ScanDetailsModal({Key? key, required this.tag}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final privacyMode = ref.watch(nfcProvider.select((s) => s.privacyMode));

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, controller) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              _buildHandle(),
              _buildHeader(context, privacyMode),
              Expanded(
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildUidCard(context, privacyMode),
                    const SizedBox(height: 16),
                    _buildTechListCard(context),
                    const SizedBox(height: 16),
                    _buildRecordsCard(context),
                    const SizedBox(height: 16),
                    _buildActionsCard(context),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHandle() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool privacyMode) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.nfc, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'NFC Tag Details',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${tag.recordCount} record${tag.recordCount != 1 ? 's' : ''}',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildUidCard(BuildContext context, bool privacyMode) {
    final displayUid = privacyMode && tag.uid != null
        ? AppConstants.uidHidden
        : (tag.uid ?? 'N/A');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Tag UID',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                if (tag.uid != null)
                  IconButton(
                    icon: const Icon(Icons.copy, size: 20),
                    onPressed: () => _copyToClipboard(context, tag.uid!),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              displayUid,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTechListCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Technologies',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: tag.techList.map((tech) {
                return Chip(
                  label: Text(tech),
                  avatar: const Icon(Icons.memory, size: 16),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordsCard(BuildContext context) {
    if (tag.records.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(Icons.inbox, size: 48, color: Colors.grey[400]),
              const SizedBox(height: 8),
              Text(
                tag.isNdef ? 'Empty NDEF Tag' : 'Not NDEF Formatted',
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 4),
              Text(
                'Only UID and tech list available',
                style: TextStyle(color: Colors.grey[500], fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('NDEF Records',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...tag.records.asMap().entries.map((entry) {
              return _buildRecordItem(context, entry.key, entry.value);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordItem(BuildContext context, int index, NdefRecord record) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Theme.of(context).cardColor.withOpacity(0.5),
      child: ExpansionTile(
        leading: CircleAvatar(
          child: Text('${index + 1}'),
        ),
        title: Text('Record ${index + 1}'),
        subtitle: Text('Type: ${record.type} (${record.tnfLabel})'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (record.id != null) ...[
                  _buildDetailRow('ID', record.id!),
                  const Divider(),
                ],
                _buildDetailRow('TNF', record.tnfLabel),
                const Divider(),
                _buildDetailRow('Type', record.type),
                const Divider(),
                if (record.decodedText != null) ...[
                  _buildDetailRow('Text', record.decodedText!),
                  const Divider(),
                ],
                if (record.decodedUri != null) ...[
                  _buildDetailRow('URI', record.decodedUri!),
                  const Divider(),
                ],
                _buildDetailRow('Hex', record.payloadHex),
                const Divider(),
                _buildDetailRow('Base64', record.payloadBase64),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 4),
          SelectableText(
            value,
            style: const TextStyle(fontFamily: 'monospace'),
          ),
        ],
      ),
    );
  }

  Widget _buildActionsCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              onPressed: () => _copyJson(context),
              icon: const Icon(Icons.copy),
              label: const Text('Copy JSON'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _shareJson(context),
              icon: const Icon(Icons.share),
              label: const Text('Share'),
            ),
          ],
        ),
      ),
    );
  }

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(AppConstants.copiedToClipboard)),
    );
  }

  void _copyJson(BuildContext context) {
    final json = jsonEncode(tag.toJson());
    _copyToClipboard(context, json);
  }

  void _shareJson(BuildContext context) {
    final json = jsonEncode(tag.toJson());
    Share.share(json, subject: 'NFC Tag Data');
  }
}
