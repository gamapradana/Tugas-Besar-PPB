import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/notifications/models/notification_model.dart';
import '../models/cyclefy_item.dart';
import '../models/item_form_data.dart';
import '../models/prd_models.dart';
import '../models/request_record.dart';

/// Koordinat default pengguna (Kampus Telkom University, Bojongsoang, Bandung)
/// untuk perhitungan jarak terdekat pada Lokasi Daur Ulang.
const double kUserDefaultLat = -6.9733;
const double kUserDefaultLng = 107.6305;

// ============================================================================
// 1. NOTIFICATIONS STATE
// ============================================================================

class NotificationsNotifier extends Notifier<List<NotificationModel>> {
  @override
  List<NotificationModel> build() => const [
        NotificationModel(
          title: 'Permintaan Barter Masuk dari User B',
          message:
              'Yudha Harwanto (User B) ingin barter "Buku UI/UX Design" untuk "Buku Pemrograman Flutter" milikmu.',
          time: 'Baru saja',
          type: 'barter',
          isRead: false,
        ),
        NotificationModel(
          title: 'Pengingat Jatuh Tempo (H-1)',
          message:
              'Peminjaman "Proyektor Mini Portable" milik Siti Rahma jatuh tempo besok.',
          time: '1 jam yang lalu',
          type: 'borrowing',
          isRead: false,
        ),
        NotificationModel(
          title: 'Permintaan Donasi Disetujui',
          message:
              'Siti Rahma menyetujui donasi "Tas Sekolah & Buku Tulis". Lakukan serah terima.',
          time: 'Kemarin',
          type: 'donation',
          isRead: true,
        ),
      ];

  void push({
    required String title,
    required String message,
    required String type,
  }) {
    state = [
      NotificationModel(
        title: title,
        message: message,
        time: 'Baru saja',
        type: type,
        isRead: false,
      ),
      ...state,
    ];
  }

  void markRead(int index) {
    if (index < 0 || index >= state.length) return;
    final n = state[index];
    final updated = List<NotificationModel>.from(state);
    updated[index] = NotificationModel(
      title: n.title,
      message: n.message,
      time: n.time,
      type: n.type,
      isRead: true,
    );
    state = updated;
  }

  void markAllRead() {
    state = state
        .map(
          (n) => NotificationModel(
            title: n.title,
            message: n.message,
            time: n.time,
            type: n.type,
            isRead: true,
          ),
        )
        .toList();
  }
}

final notificationsProvider =
    NotifierProvider<NotificationsNotifier, List<NotificationModel>>(
  NotificationsNotifier.new,
);

// ============================================================================
// 2. ITEMS & ITEM HISTORY STATE (USER-TO-USER)
// ============================================================================

class ItemsState {
  const ItemsState({
    required this.items,
    required this.history,
    required this.nextId,
  });

  final List<CyclefyItem> items;
  final List<ItemHistoryEntry> history;
  final int nextId;

  List<CyclefyItem> myItemsFor(int? userId) =>
      items.where((i) => i.isOwnedBy(userId)).toList();

  /// Semua barang yang tersedia dari seluruh pengguna (termasuk yang baru dipost User A/B).
  List<CyclefyItem> get availableItems =>
      items.where((i) => i.status == ItemStatus.available).toList();

  /// Barang yang sedang dipinjamkan antar-user agar terlihat di Dashboard.
  List<CyclefyItem> get activeBorrowedItems =>
      items.where((i) => i.status == ItemStatus.borrowed).toList();

  List<ItemHistoryEntry> historyFor(int? userId) => userId == null
      ? history
      : history.where((h) => h.ownerId == userId).toList();

  int countByStatusFor(int? userId, ItemStatus status) {
    final fromItems =
        items.where((i) => i.isOwnedBy(userId) && i.status == status).length;
    final fromHistory =
        historyFor(userId).where((h) => h.status == status).length;
    return fromHistory > fromItems ? fromHistory : fromItems;
  }

  ItemsState copyWith({
    List<CyclefyItem>? items,
    List<ItemHistoryEntry>? history,
    int? nextId,
  }) {
    return ItemsState(
      items: items ?? this.items,
      history: history ?? this.history,
      nextId: nextId ?? this.nextId,
    );
  }
}

