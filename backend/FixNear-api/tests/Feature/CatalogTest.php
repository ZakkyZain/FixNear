<?php

namespace Tests\Feature;

class CatalogTest extends ApiTestCase
{
    public function test_categories_are_grouped(): void
    {
        $this->getJson('/api/categories')->assertOk()
            ->assertJsonPath('groups.0.title', 'Perawatan & Pendingin')
            ->assertJsonPath('groups.0.items.0.name', 'Servis AC');
    }

    public function test_services_list_and_detail(): void
    {
        $this->getJson('/api/services?detail=1&sort=popular&limit=1')->assertOk()
            ->assertJsonPath('services.0.slug', 'cuci-ac-split')
            ->assertJsonCount(2, 'services.0.packages')
            ->assertJsonPath('services.0.includes.0', 'Pembersihan unit indoor & outdoor');

        // Tanpa detail=1, daftar tidak membawa includes/packages.
        $this->getJson('/api/services')->assertOk()->assertJsonMissingPath('services.0.packages');

        $this->getJson('/api/services?q=listrik')->assertOk()->assertJsonCount(3, 'services');
        $this->getJson('/api/services/cuci-ac-split')->assertOk()->assertJsonPath('reviews', []);
        $this->getJson('/api/services/tidak-ada')->assertNotFound()->assertJsonPath('message', 'Layanan tidak ditemukan');
    }

    public function test_promos_list_only_active_ones_in_order(): void
    {
        \App\Models\Promo::create(['title' => 'B', 'sort_order' => 2]);
        \App\Models\Promo::create(['title' => 'A', 'sort_order' => 1, 'service_slug' => 'cuci-ac-split']);
        \App\Models\Promo::create(['title' => 'Off', 'sort_order' => 0, 'active' => false]);

        $this->getJson('/api/promos')
            ->assertOk()
            ->assertJsonCount(2, 'promos')
            ->assertJsonPath('promos.0.title', 'A')
            ->assertJsonPath('promos.0.service_slug', 'cuci-ac-split')
            ->assertJsonPath('promos.1.cta_label', 'Pesan');
    }

    public function test_every_category_has_services(): void
    {
        $this->seed([\Database\Seeders\CategorySeeder::class, \Database\Seeders\ServiceSeeder::class]);

        $empty = \App\Models\Category::doesntHave('services')->pluck('name')->all();
        $this->assertSame([], $empty, 'Kategori tanpa layanan: '.implode(', ', $empty));
    }
}
