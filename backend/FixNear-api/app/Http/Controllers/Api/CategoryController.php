<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Category;
use Illuminate\Http\JsonResponse;

class CategoryController extends Controller
{
    /** GET /categories -> {groups: [{title, items: [{id, name, icon}]}]} */
    public function index(): JsonResponse
    {
        $groups = Category::orderBy('sort_order')->orderBy('id')->get()
            ->groupBy('group_title')
            ->map(fn ($items, $title) => [
                'title' => $title,
                'items' => $items->map(fn ($c) => ['id' => $c->id, 'name' => $c->name, 'icon' => $c->icon])->all(),
            ])
            ->values();

        return response()->json(['groups' => $groups]);
    }
}
