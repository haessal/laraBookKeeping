<?php

namespace Tests\Feature\Auth;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Fortify\Features;
use Tests\TestCase;

class RegistrationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        $this->skipUnlessFortifyHas(Features::registration());
    }

    public function test_registration_screen_can_be_rendered()
    {
        $response = $this->get(route('register'));

        $response->assertOk();
    }

    public function test_new_users_can_register()
    {
        $response = $this->post(route('register.store'), [
            'name' => 'Test-User',
            'email' => 'test@example.com',
            'password' => 'password',
            'password_confirmation' => 'password',
        ]);

        $this->assertAuthenticated();
        $response->assertRedirect(route('dashboard', absolute: false));
    }

    public function test_user_names_must_be_unique()
    {
        User::factory()->create([
            'name' => 'Duplicate-Name',
            'email' => 'first@example.com',
        ]);

        $response = $this->post(route('register.store'), [
            'name' => 'Duplicate-Name',
            'email' => 'second@example.com',
            'password' => 'password',
            'password_confirmation' => 'password',
        ]);

        $response->assertSessionHasErrors('name');
        $this->assertGuest();
    }

    public function test_users_cannot_register_with_an_email_already_in_use()
    {
        User::factory()->create([
            'name' => 'First-User',
            'email' => 'shared@example.com',
        ]);

        $response = $this->post(route('register.store'), [
            'name' => 'Second-User',
            'email' => 'shared@example.com',
            'password' => 'password',
            'password_confirmation' => 'password',
        ]);

        $response->assertSessionHasErrors('email');
        $this->assertGuest();
    }

    public function test_usernames_must_follow_the_username_format()
    {
        foreach (['-invalid', 'invalid-', 'invalid--name', 'invalid name', 'invalid_name'] as $name) {
            $response = $this->post(route('register.store'), [
                'name' => $name,
                'email' => str_replace(['-', ' ', '_'], '', $name).'@example.com',
                'password' => 'password',
                'password_confirmation' => 'password',
            ]);

            $response->assertSessionHasErrors('name');
        }
    }
}
