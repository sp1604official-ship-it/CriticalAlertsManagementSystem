import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';
import '../data/models/sms_model.dart';
import '../data/repositories/sms_repository.dart';
import '../services/sms_service.dart';

/// Central state holder for all SMS data displayed in the UI.
/// 
/// Flow:
/// SmsService (polls inbox) → calls onNewSms callback
///   → SmsProvider.addMessage() → notifyListeners()
///   → HomeScreen & HistoryScreen rebuild automatically
class SmsProvider extends ChangeNotifier {
  final SmsRepository _repository = SmsRepository();

  List<SmsModel> _messages = [];
  bool _isLoading = false;
  String? _errorMessage;

  // ── Filter State ──────────────────────────────────────────────────────
  String _filterCategory = '';
  String _filterSeverity = '';
  bool _filterUnreadOnly = false;
  String _filterSender = '';
  String _searchQuery = '';

  // ── Getters ───────────────────────────────────────────────────────────

  List<SmsModel> get messages => _messages;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String get filterCategory  => _filterCategory;
  String get filterSeverity  => _filterSeverity;
  bool   get filterUnreadOnly => _filterUnreadOnly;
  String get filterSender    => _filterSender;
  String get searchQuery     => _searchQuery;

  // ── Statistics ────────────────────────────────────────────────────────
  int get totalCount    => _messages.length;
  int get unreadCount   => _messages.where((m) => !m.isRead).length;
  int get criticalCount => _messages.where((m) => m.isCritical).length;

  bool get hasActiveFilter =>
      _filterCategory.isNotEmpty ||
      _filterSeverity.isNotEmpty ||
      _filterUnreadOnly ||
      _filterSender.isNotEmpty ||
      _searchQuery.isNotEmpty;

  // ── Initialisation ────────────────────────────────────────────────────

  /// Load all messages from DB and register the SMS service callback.
  Future<void> initialize() async {
    _setLoading(true);
    try {
      _messages = await _repository.fetchAll();

      // Wire up the SMS service callback
      SmsService.instance.onNewSms = _onNewSmsArrived;
    } catch (e) {
      _errorMessage = 'Failed to load messages: $e';
    } finally {
      _setLoading(false);
    }
  }

  /// Called by SmsService when a new SMS is processed
  void _onNewSmsArrived(SmsModel message) {
    _messages.insert(0, message);
    notifyListeners();
  }

  // ── Load / Refresh ────────────────────────────────────────────────────

  Future<void> loadMessages() async {
    _setLoading(true);
    try {
      if (hasActiveFilter) {
        _messages = await _repository.fetchFiltered(
          category:    _filterCategory.isEmpty  ? null : _filterCategory,
          severity:    _filterSeverity.isEmpty  ? null : _filterSeverity,
          unreadOnly:  _filterUnreadOnly ? true : null,
          senderFilter: _filterSender.isEmpty   ? null : _filterSender,
          searchQuery: _searchQuery.isEmpty     ? null : _searchQuery,
        );
      } else {
        _messages = await _repository.fetchAll();
      }
    } catch (e) {
      _errorMessage = 'Failed to load: $e';
    } finally {
      _setLoading(false);
    }
  }

  // ── Actions ───────────────────────────────────────────────────────────

  Future<void> markRead(int id) async {
    await _repository.markRead(id);
    final idx = _messages.indexWhere((m) => m.id == id);
    if (idx != -1) {
      _messages[idx] = _messages[idx].copyWith(isRead: true);
      notifyListeners();
    }
  }

  Future<void> markAllRead() async {
    await _repository.markAllRead();
    _messages = _messages.map((m) => m.copyWith(isRead: true)).toList();
    notifyListeners();
  }

  Future<void> deleteMessage(int id) async {
    await _repository.delete(id);
    _messages.removeWhere((m) => m.id == id);
    notifyListeners();
  }

  Future<void> clearAll() async {
    await _repository.clearAll();
    _messages.clear();
    notifyListeners();
  }

  // ── Filters ───────────────────────────────────────────────────────────

  void setFilterCategory(String value) {
    _filterCategory = value;
    notifyListeners();
    loadMessages();
  }

  void setFilterSeverity(String value) {
    _filterSeverity = value;
    notifyListeners();
    loadMessages();
  }

  void setFilterUnreadOnly(bool value) {
    _filterUnreadOnly = value;
    notifyListeners();
    loadMessages();
  }

  void setFilterSender(String value) {
    _filterSender = value;
    notifyListeners();
    loadMessages();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
    loadMessages();
  }

  void clearFilters() {
    _filterCategory  = '';
    _filterSeverity  = '';
    _filterUnreadOnly = false;
    _filterSender    = '';
    _searchQuery     = '';
    notifyListeners();
    loadMessages();
  }

  // ── Helpers ───────────────────────────────────────────────────────────

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}