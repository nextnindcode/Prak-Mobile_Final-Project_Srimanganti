class StampModel {
  final int? id;
  final String stampCode;
  final String stampName;
  final String description;
  final String imageAsset;
  final String? ticketId;
  final String? earnedAt;
  final bool isCollected;

  StampModel({
    this.id,
    required this.stampCode,
    required this.stampName,
    this.description = '',
    this.imageAsset = '',
    this.ticketId,
    this.earnedAt,
    this.isCollected = false,
  });

  factory StampModel.fromMap(Map<String, dynamic> map) {
    return StampModel(
      id: map['id'] as int?,
      stampCode: map['stamp_code']?.toString() ?? '',
      stampName: map['stamp_name']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      imageAsset: map['image_asset']?.toString() ?? '',
      ticketId: map['ticket_id']?.toString(),
      earnedAt: map['earned_at']?.toString(),
      isCollected: map['earned_at'] != null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'stamp_code': stampCode,
      'stamp_name': stampName,
      'description': description,
      'image_asset': imageAsset,
      'ticket_id': ticketId,
      'earned_at': earnedAt,
    };
  }

  StampModel copyWith({
    int? id,
    String? stampCode,
    String? stampName,
    String? description,
    String? imageAsset,
    String? ticketId,
    String? earnedAt,
    bool? isCollected,
  }) {
    return StampModel(
      id: id ?? this.id,
      stampCode: stampCode ?? this.stampCode,
      stampName: stampName ?? this.stampName,
      description: description ?? this.description,
      imageAsset: imageAsset ?? this.imageAsset,
      ticketId: ticketId ?? this.ticketId,
      earnedAt: earnedAt ?? this.earnedAt,
      isCollected: isCollected ?? this.isCollected,
    );
  }
}
