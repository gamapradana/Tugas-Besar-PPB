import 'package:flutter/foundation.dart';

import '../models/cyclefy_item.dart';
import '../models/item_form_data.dart';

/// Controller legacy yang tetap kompatibel dengan model CyclefyItem terbaru.
class ItemController extends ChangeNotifier {
  List<CyclefyItem> items = [];
  bool loading = false;
  String? error;
  int _nextId = 5;

  List<CyclefyItem> get donations =>
      items.where((item) => item.type == ItemType.donation).toList();

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();

    items = const [
      CyclefyItem(
        id: 1,
        name: 'Buku Pemrograman Flutter',
        category: 'Buku',
        description: 'Buku belajar Flutter, kondisi masih bagus.',
        condition: 'Baik',
        type: ItemType.barter,
        wantedItem: 'Buku UI/UX',
        isOwner: true,
      ),
      CyclefyItem(
        id: 2,
        name: 'Headphone Bluetooth',
        category: 'Elektronik',
        description: 'Headphone masih berfungsi dengan baik.',
        condition: 'Baik',
        type: ItemType.sale,
        price: 150000,
        isOwner: true,
      ),
      CyclefyItem(
        id: 3,
        name: 'Baju Kaos',
        category: 'Pakaian',
        description: 'Kaos layak pakai untuk didonasikan.',
        condition: 'Baik',
        type: ItemType.donation,
        pickupLocation: 'Depok',
        isOwner: true,
      ),
      CyclefyItem(
        id: 4,
        name: 'Tas Sekolah',
        category: 'Aksesoris',
        description: 'Tas sekolah yang masih layak digunakan.',
        condition: 'Sangat baik',
        type: ItemType.donation,
        pickupLocation: 'Jakarta',
        isOwner: true,
      ),
    ];
    _nextId = 5;

    loading = false;
    notifyListeners();
  }

  Future<void> save(ItemFormData data, {int? id}) async {
    if (id == null) {
      items.add(
        CyclefyItem(
          id: _nextId++,
          name: data.name,
          category: data.category,
          description: data.description,
          condition: data.condition,
          type: data.type,
          pickupLocation: data.pickupLocation,
          wantedItem: data.wantedItem,
          maxDurationDays: data.maxDurationDays,
          borrowTerms: data.borrowTerms,
          price: data.price,
          previewBytes: data.previewBytes,
          isOwner: true,
        ),
      );
    } else {
      final index = items.indexWhere((item) => item.id == id);
      if (index != -1) {
        final oldItem = items[index];
        items[index] = oldItem.copyWith(
          name: data.name,
          category: data.category,
          description: data.description,
          condition: data.condition,
          type: data.type,
          pickupLocation: data.pickupLocation,
          wantedItem: data.wantedItem,
          maxDurationDays: data.maxDurationDays,
          borrowTerms: data.borrowTerms,
          price: data.price,
          previewBytes: data.previewBytes ?? oldItem.previewBytes,
        );
      }
    }
    notifyListeners();
  }

  Future<void> remove(int id) async {
    items.removeWhere((item) => item.id == id);
    notifyListeners();
  }
}
