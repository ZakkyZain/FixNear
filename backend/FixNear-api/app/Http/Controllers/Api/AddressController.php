<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\SavedAddressRequest;
use App\Models\SavedAddress;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/** Alamat tersimpan pelanggan. Maksimal 10; satu di antaranya boleh jadi alamat utama. */
class AddressController extends Controller
{
    private const MAX = 10;

    /** GET /addresses */
    public function index(Request $request): JsonResponse
    {
        $rows = $request->user()->savedAddresses()->orderByDesc('is_default')->orderBy('id')->get();

        return response()->json(['addresses' => $rows->map(fn (SavedAddress $a) => $this->row($a))->values()]);
    }

    /** POST /addresses */
    public function store(SavedAddressRequest $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        if ($user->savedAddresses()->count() >= self::MAX) {
            abort(422, 'Maksimal '.self::MAX.' alamat tersimpan');
        }

        $address = DB::transaction(function () use ($user, $request) {
            $v = $request->validated();
            // Alamat pertama otomatis jadi alamat utama.
            $default = ! $user->savedAddresses()->exists() || (bool) ($v['is_default'] ?? false);
            if ($default) {
                $user->savedAddresses()->update(['is_default' => false]);
            }

            return $user->savedAddresses()->create(array_merge($v, ['is_default' => $default]));
        });

        return response()->json(['address' => $this->row($address)], 201);
    }

    /** PUT /addresses/{id} */
    public function update(SavedAddressRequest $request, int $id): JsonResponse
    {
        $user = $request->user();
        $address = $this->own($user, $id);

        DB::transaction(function () use ($user, $address, $request) {
            $v = $request->validated();
            if ($v['is_default'] ?? false) {
                $user->savedAddresses()->whereKeyNot($address->id)->update(['is_default' => false]);
            }
            $address->update($v);
        });

        return response()->json(['address' => $this->row($address->refresh())]);
    }

    /** DELETE /addresses/{id}. Bila yang dihapus alamat utama, alamat terbaru berikutnya jadi utama. */
    public function destroy(Request $request, int $id): JsonResponse
    {
        $user = $request->user();
        $address = $this->own($user, $id);

        DB::transaction(function () use ($user, $address) {
            $wasDefault = $address->is_default;
            $address->delete();
            if ($wasDefault) {
                $user->savedAddresses()->latest('id')->first()?->update(['is_default' => true]);
            }
        });

        return response()->json(['deleted' => true]);
    }

    private function own(User $user, int $id): SavedAddress
    {
        return $user->savedAddresses()->whereKey($id)->first() ?? abort(404, 'Alamat tidak ditemukan');
    }

    private function row(SavedAddress $a): array
    {
        return [
            'id' => $a->id,
            'label' => $a->label,
            'address' => $a->address,
            'landmark' => $a->landmark,
            'latitude' => $a->latitude,
            'longitude' => $a->longitude,
            'is_default' => $a->is_default,
        ];
    }
}
