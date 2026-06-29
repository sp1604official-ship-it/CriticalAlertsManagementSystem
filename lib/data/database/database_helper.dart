import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/encryption_util.dart';
import '../models/sms_model.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppConstants.dbName);

    return await openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.tableMessages} (
        id              INTEGER PRIMARY KEY AUTOINCREMENT,
        sender          TEXT    NOT NULL,
        body_encrypted  TEXT    NOT NULL,
        timestamp       INTEGER NOT NULL,
        category        TEXT    NOT NULL DEFAULT '${AppConstants.catGeneral}',
        severity        TEXT    NOT NULL DEFAULT '${AppConstants.sevNone}',
        is_read         INTEGER NOT NULL DEFAULT 0,
        is_critical     INTEGER NOT NULL DEFAULT 0,
        is_whitelisted  INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('CREATE INDEX idx_sender ON ${AppConstants.tableMessages}(sender)');
    await db.execute('CREATE INDEX idx_severity ON ${AppConstants.tableMessages}(severity)');
    await db.execute('CREATE INDEX idx_is_read ON ${AppConstants.tableMessages}(is_read)');
    await db.execute('CREATE INDEX idx_timestamp ON ${AppConstants.tableMessages}(timestamp DESC)');
  }

  Future<int> insertMessage(SmsModel message) async {
    final db = await database;
    return await db.insert(
      AppConstants.tableMessages,
      message.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<SmsModel>> getAllMessages() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      AppConstants.tableMessages,
      orderBy: 'timestamp DESC',
    );
    return _decryptAndMapAll(maps);
  }

  Future<List<SmsModel>> getFilteredMessages({
    String? category,
    String? severity,
    bool? unreadOnly,
    String? senderFilter,
    String? searchQuery,
  }) async {
    final db = await database;
    final List<String> whereClauses = [];
    final List<dynamic> whereArgs = [];

    if (category != null && category.isNotEmpty) {
      whereClauses.add('category = ?');
      whereArgs.add(category);
    }
    if (severity != null && severity.isNotEmpty) {
      whereClauses.add('severity = ?');
      whereArgs.add(severity);
    }
    if (unreadOnly == true) {
      whereClauses.add('is_read = 0');
    }
    if (senderFilter != null && senderFilter.isNotEmpty) {
      whereClauses.add('sender LIKE ?');
      whereArgs.add('%$senderFilter%');
    }

    final String? whereString =
        whereClauses.isEmpty ? null : whereClauses.join(' AND ');

    final List<Map<String, dynamic>> maps = await db.query(
      AppConstants.tableMessages,
      where: whereString,
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'timestamp DESC',
    );

    List<SmsModel> results = _decryptAndMapAll(maps);

    if (searchQuery != null && searchQuery.isNotEmpty) {
      final String q = searchQuery.toLowerCase();
      results = results
          .where((m) =>
              m.body.toLowerCase().contains(q) ||
              m.sender.toLowerCase().contains(q))
          .toList();
    }

    return results;
  }

  Future<int> getUnreadCount() async {
    final db = await database;
    final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${AppConstants.tableMessages} WHERE is_read = 0');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getCriticalCount() async {
    final db = await database;
    final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${AppConstants.tableMessages} WHERE is_critical = 1');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getTotalCount() async {
    final db = await database;
    final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${AppConstants.tableMessages}');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> markAsRead(int id) async {
    final db = await database;
    await db.update(
      AppConstants.tableMessages,
      {'is_read': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> markAllAsRead() async {
    final db = await database;
    await db.update(AppConstants.tableMessages, {'is_read': 1});
  }

  Future<void> deleteMessage(int id) async {
    final db = await database;
    await db.delete(
      AppConstants.tableMessages,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearAllMessages() async {
    final db = await database;
    await db.delete(AppConstants.tableMessages);
  }

  List<SmsModel> _decryptAndMapAll(List<Map<String, dynamic>> maps) {
    return maps.map((map) {
      final encrypted = map['body_encrypted'] as String;
      final decrypted = EncryptionUtil.instance.decrypt(encrypted);
      return SmsModel.fromMap(map, decrypted);
    }).toList();
  }
}