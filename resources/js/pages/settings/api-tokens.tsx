import Heading from '@/components/heading';
import InputError from '@/components/input-error';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { destroy, index, store } from '@/routes/api-tokens';
import { Form, Head, usePage } from '@inertiajs/react';
import { toast } from 'sonner';

type ApiToken = {
    id: number;
    name: string;
    created_at: string;
    last_used_at: string | null;
};

export default function ApiTokens({ tokens }: { tokens: ApiToken[] }) {
    const flashToken = usePage().flash.createdToken;
    const createdToken = typeof flashToken === 'string' ? flashToken : undefined;

    return (
        <>
            <Head title="Access tokens" />

            <h1 className="sr-only">Access tokens</h1>

            <div className="space-y-8">
                <div className="space-y-6">
                    <Heading
                        variant="small"
                        title="Access tokens"
                        description="Create and manage tokens for accessing the API"
                    />

                    <Form action={store()} method="post" options={{ preserveScroll: true }} className="space-y-6">
                        {({ errors, processing }) => (
                            <>
                                <div className="grid gap-2">
                                    <Label htmlFor="name">Token name</Label>
                                    <Input
                                        id="name"
                                        name="name"
                                        required
                                        maxLength={255}
                                        placeholder="e.g. My application"
                                    />
                                    <InputError message={errors.name} />
                                </div>

                                <Button disabled={processing}>Generate token</Button>
                            </>
                        )}
                    </Form>
                </div>

                {createdToken && (
                    <div className="space-y-3 rounded-md border p-4">
                        <Heading
                            variant="small"
                            title="Your new API token"
                            description="Copy this token now. It will not be shown again."
                        />
                        <div className="flex flex-col gap-2 sm:flex-row">
                            <Input
                                aria-label="New API token"
                                readOnly
                                value={createdToken}
                                onFocus={(event) => event.currentTarget.select()}
                                className="font-mono"
                            />
                            <Button
                                type="button"
                                variant="outline"
                                onClick={() => {
                                    void navigator.clipboard
                                        .writeText(createdToken)
                                        .then(() => toast.success('Token copied.'))
                                        .catch(() =>
                                            toast.error('Unable to copy the token. Select and copy it manually.'),
                                        );
                                }}>
                                Copy
                            </Button>
                        </div>
                    </div>
                )}

                <div className="space-y-6">
                    <Heading
                        variant="small"
                        title="Existing tokens"
                        description="Revoke tokens that you no longer use"
                    />

                    {tokens.length === 0 ? (
                        <p className="text-muted-foreground text-sm">You have no API tokens.</p>
                    ) : (
                        <ul className="divide-y rounded-md border">
                            {tokens.map((token) => (
                                <li
                                    key={token.id}
                                    className="flex flex-col gap-4 p-4 sm:flex-row sm:items-center sm:justify-between">
                                    <div className="space-y-1">
                                        <p className="font-medium">{token.name}</p>
                                        <p className="text-muted-foreground text-sm">
                                            Created {new Date(token.created_at).toLocaleString()}
                                            {', '}Last used{' '}
                                            {token.last_used_at
                                                ? new Date(token.last_used_at).toLocaleString()
                                                : 'Never'}
                                        </p>
                                    </div>
                                    <Form action={destroy(token.id)} method="delete" options={{ preserveScroll: true }}>
                                        {({ processing }) => (
                                            <Button variant="destructive" disabled={processing}>
                                                Revoke
                                            </Button>
                                        )}
                                    </Form>
                                </li>
                            ))}
                        </ul>
                    )}
                </div>
            </div>
        </>
    );
}

ApiTokens.layout = {
    breadcrumbs: [
        {
            title: 'Access tokens',
            href: index(),
        },
    ],
};
