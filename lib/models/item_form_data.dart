import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import 'cyclefy_item.dart';

/// Data yang dikirim dari form barang ke controller/server.
class ItemFormData {
  const ItemFormData({
    required this.name,
    required this.category,
    required this.description,
    required this.condition,
    required this.type,
    this.pickupLocation,
    this.wantedItem,
    this.maxDurationDays,
    this.borrowTerms,
    this.price,
    this.image,
    this.previewBytes,
  });

  final String name;
  final String category;
  final String description;
  final String condition;
  final ItemType type;
  final String? pickupLocation;
  final String? wantedItem;
  final int? maxDurationDays;
  final String? borrowTerms;
  final int? price;
  final XFile? image;
  final Uint8List? previewBytes;

  bool get isDonation => type == ItemType.donation;

  Map<String, String> toFields() => {
        'name': name,
        'category': category,
        'description': description,
        'condition': condition,
        'type': type.apiValue,
        if (pickupLocation != null && pickupLocation!.isNotEmpty)
          'pickup_location': pickupLocation!,
        if (wantedItem != null && wantedItem!.isNotEmpty)
          'wanted_item': wantedItem!,
        if (maxDurationDays != null)
          'max_duration_days': maxDurationDays.toString(),
        if (borrowTerms != null && borrowTerms!.isNotEmpty)
          'borrow_terms': borrowTerms!,
        if (price != null) 'price': price.toString(),
      };
}
