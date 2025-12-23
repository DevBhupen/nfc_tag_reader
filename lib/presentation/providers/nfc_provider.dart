// presentation/providers/nfc_provider.dart
// Riverpod state management for NFC operations
// This is where UI state lives and business logic is orchestrated

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/nfc_service.dart';
import '../../data/services/storage_service.dart';
import '../../domain/models/nfc_models.dart';

/// NFC state that the UI will react to
class NfcState {
  final bool isSupported;
  final bool isEnabled;
  final bool isScanning;
  final NfcTag? lastScannedTag;
  final String? error;
  final List<NfcScanHistory> history;
  final bool privacyMode; // Hide UIDs until revealed

  NfcState({
    required this.isSupported,
    required this.isEnabled,
    this.isScanning = false,
    this.lastScannedTag,
    this.error,
    this.history = const [],
    this.privacyMode = false,
  });

  NfcState copyWith({
    bool? isSupported,
    bool? isEnabled,
    bool? isScanning,
    NfcTag? lastScannedTag,
    String? error,
    List<NfcScanHistory>? history,
    bool? privacyMode,
    bool clearError = false,
    bool clearLastTag = false,
  }) {
    return NfcState(
      isSupported: isSupported ?? this.isSupported,
      isEnabled: isEnabled ?? this.isEnabled,
      isScanning: isScanning ?? this.isScanning,
      lastScannedTag:
          clearLastTag ? null : (lastScannedTag ?? this.lastScannedTag),
      error: clearError ? null : (error ?? this.error),
      history: history ?? this.history,
      privacyMode: privacyMode ?? this.privacyMode,
    );
  }
}

/// Riverpod notifier for NFC operations
class NfcNotifier extends StateNotifier<NfcState> {
  final NfcService _nfcService;
  final StorageService _storageService;

  NfcNotifier(this._nfcService, this._storageService)
      : super(NfcState(isSupported: false, isEnabled: false)) {
    _init();
  }

  /// Initialize and check NFC status
  Future<void> _init() async {
    // Listen to tag discoveries
    _nfcService.tagStream.listen(
      (tag) => _onTagDiscovered(tag),
      onError: (error) => _onError(error.toString()),
    );

    await checkNfcStatus();
    await loadHistory();
  }

  /// Check if NFC is supported and enabled
  Future<void> checkNfcStatus() async {
    try {
      final isSupported = await _nfcService.isNfcSupported();
      final isEnabled = isSupported ? await _nfcService.isNfcEnabled() : false;

      state = state.copyWith(
        isSupported: isSupported,
        isEnabled: isEnabled,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(error: 'Failed to check NFC status: $e');
    }
  }

  /// Start scanning for NFC tags
  Future<void> startScanning() async {
    try {
      await _nfcService.startScanning();
      state = state.copyWith(isScanning: true, clearError: true);
    } catch (e) {
      state = state.copyWith(error: e.toString(), isScanning: false);
    }
  }

  /// Stop scanning
  Future<void> stopScanning() async {
    await _nfcService.stopScanning();
    state = state.copyWith(isScanning: false);
  }

  /// Handle tag discovery
  void _onTagDiscovered(NfcTag tag) {
    state = state.copyWith(lastScannedTag: tag, clearError: true);
    _storageService.saveScan(tag);
    loadHistory(); // Refresh history after save
  }

  /// Handle errors
  void _onError(String error) {
    state = state.copyWith(error: error);
  }

  /// Clear last scanned tag (close modal)
  void clearLastTag() {
    state = state.copyWith(clearLastTag: true);
  }

  /// Open NFC settings
  Future<void> openSettings() async {
    await _nfcService.openNfcSettings();
  }

  /// Load scan history
  Future<void> loadHistory() async {
    try {
      final history = _storageService.getAllScans();
      state = state.copyWith(history: history);
    } catch (e) {
      state = state.copyWith(error: 'Failed to load history: $e');
    }
  }

  /// Search history
  void searchHistory(String query) {
    if (query.isEmpty) {
      loadHistory();
    } else {
      final results = _storageService.searchScans(query);
      state = state.copyWith(history: results);
    }
  }

  /// Clear all history
  Future<void> clearHistory() async {
    await _storageService.clearAllHistory();
    await loadHistory();
  }

  /// Toggle privacy mode
  void togglePrivacyMode() {
    state = state.copyWith(privacyMode: !state.privacyMode);
  }

  /// Export history as JSON
  String exportHistory() {
    return _storageService.exportHistoryAsJson();
  }
}

/// Provider for NFC service
final nfcServiceProvider = Provider<NfcService>((ref) {
  return NfcService();
});

/// Provider for storage service
final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

/// Main NFC state provider
final nfcProvider = StateNotifierProvider<NfcNotifier, NfcState>((ref) {
  final nfcService = ref.watch(nfcServiceProvider);
  final storageService = ref.watch(storageServiceProvider);
  return NfcNotifier(nfcService, storageService);
});