class ItemsNotifier extends Notifier<ItemsState> {
  @override
  ItemsState build() {
    final now = DateTime.now();
    return ItemsState(
      nextId: 13,
      items: [
        // --- Barang milik User A (id: 1, M. Sholeh) ---
        CyclefyItem(
          id: 1,
          name: 'Buku Pemrograman Flutter',
          category: 'Buku',
          description:
              'Buku panduan belajar Flutter & Dart lengkap, halaman mulus tanpa coretan.',
          condition: 'Sangat baik',
          type: ItemType.barter,
          wantedItem: 'Buku UI/UX Design',
          ownerId: 1,
          ownerName: 'M. Sholeh (User A)',
          ownerContact: '081234567890',
          pickupLocation: 'Asrama Putra Tel-U',
          status: ItemStatus.available,
          updatedAt: now.subtract(const Duration(hours: 5)),
        ),
        CyclefyItem(
          id: 2,
          name: 'Baju Kaos Polos Katun (3 pcs)',
          category: 'Pakaian',
          description:
              '3 pcs kaos ukuran L layak pakai, sudah dicuci bersih untuk didonasikan ke sesama mahasiswa.',
          condition: 'Baik',
          type: ItemType.donation,
          ownerId: 1,
          ownerName: 'M. Sholeh (User A)',
          ownerContact: '081234567890',
          pickupLocation: 'Gedung TULT, Bojongsoang',
          status: ItemStatus.available,
          updatedAt: now.subtract(const Duration(hours: 8)),
        ),
        CyclefyItem(
          id: 3,
          name: 'Tripod Kamera 150cm',
          category: 'Aksesoris',
          description:
              'Tripod aluminium kokoh dengan tas penyimpanan, bisa dipinjam untuk tugas video atau dokumentasi.',
          condition: 'Sangat baik',
          type: ItemType.borrow,
          maxDurationDays: 4,
          borrowTerms: 'Dikembalikan lengkap dengan phone holder dan tasnya.',
          ownerId: 1,
          ownerName: 'M. Sholeh (User A)',
          ownerContact: '081234567890',
          pickupLocation: 'Sukapura, Bandung',
          status: ItemStatus.available,
          updatedAt: now.subtract(const Duration(days: 1)),
        ),
        CyclefyItem(
          id: 4,
          name: 'Headphone Bluetooth Studio',
          category: 'Elektronik',
          description:
              'Headphone wireless baterai awet 20 jam, cocok untuk kuliah daring dan coding.',
          condition: 'Baik',
          type: ItemType.sale,
          price: 175000,
          ownerId: 1,
          ownerName: 'M. Sholeh (User A)',
          ownerContact: '081234567890',
          pickupLocation: 'Sukapura, Bandung',
          status: ItemStatus.available,
          updatedAt: now.subtract(const Duration(days: 2)),
        ),
        CyclefyItem(
          id: 5,
          name: 'Kalkulator Saintifik Casio',
          category: 'Elektronik',
          description: 'Kalkulator kuliah teknik, sudah terjual ke mahasiswa baru.',
          condition: 'Baik',
          type: ItemType.sale,
          price: 120000,
          ownerId: 1,
          ownerName: 'M. Sholeh (User A)',
          ownerContact: '081234567890',
          status: ItemStatus.sold,
          relatedParty: 'Yudha Harwanto (User B)',
          updatedAt: now.subtract(const Duration(days: 5)),
        ),

        // --- Barang milik User B (id: 2, Yudha Harwanto) ---
        CyclefyItem(
          id: 6,
          name: 'Kamera DSLR Canon EOS',
          category: 'Elektronik',
          description:
              'Kamera DSLR + lensa kit 18-55mm siap dipinjamkan untuk tugas video atau acara himpunan.',
          condition: 'Sangat baik',
          type: ItemType.borrow,
          maxDurationDays: 3,
          borrowTerms: 'Dikembalikan dalam kondisi bersih dan baterai terisi.',
          ownerId: 2,
          ownerName: 'Yudha Harwanto (User B)',
          ownerContact: '082199887766',
          pickupLocation: 'Jl. Sukapura No. 18',
          status: ItemStatus.available,
          updatedAt: now.subtract(const Duration(hours: 3)),
        ),
        CyclefyItem(
          id: 7,
          name: 'Sepatu Sneakers Ukuran 42',
          category: 'Pakaian',
          description:
              'Sneakers kanvas bersih, sol masih tebal. Tertarik barter dengan tas ransel atau buku.',
          condition: 'Sangat baik',
          type: ItemType.barter,
          wantedItem: 'Tas Ransel Laptop',
          ownerId: 2,
          ownerName: 'Yudha Harwanto (User B)',
          ownerContact: '082199887766',
          pickupLocation: 'Bojongsoang',
          status: ItemStatus.available,
          updatedAt: now.subtract(const Duration(hours: 10)),
        ),
        CyclefyItem(
          id: 8,
          name: 'Meja Lipat Belajar Kos',
          category: 'Rumah Tangga',
          description:
              'Meja lipat kayu ringan untuk di kamar kos, mau didonasikan gratis karena sudah lulus.',
          condition: 'Baik',
          type: ItemType.donation,
          ownerId: 2,
          ownerName: 'Yudha Harwanto (User B)',
          ownerContact: '082199887766',
          pickupLocation: 'Kos Sukapura',
          status: ItemStatus.available,
          updatedAt: now.subtract(const Duration(days: 1)),
        ),

        // --- Barang milik Siti Rahma (id: 3) ---
        CyclefyItem(
          id: 9,
          name: 'Proyektor Mini Portable',
          category: 'Elektronik',
          description:
              'Proyektor mini HDMI untuk presentasi kelompok atau nonton bareng.',
          condition: 'Sangat baik',
          type: ItemType.borrow,
          maxDurationDays: 3,
          borrowTerms: 'Kabel HDMI & remote dikembalikan lengkap.',
          ownerId: 3,
          ownerName: 'Siti Rahma',
          ownerContact: '081277665544',
          pickupLocation: 'Jl. Sukabirus No. 12',
          status: ItemStatus.borrowed,
          relatedParty: 'M. Sholeh (User A)',
          updatedAt: now.subtract(const Duration(days: 2)),
        ),
        CyclefyItem(
          id: 10,
          name: 'Tas Sekolah & Paket Buku Tulis',
          category: 'Aksesoris',
          description:
              'Tas ransel layak pakai beserta paket buku tulis baru untuk donasi.',
          condition: 'Sangat baik',
          type: ItemType.donation,
          ownerId: 3,
          ownerName: 'Siti Rahma',
          ownerContact: '081277665544',
          pickupLocation: 'Sukabirus, Bandung',
          status: ItemStatus.available,
          updatedAt: now.subtract(const Duration(days: 1)),
        ),
        CyclefyItem(
          id: 11,
          name: 'Lampu Belajar LED Meja',
          category: 'Rumah Tangga',
          description:
              'Lampu meja 3 tingkat kecerahan, USB rechargeable, cocok untuk kos.',
          condition: 'Baik',
          type: ItemType.sale,
          price: 45000,
          ownerId: 3,
          ownerName: 'Siti Rahma',
          ownerContact: '081277665544',
          pickupLocation: 'Ciganitri, Bandung',
          status: ItemStatus.available,
          updatedAt: now.subtract(const Duration(days: 2)),
        ),
        CyclefyItem(
          id: 12,
          name: 'Tenda Camping Kapasitas 4',
          category: 'Lainnya',
          description: 'Tenda dome anti air untuk kegiatan outdoor / makrab.',
          condition: 'Baik',
          type: ItemType.borrow,
          maxDurationDays: 5,
          borrowTerms: 'Wajib dibersihkan sebelum dikembalikan.',
          ownerId: 3,
          ownerName: 'Siti Rahma',
          ownerContact: '081277665544',
          pickupLocation: 'Sukabirus, Bandung',
          status: ItemStatus.borrowed,
          relatedParty: 'Yudha Harwanto (User B)',
          updatedAt: now.subtract(const Duration(days: 4)),
        ),
      ],
      history: [
        ItemHistoryEntry(
          id: 'hist-1',
          itemId: 5,
          ownerId: 1,
          itemName: 'Kalkulator Saintifik Casio',
          category: 'Elektronik',
          status: ItemStatus.sold,
          transactionLabel: 'Penjualan',
          relatedParty: 'Yudha Harwanto (User B)',
          date: now.subtract(const Duration(days: 5)),
          note: 'Terjual Rp 120.000 (COD Kampus)',
        ),
        ItemHistoryEntry(
          id: 'hist-2',
          itemId: 90,
          ownerId: 1,
          itemName: 'Jaket Hoodie Kampus',
          category: 'Pakaian',
          status: ItemStatus.donated,
          transactionLabel: 'Donasi',
          relatedParty: 'Siti Rahma',
          date: now.subtract(const Duration(days: 8)),
          note: 'Serah terima terkonfirmasi antar-user',
        ),
        ItemHistoryEntry(
          id: 'hist-3',
          itemId: 91,
          ownerId: 1,
          itemName: 'Keyboard Mekanik 60%',
          category: 'Elektronik',
          status: ItemStatus.bartered,
          transactionLabel: 'Barter',
          relatedParty: 'Yudha Harwanto (User B)',
          date: now.subtract(const Duration(days: 12)),
          note: 'Ditukar dengan Mouse Wireless',
        ),
        ItemHistoryEntry(
          id: 'hist-4',
          itemId: 92,
          ownerId: 2,
          itemName: 'Mouse Wireless Logitech',
          category: 'Elektronik',
          status: ItemStatus.bartered,
          transactionLabel: 'Barter',
          relatedParty: 'M. Sholeh (User A)',
          date: now.subtract(const Duration(days: 12)),
          note: 'Ditukar dengan Keyboard Mekanik 60%',
        ),
      ],
    );
  }

