// core/constants/app_constants.dart
// Centralized strings, configs, and magic numbers for easy maintenance

class AppConstants {
  // Prevents instantiation
  AppConstants._();

  // App Info
  static const String appName = 'NFC Tag Reader';
  static const String appVersion = '1.0.0';

  // NFC Status Messages
  static const String nfcSupported = 'NFC Supported';
  static const String nfcNotSupported = 'NFC Not Supported';
  static const String nfcEnabled = 'NFC Enabled';
  static const String nfcDisabled = 'NFC Disabled';

  // UI Strings
  static const String tapNfcTagHint = 'Hold your phone near an NFC tag';
  static const String troubleshootNfc = 'Troubleshoot NFC';
  static const String scanHistory = 'Scan History';
  static const String noHistoryYet = 'No scans yet. Tap an NFC tag to start!';

  // Actions
  static const String copyJson = 'Copy JSON';
  static const String copyUid = 'Copy UID';
  static const String share = 'Share';
  static const String revealUid = 'Reveal UID';
  static const String export = 'Export History';
  static const String clearHistory = 'Clear History';

  // Feedback
  static const String copiedToClipboard = 'Copied to clipboard';
  static const String exportedSuccessfully = 'Exported successfully';

  // Platform Channel
  static const String nfcChannelName = 'com.nfcreader/nfc';

  // Storage
  static const String historyBoxName = 'nfc_scan_history';
  static const int maxHistoryItems = 100;

  // Privacy
  static const String uidHidden = '••••••••';

  // Real-world Use Cases
  static const Map<String, String> nfcUseCases = {
    'Business Cards':
        'Read contact info from NFC-enabled business cards (NDEF Text/vCard)',
    'URL Tags': 'Scan posters, products with embedded web links',
    'WiFi/BT Pairing': 'Auto-connect to WiFi or Bluetooth via NDEF records',
    'Smart Home': 'Trigger automations with NFC tags',
    'Museum Info': 'Read educational content at exhibits',
    'Access Cards': 'Read UID and tech type (⚠️ Encrypted data requires keys)',
    'Transit Cards':
        '⚠️ Read basic info only - balance/tickets are encrypted and protected by law',
  };

  // Tech Type Explanations
  static const Map<String, String> techExplanations = {
    'NfcA': 'ISO 14443-3A standard (common)',
    'NfcB': 'ISO 14443-3B standard',
    'NfcF': 'JIS X 6319-4 (FeliCa)',
    'NfcV': 'ISO 15693 standard',
    'IsoDep': 'ISO 14443-4 (often encrypted)',
    'MifareClassic': 'Legacy MIFARE (1KB/4KB)',
    'MifareUltralight': 'Low-cost tags',
    'NdefFormatable': 'Can be formatted to NDEF',
  };
}

// NDEF Record Type Name Format (TNF) values
enum NdefTnf {
  empty(0x00, 'Empty'),
  wellKnown(0x01, 'Well Known'),
  mimeMedia(0x02, 'MIME Media'),
  absoluteUri(0x03, 'Absolute URI'),
  external(0x04, 'External'),
  unknown(0x05, 'Unknown'),
  unchanged(0x06, 'Unchanged'),
  reserved(0x07, 'Reserved');

  final int value;
  final String label;
  const NdefTnf(this.value, this.label);

  static NdefTnf fromValue(int value) {
    return NdefTnf.values.firstWhere(
      (e) => e.value == value,
      orElse: () => NdefTnf.unknown,
    );
  }
}
