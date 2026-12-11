/// Voucher dari server (`GET /vouchers`).
class Voucher {
  const Voucher({
    required this.code,
    required this.title,
    required this.description,
    required this.discount,
    required this.minSubtotal,
    required this.used,
    this.expiresAt,
  });

  factory Voucher.fromJson(Map<String, dynamic> j) => Voucher(
        code: j['code'] as String,
        title: j['title'] as String,
        description: j['description'] as String? ?? '',
        discount: (j['discount'] as num).toInt(),
        minSubtotal: (j['min_subtotal'] as num).toInt(),
        used: j['used'] as bool? ?? false,
        expiresAt: j['expires_at'] as String?,
      );

  final String code;
  final String title;
  final String description;
  final int discount;
  final int minSubtotal;
  final bool used;

  /// "2026-12-31" atau null bila tanpa batas waktu.
  final String? expiresAt;

  /// Bisa dipakai untuk biaya layanan sebesar [subtotal].
  bool usableFor(int subtotal) => !used && subtotal >= minSubtotal;

  /// "31/12/2026"
  String? get expiryLabel {
    final e = expiresAt;
    if (e == null || e.length < 10) return null;
    final p = e.substring(0, 10).split('-');
    return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : e;
  }
}

/// Hasil pengecekan kode voucher di server.
class VoucherCheck {
  const VoucherCheck(this.code, this.discount);

  final String code;
  final int discount;
}