  void saveItem(
    ItemFormData data, {
    int? id,
    required int ownerId,
    required String ownerName,
    String ownerContact = '081234567890',
  }) {
    final now = DateTime.now();
    if (id == null) {
      final newItem = CyclefyItem(
        id: state.nextId,
        name: data.name,
        category: data.category,
        description: data.description,
        condition: data.condition,
        type: data.type,
        ownerId: ownerId,
        ownerName: ownerName,
        ownerContact: ownerContact,
        pickupLocation: data.pickupLocation,
        wantedItem: data.wantedItem,
        maxDurationDays: data.maxDurationDays,
        borrowTerms: data.borrowTerms,
        price: data.price,
        previewBytes: data.previewBytes,
        updatedAt: now,
      );
      state = state.copyWith(
        items: [newItem, ...state.items],
        nextId: state.nextId + 1,
      );
      ref.read(notificationsProvider.notifier).push(
            title: 'Barang Baru Dipublikasikan',
            message:
                '$ownerName mempublikasikan "${data.name}" (${data.type.label}) di Dashboard.',
            type: data.type == ItemType.donation
                ? 'donation'
                : data.type == ItemType.borrow
                    ? 'borrowing'
                    : 'barter',
          );
    } else {
      final updated = state.items.map((item) {
        if (item.id != id) return item;
        return item.copyWith(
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
          previewBytes: data.previewBytes ?? item.previewBytes,
          updatedAt: now,
        );
      }).toList();
      state = state.copyWith(items: updated);
    }
  }

