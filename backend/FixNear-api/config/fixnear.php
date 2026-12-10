<?php

return [
    // Ongkos kirim dan biaya aplikasi per pesanan (rupiah).
    'travel_fee' => 10000,
    'app_fee' => 5000,

    // Kode voucher => potongan (rupiah).
    'vouchers' => ['FIXHEMAT' => 15000],

    // Metode pembayaran yang diterima server (sama dengan pilihan di aplikasi).
    'payments' => [
        'QRIS', 'DANA', 'ShopeePay', 'GoPay',
        'Transfer BRI', 'Transfer BNI', 'Transfer BCA', 'Transfer Mandiri',
        'Bayar tunai ke teknisi',
    ],

    // Penarikan saldo teknisi (simulasi: dana dianggap langsung terkirim).
    'min_withdraw' => 10000,
    'banks' => ['BCA', 'BRI', 'BNI', 'Mandiri', 'DANA', 'GoPay', 'ShopeePay'],

    // Radius pencarian teknisi (km) untuk pencocokan otomatis dan antrean umum.
    'match_radius_km' => 20,

    // Foto masalah per pesanan dan batas ukuran tiap foto (KB).
    'order_photo_max' => 5,
    'photo_max_kb' => 2048,
];
