<?php

use App\Models\Service;
use App\Models\User;
use Illuminate\Database\Migrations\Migration;

return new class extends Migration
{
    /** Teknisi lama belum punya layanan sendiri: salin layanan katalog sekategori. */
    public function up(): void
    {
        User::where('role', User::TECHNICIAN)->with('technicianProfile')->each(fn (User $u) => Service::seedDefaultsFor($u));
    }

    public function down(): void
    {
        // Data hasil salinan dibiarkan: teknisi mungkin sudah mengubah harganya.
    }
};