  void deleteItem(int id) {
    state = state.copyWith(
      items: state.items.where((i) => i.id != id).toList(),
    );
  }

  /// Mengubah status barang & otomatis mencatat ke Riwayat Transaksi.
  void updateStatus(
    int itemId,
    ItemStatus newStatus, {
    String relatedParty = 'Sesama Pengguna',
    String note = '',
  }) {
    final now = DateTime.now();
    CyclefyItem? target;
    final updatedItems = state.items.map((item) {
      if (item.id != itemId) return item;
      target = item.copyWith(
        status: newStatus,
        relatedParty: relatedParty,
        updatedAt: now,
      );
      return target!;
    }).toList();

    final updatedHistory = List<ItemHistoryEntry>.from(state.history);
    if (target != null && newStatus.isHistoryStatus) {
      updatedHistory.insert(
        0,
        ItemHistoryEntry(
          id: 'hist-${now.millisecondsSinceEpoch}',
          itemId: target!.id,
          ownerId: target!.ownerId,
          itemName: target!.name,
          category: target!.category,
          status: newStatus,
          transactionLabel: switch (newStatus) {
            ItemStatus.sold => 'Penjualan',
            ItemStatus.donated => 'Donasi',
            ItemStatus.bartered => 'Barter',
            ItemStatus.borrowed => 'Peminjaman',
            ItemStatus.recycled => 'Daur Ulang',
            _ => target!.type.label,
          },
          relatedParty: relatedParty,
          date: now,
          note: note.isEmpty ? 'Status diperbarui ke ${newStatus.label}' : note,
        ),
      );
      ref.read(notificationsProvider.notifier).push(
            title: 'Status Barang Diperbarui',
            message:
                '"${target!.name}" kini berstatus ${newStatus.label} dan tercatat di riwayat.',
            type: target!.type == ItemType.donation ? 'donation' : 'barter',
          );
    }

    state = state.copyWith(items: updatedItems, history: updatedHistory);
  }
}

final itemsProvider = NotifierProvider<ItemsNotifier, ItemsState>(
  ItemsNotifier.new,
);

// ============================================================================
// 3. TRANSACTIONS STATE (USER-TO-USER: PERMINTAAN MASUK & KELUAR)
// ============================================================================

