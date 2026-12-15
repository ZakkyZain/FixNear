<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\LoginRequest;
use App\Http\Requests\RegisterCustomerRequest;
use App\Http\Requests\RegisterTechnicianRequest;
use App\Http\Resources\UserResource;
use App\Models\Service;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;

class AuthController extends Controller
{
    public function registerCustomer(RegisterCustomerRequest $request): JsonResponse
    {
        $user = $this->createUser($request->validated(), User::CUSTOMER);

        return $this->session($user, 201);
    }

    public function registerTechnician(RegisterTechnicianRequest $request): JsonResponse
    {
        $data = $request->validated();

        $user = DB::transaction(function () use ($data) {
            $user = $this->createUser($data, User::TECHNICIAN);
            $user->technicianProfile()->create([
                'business_name' => $data['business_name'],
                'category' => $data['category'],
                'description' => $data['description'],
                'rate_from' => $data['rate_from'],
                'address' => $data['address'],
                'area' => $data['area'],
                'latitude' => $data['latitude'],
                'longitude' => $data['longitude'],
            ]);
            Service::seedDefaultsFor($user->load('technicianProfile'));

            return $user;
        });

        return $this->session($user, 201);
    }

    public function login(LoginRequest $request): JsonResponse
    {
        $user = User::where('email', strtolower(trim($request->email)))->first();

        // Hash tetap diperiksa walau email tidak ada, agar waktu respons tidak membocorkan email terdaftar.
        $hash = $user?->password ?? '$2y$12$abcdefghijklmnopqrstuuG7yZ1Q3cJk8pD1H2c8m9l0n1o2p3q4r';
        if (! Hash::check($request->password, $hash) || ! $user) {
            abort(401, 'Email atau password salah');
        }

        return $this->session($user, 200);
    }

    /** POST /login/google {access_token}. Email yang belum terdaftar dibuatkan akun pelanggan. */
    public function google(Request $request): JsonResponse
    {
        $token = $request->validate(['access_token' => ['required', 'string', 'max:4096']])['access_token'];
        $clientIds = array_filter(array_map('trim', explode(',', (string) config('services.google.client_ids'))));
        if (! $clientIds) {
            abort(503, 'Login Google belum diatur di server');
        }

        // aud wajib dicek: token milik aplikasi lain tidak boleh bisa dipakai masuk.
        $info = Http::get('https://oauth2.googleapis.com/tokeninfo', ['access_token' => $token]);
        if (! $info->ok() || ! in_array($info->json('aud'), $clientIds, true)) {
            abort(401, 'Login Google gagal, coba lagi');
        }

        $google = Http::withToken($token)->get('https://www.googleapis.com/oauth2/v3/userinfo');
        $email = strtolower((string) $google->json('email'));
        if (! $google->ok() || $email === '' || ! filter_var($google->json('email_verified'), FILTER_VALIDATE_BOOLEAN)) {
            abort(401, 'Email Google belum terverifikasi');
        }

        $user = User::where('email', $email)->first() ?? $this->createUser([
            'name' => Str::limit($google->json('name') ?: Str::before($email, '@'), 100, ''),
            'email' => $email,
            'whatsapp' => '',
            'password' => Str::random(40),
        ], User::CUSTOMER);

        return $this->session($user, 200);
    }

    /** Cabut token yang sedang dipakai. */
    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json(['message' => 'Berhasil keluar']);
    }

    private function createUser(array $data, string $role): User
    {
        $user = new User([
            'name' => $data['name'],
            'email' => $data['email'],
            'whatsapp' => $data['whatsapp'],
            'password' => $data['password'],
        ]);
        $user->role = $role;
        $user->status = 'active';   // 'pending' disiapkan kalau nanti ada verifikasi oleh admin
        $user->save();

        return $user;
    }

    private function session(User $user, int $status): JsonResponse
    {
        return response()->json([
            'user' => new UserResource($user),
            'token' => $user->createToken('mobile')->plainTextToken,
        ], $status);
    }
}
