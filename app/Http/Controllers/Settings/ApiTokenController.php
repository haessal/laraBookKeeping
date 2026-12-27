<?php

namespace App\Http\Controllers\Settings;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Inertia\Inertia;
use Inertia\Response;

class ApiTokenController extends Controller
{
    public function index(Request $request): Response
    {
        return Inertia::render('settings/api-tokens', [
            'tokens' => $this->authenticatedUser($request)->tokens()
                ->latest()
                ->get(['id', 'name', 'created_at', 'last_used_at']),
        ]);
    }

    public function store(Request $request): RedirectResponse
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:255'],
        ]);

        $token = $this->authenticatedUser($request)->createToken($validated['name']);

        Inertia::flash('createdToken', $token->plainTextToken);
        Inertia::flash('toast', [
            'type' => 'success',
            'message' => __('API token created.'),
        ]);

        return to_route('api-tokens.index');
    }

    public function destroy(Request $request, int $token): RedirectResponse
    {
        $this->authenticatedUser($request)->tokens()
            ->whereKey($token)
            ->firstOrFail()
            ->delete();

        Inertia::flash('toast', [
            'type' => 'success',
            'message' => __('API token revoked.'),
        ]);

        return to_route('api-tokens.index');
    }

    private function authenticatedUser(Request $request): User
    {
        $user = $request->user();

        abort_unless($user instanceof User, 401);

        return $user;
    }
}