class TransactionsNotifier extends Notifier<List<RequestRecord>> {
  @override
  List<RequestRecord> build() {
    final now = DateTime.now();
    return [
      // Permintaan MASUK untuk User A (dari User B) — siap disetujui/ditolak!
      RequestRecord(
        id: 'tx-u2u-barter-in',
        itemId: 1,
        type: RequestType.barter,
        itemName: 'Buku Pemrograman Flutter',
        itemEmoji: '📚',
        ownerId: 1,
        owner: 'M. Sholeh (User A)',
        ownerContact: '081234567890',
        requesterId: 2,
        requesterName: 'Yudha Harwanto (User B)',
        requesterContact: '082199887766',
        offeredItem: 'Buku UI/UX Design & Figma',
        message: 'Halo User A, yuk tukaran buku! Kondisi bukuku masih mulus.',
        createdAt: now.subtract(const Duration(hours: 2)),
        status: RequestStatus.menunggu,
      ),
      // Permintaan KELUAR dari User A ke User B — jika login User B, jadi Permintaan MASUK!
      RequestRecord(
        id: 'tx-u2u-borrow-out',
        itemId: 6,
        type: RequestType.borrowing,
        itemName: 'Kamera DSLR Canon EOS',
        itemEmoji: '📷',
        ownerId: 2,
        owner: 'Yudha Harwanto (User B)',
        ownerContact: '082199887766',
        requesterId: 1,
        requesterName: 'M. Sholeh (User A)',
        requesterContact: '081234567890',
        durationDays: 2,
        startDate: now.add(const Duration(days: 1)),
        endDate: now.add(const Duration(days: 3)),
        purpose: 'Dokumentasi acara himpunan',
        message: 'Boleh pinjam untuk hari Sabtu dan Minggu ya?',
        createdAt: now.subtract(const Duration(hours: 5)),
        status: RequestStatus.menunggu,
      ),
      // Peminjaman aktif H-1 Reminder (User A pinjam dari Siti Rahma)
      RequestRecord(
        id: 'tx-h1',
        itemId: 9,
        type: RequestType.borrowing,
        itemName: 'Proyektor Mini Portable',
        itemEmoji: '📽️',
        ownerId: 3,
        owner: 'Siti Rahma',
        ownerContact: '081277665544',
        requesterId: 1,
        requesterName: 'M. Sholeh (User A)',
        requesterContact: '081234567890',
        durationDays: 3,
        startDate: now.subtract(const Duration(days: 2)),
        endDate: now.add(const Duration(days: 1)),
        purpose: 'Presentasi tugas besar PPB',
        message: 'Terima kasih sudah meminjamkan!',
        createdAt: now.subtract(const Duration(days: 2)),
        status: RequestStatus.aktif,
        handoverConfirmed: true,
        handoverMethod: 'Kode Transaksi / QR',
        messages: [
          ChatMessage(
            id: 'm1',
            senderId: 3,
            senderName: 'Siti Rahma',
            text:
                'Halo, proyektor sudah saya serahkan ya. Jangan lupa kabel HDMI-nya.',
            sentAt: now.subtract(const Duration(days: 2)),
          ),
          ChatMessage(
            id: 'm2',
            senderId: 1,
            senderName: 'M. Sholeh (User A)',
            text: 'Siap kak, besok sore saya kembalikan di depan TULT.',
            sentAt: now.subtract(const Duration(hours: 6)),
          ),
        ],
      ),
      // Peminjaman terlambat (User B pinjam Tenda milik Siti Rahma)
      RequestRecord(
        id: 'tx-overdue',
        itemId: 12,
        type: RequestType.borrowing,
        itemName: 'Tenda Camping Kapasitas 4',
        itemEmoji: '⛺',
        ownerId: 3,
        owner: 'Siti Rahma',
        ownerContact: '081277665544',
        requesterId: 2,
        requesterName: 'Yudha Harwanto (User B)',
        requesterContact: '082199887766',
        durationDays: 3,
        startDate: now.subtract(const Duration(days: 5)),
        endDate: now.subtract(const Duration(days: 2)),
        purpose: 'Makrab himpunan mahasiswa',
        message: 'Akan dibersihkan sebelum kembali.',
        createdAt: now.subtract(const Duration(days: 5)),
        status: RequestStatus.aktif,
        handoverConfirmed: true,
        handoverMethod: 'Foto Bukti',
      ),
      // Donasi disetujui siap serah terima & chat (User A ambil dari Siti Rahma)
      RequestRecord(
        id: 'tx-don-approved',
        itemId: 10,
        type: RequestType.donation,
        itemName: 'Tas Sekolah & Paket Buku Tulis',
        itemEmoji: '🎒',
        ownerId: 3,
        owner: 'Siti Rahma',
        ownerContact: '081277665544',
        requesterId: 1,
        requesterName: 'M. Sholeh (User A)',
        requesterContact: '081234567890',
        purpose: 'Untuk adik tingkat yang membutuhkan',
        message: 'Terima kasih banyak atas donasinya!',
        createdAt: now.subtract(const Duration(days: 1)),
        status: RequestStatus.disetujui,
        messages: [
          ChatMessage(
            id: 'm3',
            senderId: 3,
            senderName: 'Siti Rahma',
            text: 'Silakan diambil besok di gerbang kampus jam 14.00 ya!',
            sentAt: now.subtract(const Duration(hours: 10)),
          ),
        ],
      ),
    ];
  }

