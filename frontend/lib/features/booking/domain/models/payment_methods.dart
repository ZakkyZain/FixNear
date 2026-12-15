enum PaymentKind { qris, ewallet, bank, cash }

class PaymentMethod {
  const PaymentMethod(this.label, this.kind, {this.vaPrefix = ''});

  /// Nama yang disimpan di pesanan (`orders.payment`).
  final String label;
  final PaymentKind kind;

  /// Awalan nomor virtual account (hanya untuk bank).
  final String vaPrefix;

  static const qris = PaymentMethod('QRIS', PaymentKind.qris);
  static const dana = PaymentMethod('DANA', PaymentKind.ewallet);
  static const shopeePay = PaymentMethod('ShopeePay', PaymentKind.ewallet);
  static const goPay = PaymentMethod('GoPay', PaymentKind.ewallet);
  static const bri = PaymentMethod('Transfer BRI', PaymentKind.bank, vaPrefix: '26215');
  static const bni = PaymentMethod('Transfer BNI', PaymentKind.bank, vaPrefix: '8808');
  static const bca = PaymentMethod('Transfer BCA', PaymentKind.bank, vaPrefix: '39220');
  static const mandiri = PaymentMethod('Transfer Mandiri', PaymentKind.bank, vaPrefix: '88608');
  static const cash = PaymentMethod('Bayar tunai ke teknisi', PaymentKind.cash);

  /// Urutan tampil di halaman ringkasan, per kelompok.
  static const groups = <String, List<PaymentMethod>>{
    'QRIS': [qris],
    'E-wallet': [dana, shopeePay, goPay],
    'Transfer bank': [bri, bni, bca, mandiri],
    'Tunai': [cash],
  };

  static List<PaymentMethod> get all => [for (final g in groups.values) ...g];

  /// Metode dari nama tersimpan; null untuk nilai lama yang sudah tidak ada.
  static PaymentMethod? byLabel(String label) {
    for (final m in all) {
      if (m.label == label) return m;
    }
    return null;
  }
}
