import '../database/database_helper.dart';
import '../models/sms_model.dart';

class SmsRepository {
  final DatabaseHelper _dbHelper;

  SmsRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper();

  Future<int> saveMessage(SmsModel message) =>
      _dbHelper.insertMessage(message);

  Future<List<SmsModel>> fetchAll() =>
      _dbHelper.getAllMessages();

  Future<List<SmsModel>> fetchFiltered({
    String? category,
    String? severity,
    bool? unreadOnly,
    String? senderFilter,
    String? searchQuery,
  }) =>
      _dbHelper.getFilteredMessages(
        category: category,
        severity: severity,
        unreadOnly: unreadOnly,
        senderFilter: senderFilter,
        searchQuery: searchQuery,
      );

  Future<void> markRead(int id) => _dbHelper.markAsRead(id);
  Future<void> markAllRead() => _dbHelper.markAllAsRead();
  Future<void> delete(int id) => _dbHelper.deleteMessage(id);
  Future<void> clearAll() => _dbHelper.clearAllMessages();

  Future<int> unreadCount() => _dbHelper.getUnreadCount();
  Future<int> criticalCount() => _dbHelper.getCriticalCount();
  Future<int> totalCount() => _dbHelper.getTotalCount();
}