  void addRequest(RequestRecord record) {
    state = [record, ...state];
    ref.read(notificationsProvider.notifier).push(
          title: 'Permintaan ${record.type.label} Baru',
          message:
              '${record.requesterName} mengajukan ${record.type.label.toLowerCase()} untuk "${record.itemName}" milik ${record.owner}.',
          type: record.isBarter
              ? 'barter'
              : record.isBorrowing
                  ? 'borrowing'
                  : 'donation',
        );
  }

  void updateStatus(String id, RequestStatus status) {
    RequestRecord? changed;
    state = state.map((r) {
      if (r.id != id) return r;
      r.status = status;
      changed = r;
      return r;
    }).toList();

    if (changed != null) {
      ref.read(notificationsProvider.notifier).push(
            title: 'Status ${changed!.type.label}: ${status.label}',
            message:
                'Transaksi "${changed!.itemName}" (${changed!.requesterName} ↔ ${changed!.owner}) kini ${status.label}.',
            type: changed!.isBarter
                ? 'barter'
                : changed!.isBorrowing
                    ? 'borrowing'
                    : 'donation',
          );
      if (changed!.itemId != null) {
        if (status == RequestStatus.selesai) {
          final targetItemStatus = changed!.isDonation
              ? ItemStatus.donated
              : changed!.isBarter
                  ? ItemStatus.bartered
                  : ItemStatus.available;
          ref.read(itemsProvider.notifier).updateStatus(
                changed!.itemId!,
                targetItemStatus,
                relatedParty: changed!.requesterName,
                note: changed!.isBorrowing
                    ? 'Barang telah dikembalikan oleh ${changed!.requesterName}'
                    : 'Transaksi ${changed!.type.label} selesai dengan ${changed!.requesterName}',
              );
        }
      }
    }
  }

  /// Konfirmasi serah terima dengan Kode Transaksi / QR atau Foto Bukti.
  void confirmHandover(
    String id, {
    required String method,
    Uint8List? proofPhotoBytes,
  }) {
    RequestRecord? changed;
    state = state.map((r) {
      if (r.id != id) return r;
      r.handoverConfirmed = true;
      r.handoverMethod = method;
      if (proofPhotoBytes != null) r.proofPhotoBytes = proofPhotoBytes;
      r.status = r.isBorrowing ? RequestStatus.aktif : RequestStatus.selesai;
      changed = r;
      return r;
    }).toList();

    if (changed != null) {
      ref.read(notificationsProvider.notifier).push(
            title: 'Serah Terima Terkonfirmasi',
            message:
                'Serah terima "${changed!.itemName}" dikonfirmasi via $method.',
            type: changed!.isBorrowing ? 'borrowing' : 'barter',
          );
      if (changed!.itemId != null) {
        final newStatus = changed!.isBorrowing
            ? ItemStatus.borrowed
            : changed!.isBarter
                ? ItemStatus.bartered
                : ItemStatus.donated;
        ref.read(itemsProvider.notifier).updateStatus(
              changed!.itemId!,
              newStatus,
              relatedParty: changed!.requesterName,
              note: 'Serah terima dikonfirmasi via $method',
            );
      }
    }
  }

  void addChatMessage(
    String id,
    String text, {
    required int senderId,
    required String senderName,
  }) {
    state = state.map((r) {
      if (r.id != id) return r;
      r.messages = [
        ...r.messages,
        ChatMessage(
          id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
          senderId: senderId,
          senderName: senderName,
          text: text,
          sentAt: DateTime.now(),
        ),
      ];
      return r;
    }).toList();
  }

