<?php

namespace App\Actions\Fortify;

use Illuminate\Http\RedirectResponse;
use Laravel\Fortify\Contracts\LockoutResponse;
use Laravel\Fortify\Fortify;
use Laravel\Fortify\LoginRateLimiter;

class LoginLockoutResponse implements LockoutResponse
{
    public function __construct(private LoginRateLimiter $limiter)
    {
    }

    public function toResponse($request): RedirectResponse
    {
        $seconds = $this->limiter->availableIn($request);

        return redirect()->back()
            ->withInput($request->only(Fortify::username(), 'remember'))
            ->withErrors([
                Fortify::username() => [
                    trans('auth.throttle', [
                        'seconds' => $seconds,
                        'minutes' => ceil($seconds / 60),
                    ]),
                ],
            ]);
    }
}
