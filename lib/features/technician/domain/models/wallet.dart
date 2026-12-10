import 'package:flutter/foundation.dart';

import '../../../../core/api/api_client.dart';

/// Satu baris riwayat dompet: pemasukan dari pesanan, atau penarikan ke rekening.
class WalletTx {
  const WalletTx({
    required this.id,
    required this.isWithdrawal,
    required this.amount,
    required this.note,
    required this.createdAt,
    this.accountMasked,
    this.orderCode,
  });

  factory WalletTx.fromJson(Map<String, dynamic> j) => WalletTx(
        id: (j['id'] as num).toInt(),
        isWithdrawal: j['type'] == 'withdrawal',
        amount: (j['amount'] as num).toInt(),
        note: j['note'] as String? ?? '',
        createdAt: j['created_at'] as String? ?? '',
        accountMasked: j['account_masked'] as String?,
        orderCode: j['order_code'] as String?,
      );

  final int id;
  final bool isWithdrawal;
  final int amount;
  final String note;
  final String createdAt;
  final String? accountMasked;
  final String? orderCode;

  /// "2026-12-10 14:20:00" -> "10/12/2026 14:20"
  String get dateLabel {
    if (createdAt.length < 16) return createdAt;
    final d = createdAt.substring(0, 10).split('-');
    return d.length == 3 ? '${d[2]}/${d[1]}/${d[0]} ${createdAt.substring(11, 16)}' : createdAt;
  }
}

/// Isi dompet teknisi dari server (`GET /wallet`).
class WalletSummary {
  const WalletSummary({
    required this.balance,
    required this.earned,
    required this.withdrawn,
    required this.minWithdraw,
    required this.banks,
    required this.transactions,
  });

  factory WalletSummary.fromJson(Map<String, dynamic> j) => WalletSummary(
        balance: (j['balance'] as num).toInt(),
        earned: (j['earned'] as num).toInt(),
        withdrawn: (j['withdrawn'] as num).toInt(),
        minWithdraw: (j['min_withdraw'] as num).toInt(),
        banks: [for (final b in j['banks'] as List) '$b'],
        transactions: [for (final t in j['transactions'] as List) WalletTx.fromJson(t as Map<String, dynamic>)],
      );

  final int balance;
  final int earned;
  final int withdrawn;
  final int minWithdraw;
  final List<String> banks;
  final List<WalletTx> transactions;
}

class WalletStore {
  /// Null selama belum berhasil dimuat dari server.
  static final ValueNotifier<WalletSummary?> summary = ValueNotifier<WalletSummary?>(null);

  static void clear() => summary.value = null;

  static Future<void> refresh() async {
    try {
      summary.value = WalletSummary.fromJson(await ApiClient.get('/wallet'));
    } on ApiException {
      // data lama tetap tampil
    }
  }

  /// Tarik saldo ke rekening (simulasi). Melempar [ApiException] bila ditolak server.
  static Future<void> withdraw({
    required int amount,
    required String bank,
    required String accountNumber,
    required String accountName,
  }) async {
    final data = await ApiClient.post('/wallet/withdraw', body: {
      'amount': amount,
      'bank': bank,
      'account_number': accountNumber,
      'account_name': accountName,
    });
    summary.value = WalletSummary.fromJson(data);
  }
}