  void submitReview(
    String id, {
    required int rating,
    required String comment,
    required String reviewerName,
    required String targetName,
  }) {
    state = state.map((r) {
      if (r.id != id) return r;
      r.rating = rating;
      r.reviewComment = comment;
      return r;
    }).toList();

    ref.read(reviewsProvider.notifier).addReview(
          AppReview(
            id: 'rev-${DateTime.now().millisecondsSinceEpoch}',
            reviewerName: reviewerName,
            targetName: targetName,
            targetType: 'user',
            rating: rating,
            comment: comment,
            createdAt: DateTime.now(),
          ),
        );
  }
}

final transactionsProvider =
    NotifierProvider<TransactionsNotifier, List<RequestRecord>>(
  TransactionsNotifier.new,
);

// ============================================================================
// 4. RECYCLING / DROP-OFF PLACES (KOMUNITAS — BISA DILIHAT SEMUA USER)
// ============================================================================

class PlacesNotifier extends Notifier<List<RecipientPlace>> {
  @override
  List<RecipientPlace> build() => const [
        RecipientPlace(
          id: 'place-1',
          name: 'Bank Sampah BojongSantos',
          description:
              'Pusat pengumpulan sampah daur ulang plastik, kertas, dan kardus di area Sukapura.',
          address: 'Jl. Sukapura No. 45, Bojongsoang, Bandung',
          latitude: -6.9702,
          longitude: 107.6328,
          phone: '081234567890',
          operatingHours: '08.00 - 16.00',
          operationalStatus: OperationalStatus.open,
          acceptedSpecs: [
            AcceptedItemSpec(
              category: 'Plastik',
              itemDetail: 'Botol PET, gelas plastik, wadah bersih',
              conditionNote: 'Bersih, kering, tanpa sisa cairan',
            ),
            AcceptedItemSpec(
              category: 'Kertas',
              itemDetail: 'Kertas HVS bekas, buku catatan, koran',
              conditionNote: 'Tidak basah atau berminyak',
            ),
            AcceptedItemSpec(
              category: 'Kardus',
              itemDetail: 'Kardus paket, boks pindahan',
              conditionNote: 'Dilipat rapi dan kering',
            ),
          ],
          verificationStatus: 'Active',
          rating: 4.8,
          reviewCount: 24,
        ),
        RecipientPlace(
          id: 'place-2',
          name: 'Tel-U Recycling Center',
          description:
              'Titik drop-off sampah elektronik (e-waste) dan plastik di sekitar kampus Telkom University.',
          address: 'Jl. Telekomunikasi No. 1, Terusan Buahbatu, Bandung',
          latitude: -6.9746,
          longitude: 107.6319,
          phone: '081298765432',
          operatingHours: '09.00 - 17.00',
          operationalStatus: OperationalStatus.full,
          acceptedSpecs: [
            AcceptedItemSpec(
              category: 'Elektronik',
              itemDetail: 'Kabel rusak, charger, mouse, keyboard bekas',
              conditionNote: 'Baterai dilepas jika memungkinkan',
            ),
            AcceptedItemSpec(
              category: 'Plastik',
              itemDetail: 'Botol minum & kemasan bersih',
              conditionNote: 'Sudah dibilas',
            ),
          ],
          verificationStatus: 'Active',
          rating: 4.6,
          reviewCount: 18,
        ),
        RecipientPlace(
          id: 'place-3',
          name: 'Komunitas Berbagi Sukabirus',
          description:
              'Titik donasi pakaian layak pakai, buku kuliah, dan perlengkapan kos mahasiswa.',
          address: 'Jl. Sukabirus No. 18, Citeureup, Bandung',
          latitude: -6.9788,
          longitude: 107.6281,
          phone: '082112345678',
          operatingHours: '08.00 - 18.00',
          operationalStatus: OperationalStatus.open,
          acceptedSpecs: [
            AcceptedItemSpec(
              category: 'Pakaian',
              itemDetail: 'Kemeja, jaket, kaos, tas kuliah',
              conditionNote: 'Layak pakai, bersih, tidak sobek',
            ),
            AcceptedItemSpec(
              category: 'Buku',
              itemDetail: 'Buku teks kuliah, novel, modul belajar',
              conditionNote: 'Halaman lengkap & terbaca',
            ),
          ],
          verificationStatus: 'Active',
          rating: 4.9,
          reviewCount: 31,
        ),
      ];

  void addPlace(RecipientPlace place) {
    state = [place, ...state];
  }

