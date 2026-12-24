import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../pages/app_theme.dart';

enum RequestType {
  donation('Donasi'),
  barter('Barter'),
  borrowing('Peminjaman');

  const RequestType(this.label);
  final String label;
}

enum RequestStatus {
  menunggu('Menunggu', AppColors.warning),
  disetujui('Disetujui', AppColors.success),
  aktif('Aktif Dipinjam', AppColors.info),
  terlambat('Terlambat', AppColors.error),
  selesai('Selesai', AppColors.info),
  ditolak('Ditolak', AppColors.error),
  dibatalkan('Dibatalkan', AppColors.gray600);

  final String label;
  final Color color;

  const RequestStatus(this.label, this.color);
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.sentAt,
  });

  final String id;
  final int senderId;
  final String senderName;
  final String text;
  final DateTime sentAt;

  bool isFrom(int? userId) => userId != null && senderId == userId;
}

class RequestRecord {
  final String id;
  final int? itemId;
  final RequestType type;
  final String itemName;
  final String itemEmoji;
  final int ownerId;
  final String owner;
  final String ownerContact;
  final int requesterId;
  final String requesterName;
  final String requesterContact;
  final String offeredItem;
  final int durationDays;
  final DateTime? startDate;
  final DateTime? endDate;
  final String purpose;
  final String message;
  final DateTime createdAt;
  final String handoverCode;
  RequestStatus status;
  bool handoverConfirmed;
  Uint8List? proofPhotoBytes;
  String handoverMethod;
  List<ChatMessage> messages;
  int? rating;
  String? reviewComment;

  RequestRecord({
    required this.id,
    this.itemId,
    required this.type,
    required this.itemName,
    required this.itemEmoji,
    this.ownerId = 2,
    required this.owner,
    this.ownerContact = '082199887766',
    this.requesterId = 1,
    this.requesterName = 'M. Sholeh (User A)',
    this.requesterContact = '081234567890',
    this.offeredItem = '',
    this.durationDays = 0,
    this.startDate,
    this.endDate,
    this.purpose = '',
    this.message = '',
    DateTime? createdAt,
    String? handoverCode,
    this.status = RequestStatus.menunggu,
    this.handoverConfirmed = false,
    this.proofPhotoBytes,
    this.handoverMethod = '',
    List<ChatMessage>? messages,
    this.rating,
    this.reviewComment,
  })  : createdAt = createdAt ?? DateTime.now(),
        handoverCode = handoverCode ?? _generateCode(id),
        messages = messages ?? [];

  static String _generateCode(String seed) {
    final hash = seed.codeUnits.fold<int>(1000, (a, b) => (a * 31 + b) % 9000);
    return 'CFY-${1000 + hash}';
  }

  bool get isBarter => type == RequestType.barter;
  bool get isBorrowing => type == RequestType.borrowing;
  bool get isDonation => type == RequestType.donation;

  /// Apakah transaksi ini merupakan Permintaan Masuk bagi user yang login (sebagai pemilik barang).
  bool isIncomingFor(int? userId) => userId != null && ownerId == userId;

  /// Apakah transaksi ini merupakan Permintaan Keluar yang diajukan user yang login.
  bool isOutgoingFor(int? userId) => userId != null && requesterId == userId;

  bool involvesUser(int? userId) =>
      isIncomingFor(userId) || isOutgoingFor(userId);

  /// Nama lawan transaksi relatif terhadap user yang sedang login.
  String counterpartNameFor(int? userId) =>
      isIncomingFor(userId) ? requesterName : owner;

  String counterpartContactFor(int? userId) =>
      isIncomingFor(userId) ? requesterContact : ownerContact;

  /// Deteksi otomatis peminjaman melewati `endDate`.
  bool get isOverdue {
    if (!isBorrowing || endDate == null) return false;
    if (status == RequestStatus.selesai ||
        status == RequestStatus.ditolak ||
        status == RequestStatus.dibatalkan ||
        status == RequestStatus.menunggu) {
      return false;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(endDate!.year, endDate!.month, endDate!.day);
    return today.isAfter(due);
  }

  /// Sisa hari sebelum jatuh tempo (negatif jika terlambat).
  int? get daysRemaining {
    if (!isBorrowing || endDate == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(endDate!.year, endDate!.month, endDate!.day);
    return due.difference(today).inDays;
  }

  /// Pengingat H-1 (besok atau hari ini jatuh tempo).
  bool get isDueSoon {
    if (!isBorrowing ||
        (status != RequestStatus.aktif && status != RequestStatus.disetujui)) {
      return false;
    }
    final rem = daysRemaining;
    return rem != null && rem >= 0 && rem <= 1;
  }

  RequestStatus get effectiveStatus =>
      isOverdue ? RequestStatus.terlambat : status;

  bool get canCoordinate =>
      effectiveStatus == RequestStatus.disetujui ||
      effectiveStatus == RequestStatus.aktif ||
      effectiveStatus == RequestStatus.terlambat;
}

String formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

String formatRupiah(int amount) {
  final str = amount.toString();
  final buf = StringBuffer();
  for (int i = 0; i < str.length; i++) {
    if (i > 0 && (str.length - i) % 3 == 0) buf.write('.');
    buf.write(str[i]);
  }
  return 'Rp $buf';
}
