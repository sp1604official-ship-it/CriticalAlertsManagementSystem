class SmsModel {
  final int? id;
  final String sender;
  final String body;
  final String bodyEncrypted;
  final DateTime timestamp;
  final String category;
  final String severity;
  final bool isRead;
  final bool isCritical;
  final bool isWhitelisted;

  const SmsModel({
    this.id,
    required this.sender,
    required this.body,
    required this.bodyEncrypted,
    required this.timestamp,
    required this.category,
    required this.severity,
    required this.isRead,
    required this.isCritical,
    required this.isWhitelisted,
  });

  SmsModel copyWith({
    int? id,
    String? sender,
    String? body,
    String? bodyEncrypted,
    DateTime? timestamp,
    String? category,
    String? severity,
    bool? isRead,
    bool? isCritical,
    bool? isWhitelisted,
  }) {
    return SmsModel(
      id: id ?? this.id,
      sender: sender ?? this.sender,
      body: body ?? this.body,
      bodyEncrypted: bodyEncrypted ?? this.bodyEncrypted,
      timestamp: timestamp ?? this.timestamp,
      category: category ?? this.category,
      severity: severity ?? this.severity,
      isRead: isRead ?? this.isRead,
      isCritical: isCritical ?? this.isCritical,
      isWhitelisted: isWhitelisted ?? this.isWhitelisted,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sender': sender,
      'body_encrypted': bodyEncrypted,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'category': category,
      'severity': severity,
      'is_read': isRead ? 1 : 0,
      'is_critical': isCritical ? 1 : 0,
      'is_whitelisted': isWhitelisted ? 1 : 0,
    };
  }

  factory SmsModel.fromMap(Map<String, dynamic> map, String decryptedBody) {
    return SmsModel(
      id: map['id'] as int?,
      sender: map['sender'] as String,
      body: decryptedBody,
      bodyEncrypted: map['body_encrypted'] as String,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      category: map['category'] as String,
      severity: map['severity'] as String,
      isRead: (map['is_read'] as int) == 1,
      isCritical: (map['is_critical'] as int) == 1,
      isWhitelisted: (map['is_whitelisted'] as int) == 1,
    );
  }
}