  void updatePlace(RecipientPlace updated) {
    state = state.map((p) => p.id == updated.id ? updated : p).toList();
  }

  void deletePlace(String id) {
    state = state.where((p) => p.id != id).toList();
  }

  void setOperationalStatus(String id, OperationalStatus status) {
    state = state
        .map((p) => p.id == id ? p.copyWith(operationalStatus: status) : p)
        .toList();
  }
}

final placesProvider = NotifierProvider<PlacesNotifier, List<RecipientPlace>>(
  PlacesNotifier.new,
);

// ============================================================================
// 5. DROP-OFF DELIVERIES (PENYALURAN KE LOKASI DAUR ULANG)
// ============================================================================

class DeliveriesNotifier extends Notifier<List<IncomingDelivery>> {
  @override
  List<IncomingDelivery> build() => const [];

  void addDelivery(IncomingDelivery delivery) {
    state = [delivery, ...state];
    ref.read(notificationsProvider.notifier).push(
          title: 'Penyaluran Daur Ulang Tercatat',
          message:
              'Kamu menjadwalkan drop-off "${delivery.itemName}" ke ${delivery.placeName}.',
          type: 'recycling',
        );
  }

  void updateStatus(String id, DeliveryStatus status, {Uint8List? proofPhoto}) {
    state = state
        .map((d) => d.id == id
            ? d.copyWith(status: status, proofPhotoBytes: proofPhoto)
            : d)
        .toList();
  }
}

final deliveriesProvider =
    NotifierProvider<DeliveriesNotifier, List<IncomingDelivery>>(
  DeliveriesNotifier.new,
);

// ============================================================================
// 6. WISHLIST / REQUEST ITEM STATE (ANTAR-USER)
// ============================================================================

class WishlistNotifier extends Notifier<List<WishlistRequest>> {
  @override
  List<WishlistRequest> build() {
    final now = DateTime.now();
    return [
      WishlistRequest(
        id: 'wish-1',
        requesterName: 'Yudha Harwanto (User B)',
        title: 'Cari Pinjaman Tripod untuk Syuting',
        category: 'Aksesoris',
        requestType: ItemType.borrow,
        description:
            'Butuh pinjam tripod tinggi minimal 140cm untuk tugas film pendek akhir pekan ini.',
        deadline: now.add(const Duration(days: 4)),
        createdAt: now.subtract(const Duration(hours: 8)),
      ),
      WishlistRequest(
        id: 'wish-2',
        requesterName: 'Siti Rahma',
        title: 'Butuh Buku Struktur Data & Algoritma',
        category: 'Buku',
        requestType: ItemType.barter,
        description:
            'Mencari barter atau donasi buku algoritma untuk persiapan praktikum semester ini.',
        deadline: now.add(const Duration(days: 7)),
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }

  void addWishlist(WishlistRequest req) {
    state = [req, ...state];
  }

  void addOffer(String id, String offerText) {
    state = state.map((w) {
      if (w.id != id) return w;
      return w.copyWith(offers: [...w.offers, offerText]);
    }).toList();
    ref.read(notificationsProvider.notifier).push(
          title: 'Tawaran Wishlist Baru',
          message: offerText,
          type: 'barter',
        );
  }
}

final wishlistProvider =
    NotifierProvider<WishlistNotifier, List<WishlistRequest>>(
  WishlistNotifier.new,
);

// ============================================================================
// 7. REVIEWS STATE
// ============================================================================

class ReviewsNotifier extends Notifier<List<AppReview>> {
  @override
  List<AppReview> build() {
    final now = DateTime.now();
    return [
      AppReview(
        id: 'rev-1',
        reviewerName: 'Yudha Harwanto (User B)',
        targetName: 'M. Sholeh (User A)',
        targetType: 'user',
        rating: 5,
        comment: 'Barang sesuai deskripsi, ramah, dan serah terima cepat!',
        createdAt: now.subtract(const Duration(days: 5)),
      ),
      AppReview(
        id: 'rev-2',
        reviewerName: 'M. Sholeh (User A)',
        targetName: 'Siti Rahma',
        targetType: 'user',
        rating: 5,
        comment: 'Proyektor berfungsi sangat baik dan komunikatif!',
        createdAt: now.subtract(const Duration(days: 3)),
      ),
    ];
  }

  void addReview(AppReview review) {
    state = [review, ...state];
  }
}

final reviewsProvider = NotifierProvider<ReviewsNotifier, List<AppReview>>(
  ReviewsNotifier.new,
);
