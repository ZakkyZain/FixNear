<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\SetOnlineRequest;
use App\Http\Requests\UpdateLocationAddressRequest;
use App\Http\Requests\UpdateProfileRequest;
use App\Http\Requests\UploadProfilePhotoRequest;
use App\Http\Resources\MeResource;
use App\Models\User;
use App\Support\Media;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class ProfileController extends Controller
{
    public function show(Request $request): MeResource
    {
        return new MeResource($request->user()->load('technicianProfile'));
    }

    public function update(UpdateProfileRequest $request): MeResource
    {
        /** @var User $user */
        $user = $request->user();
        $data = $request->validated();

        DB::transaction(function () use ($user, $data) {
            $user->update(['name' => $data['name'], 'whatsapp' => $data['whatsapp']]);

            if ($user->isTechnician()) {
                $fields = collect($data)->only(['business_name', 'category', 'description', 'rate_from', 'address', 'area'])->all();
                // Koordinat hanya diubah kalau dikirim.
                if (isset($data['latitude'], $data['longitude'])) {
                    $fields += ['latitude' => $data['latitude'], 'longitude' => $data['longitude']];
                }
                $user->technicianProfile()->update($fields);
            }
        });

        return new MeResource($user->fresh('technicianProfile'));
    }

    /** PUT /me/location (pelanggan). Simpan alamat "Teknisi datang ke" supaya tidak hilang saat login ulang. */
    public function location(UpdateLocationAddressRequest $request): MeResource
    {
        /** @var User $user */
        $user = $request->user();
        $user->forceFill($request->validated())->save();

        return new MeResource($user->fresh('technicianProfile'));
    }

    /** PUT /me/payment  body: {method}. Metode bayar bawaan pelanggan saat memesan. */
    public function payment(Request $request): MeResource
    {
        $data = $request->validate(
            ['method' => ['required', Rule::in(config('fixnear.payments'))]],
            ['method.required' => 'Pilih metode pembayaran', 'method.in' => 'Metode pembayaran tidak dikenal'],
        );
        /** @var User $user */
        $user = $request->user();
        $user->forceFill(['default_payment' => $data['method']])->save();

        return new MeResource($user->fresh('technicianProfile'));
    }

    /** POST /me/photo (multipart, field "photo"). Foto lama dihapus dari server. */
    public function photo(UploadProfilePhotoRequest $request): MeResource
    {
        /** @var User $user */
        $user = $request->user();
        $old = $user->photo;

        $user->update(['photo' => Media::store($request->file('photo'), 'avatars')]);
        Media::delete('avatars', $old);

        return new MeResource($user->fresh('technicianProfile'));
    }

    /** DELETE /me/photo. Aman dipanggil walau belum ada foto. */
    public function deletePhoto(Request $request): MeResource
    {
        /** @var User $user */
        $user = $request->user();
        $old = $user->photo;

        $user->update(['photo' => null]);
        Media::delete('avatars', $old);

        return new MeResource($user->fresh('technicianProfile'));
    }

    /** PUT /me/online (teknisi). Teknisi offline tidak menerima job dan tidak dipilih otomatis. */
    public function online(SetOnlineRequest $request): JsonResponse
    {
        $online = $request->boolean('online');
        $request->user()->technicianProfile()->update(['online' => $online]);

        return response()->json(['online' => $online]);
    }
}
