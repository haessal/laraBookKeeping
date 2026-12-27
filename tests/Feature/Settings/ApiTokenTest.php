<?php

namespace Tests\Feature\Settings;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Inertia\Testing\AssertableInertia as Assert;
use Tests\TestCase;

class ApiTokenTest extends TestCase
{
    use RefreshDatabase;

    public function test_api_token_settings_page_is_displayed(): void
    {
        $user = User::factory()->create();
        $user->createToken('Existing app');

        $this->actingAs($user)
            ->withSession(['auth.password_confirmed_at' => time()])
            ->get(route('api-tokens.index'))
            ->assertOk()
            ->assertInertia(fn (Assert $page) => $page
                ->component('settings/api-tokens')
                ->where('tokens.0.name', 'Existing app')
                ->where('tokens.0.last_used_at', null),
            );
    }

    public function test_api_token_can_be_created_and_used_to_authenticate_api_requests(): void
    {
        $user = User::factory()->create();

        $this->actingAs($user)
            ->withSession(['auth.password_confirmed_at' => time()])
            ->post(route('api-tokens.store'), ['name' => 'My application'])
            ->assertRedirect(route('api-tokens.index'));

        $plainTextToken = session('inertia.flash_data.createdToken');
        $this->assertIsString($plainTextToken);

        $token = $user->tokens()->firstOrFail();
        $this->assertSame('My application', $token->name);
        $this->assertNotSame($plainTextToken, $token->token);

        $this->get(route('api-tokens.index'))
            ->assertInertia(fn (Assert $page) => $page
                ->component('settings/api-tokens')
                ->hasFlash('createdToken', $plainTextToken),
            );

        $this->withToken($plainTextToken)
            ->getJson('/api/user')
            ->assertOk()
            ->assertJsonPath('id', $user->id);
    }

    public function test_api_token_creation_requires_a_name(): void
    {
        $user = User::factory()->create();

        $this->actingAs($user)
            ->withSession(['auth.password_confirmed_at' => time()])
            ->from(route('api-tokens.index'))
            ->post(route('api-tokens.store'), [])
            ->assertSessionHasErrors('name');

        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_a_user_can_only_revoke_their_own_api_tokens(): void
    {
        $owner = User::factory()->create();
        $token = $owner->createToken('Owner token')->accessToken;
        $otherUser = User::factory()->create();

        $this->actingAs($otherUser)
            ->delete(route('api-tokens.destroy', $token->id))
            ->assertNotFound();

        $this->assertDatabaseHas('personal_access_tokens', ['id' => $token->id]);

        $this->actingAs($owner)
            ->delete(route('api-tokens.destroy', $token->id))
            ->assertRedirect(route('api-tokens.index'));

        $this->assertDatabaseMissing('personal_access_tokens', ['id' => $token->id]);
    }
}
