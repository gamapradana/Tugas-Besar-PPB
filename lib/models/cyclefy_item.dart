import 'dart:typed_data';

/// Jenis penawaran barang antar-user.
enum ItemType {
  donation('donation', 'Donasi'),
  barter('barter', 'Barter'),
  borrow('borrow', 'Pinjam'),
  sale('sale', 'Jual');

  const ItemType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ItemType fromString(String? value) {
    return ItemType.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => ItemType.donation,
    );
  }
}

/// Status ketersediaan & riwayat barang.
enum ItemStatus {
  available('available', 'Tersedia'),
  pending('pending', 'Diproses'),
  borrowed('borrowed', 'Sedang Dipinjam'),
  bartered('bartered', 'Tertukar'),
  donated('donated', 'Terdonasi'),
  sold('sold', 'Terjual'),
  recycled('recycled', 'Didaur Ulang'),
  archived('archived', 'Diarsipkan');

  const ItemStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  bool get isHistoryStatus =>
      this == ItemStatus.sold ||
      this == ItemStatus.donated ||
      this == ItemStatus.bartered ||
      this == ItemStatus.borrowed ||
      this == ItemStatus.recycled;

  static ItemStatus fromString(String? value) {
    return ItemStatus.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => ItemStatus.available,
    );
  }
}

class CyclefyItem {
  const CyclefyItem({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.condition,
    required this.type,
    this.ownerId = 1,
    this.ownerName = 'M. Sholeh (User A)',
    this.ownerContact = '081234567890',
    this.imageUrl,
    this.previewBytes,
    this.pickupLocation,
    this.wantedItem,
    this.maxDurationDays,
    this.borrowTerms,
    this.price,
    this.status = ItemStatus.available,
    this.relatedParty,
    this.updatedAt,
    this.isOwner = false,
  });

  final int id;
  final String name;
  final String category;
  final String description;
  final String condition;
  final ItemType type;
  final int ownerId;
  final String ownerName;
  final String ownerContact;
  final String? imageUrl;
  final Uint8List? previewBytes;
  final String? pickupLocation;
  final String? wantedItem;
  final int? maxDurationDays;
  final String? borrowTerms;
  final int? price;
  final ItemStatus status;
  final String? relatedParty;
  final DateTime? updatedAt;
  final bool isOwner;

  /// Cek kepemilikan berdasarkan user yang sedang login (User-to-User).
  bool isOwnedBy(int? userId) =>
      userId != null ? ownerId == userId : isOwner;

  CyclefyItem copyWith({
    String? name,
    String? category,
    String? description,
    String? condition,
    ItemType? type,
    int? ownerId,
    String? ownerName,
    String? ownerContact,
    String? imageUrl,
    Uint8List? previewBytes,
    String? pickupLocation,
    String? wantedItem,
    int? maxDurationDays,
    String? borrowTerms,
    int? price,
    ItemStatus? status,
    String? relatedParty,
    DateTime? updatedAt,
    bool? isOwner,
  }) {
    return CyclefyItem(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      condition: condition ?? this.condition,
      type: type ?? this.type,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      ownerContact: ownerContact ?? this.ownerContact,
      imageUrl: imageUrl ?? this.imageUrl,
      previewBytes: previewBytes ?? this.previewBytes,
      pickupLocation: pickupLocation ?? this.pickupLocation,
      wantedItem: wantedItem ?? this.wantedItem,
      maxDurationDays: maxDurationDays ?? this.maxDurationDays,
      borrowTerms: borrowTerms ?? this.borrowTerms,
      price: price ?? this.price,
      status: status ?? this.status,
      relatedParty: relatedParty ?? this.relatedParty,
      updatedAt: updatedAt ?? this.updatedAt,
      isOwner: isOwner ?? this.isOwner,
    );
  }

  factory CyclefyItem.fromJson(Map<String, dynamic> json) {
    final images = (json['images'] as List? ?? const []).cast<String>();
    return CyclefyItem(
      id: json['id'] as int,
      name: json['name'] as String,
      category: json['category'] as String,
      description: json['description'] as String,
      condition: json['condition'] as String,
      type: ItemType.fromString(json['type'] as String?),
      ownerId: json['owner_id'] as int? ?? 1,
      ownerName: json['owner_name'] as String? ?? 'Pengguna Cyclefy',
      ownerContact: json['owner_contact'] as String? ?? '081234567890',
      imageUrl: images.isNotEmpty ? images.first : null,
      pickupLocation: json['pickup_location'] as String?,
      wantedItem: json['wanted_item'] as String?,
      maxDurationDays: json['max_duration_days'] as int?,
      borrowTerms: json['borrow_terms'] as String?,
      price: json['price'] as int?,
      status: ItemStatus.fromString(json['status'] as String?),
      isOwner: json['is_owner'] == true,
    );
  }
}

/// Entri riwayat perubahan status barang milik pengguna.
class ItemHistoryEntry {
  const ItemHistoryEntry({
    required this.id,
    required this.itemId,
    required this.ownerId,
    required this.itemName,
    required this.category,
    required this.status,
    required this.transactionLabel,
    required this.relatedParty,
    required this.date,
    this.note = '',
  });

  final String id;
  final int itemId;
  final int ownerId;
  final String itemName;
  final String category;
  final ItemStatus status;
  final String transactionLabel;
  final String relatedParty;
  final DateTime date;
  final String note;
}
