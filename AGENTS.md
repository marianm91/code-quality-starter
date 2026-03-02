# AGENTS.md (v2.0 - Split Origin)

## 🎯 Quick Context
- **Stack**: Symfony 8.4 (API) + React 19 (SPA) + Caddy.
- **Local Domains**: `app.sc.local` (Frontend), `api.sc.local` (Backend).
- **Core Rule**: React Compiler is active. **No** `useMemo`, `useCallback`, or `React.memo`.

## 🛠️ Infrastructure (Split Method)
- **Frontend URL**: `https://app.sc.local`
- **Backend URL**: `https://api.sc.local/api`
- **Mercure URL**: `https://api.sc.local/.well-known/mercure`
- **Auth**: JWT (Short TTL) + Refresh Cookie (HttpOnly). `allow_credentials: true` is required in CORS.



## 🔧 Backend Conventions

### API Platform vs Custom Controllers
- **Default to API Platform**: Use `#[ApiResource]` on entities for standard CRUD operations.
- **Use Custom Controllers ONLY for**:
  - Complex business logic (multi-entity transactions, token systems)
  - Authentication flows (login, refresh, 2FA)
  - Webhooks (Stripe, external integrations)
  - Non-RESTful actions (unlock, publish, mark-as-read)
- **Custom Controller Rule**: MUST add `#[CustomOperation]` attribute to controller class for OpenAPI documentation.
- **Full Guide**: See `docs/API_PLATFORM.md`

### Standard Conventions
- **Controllers**: Use Symfony's `EntityValueResolver` — type-hint entities directly in controller method parameters (e.g., `show(Creator $creator)`) instead of manually fetching by ID. Symfony handles the 404 automatically.
- **Controller Users**: Use `#[CurrentUser]` to inject the authenticated user directly into controller methods (e.g., `create(#[CurrentUser] User $user)`).
- **File Uploads**: Use `#[MapUploadedFile]` to inject uploaded files directly into controller parameters with declarative `Assert` constraints. Never pull files manually from the Request object.
- **Migrations**: Always create a Doctrine migration in `backend/migrations/` for schema changes. Run via `docker compose exec php php bin/console doctrine:migrations:migrate`. Never use `doctrine:schema:update` alone.

### Code Quality Standards (Enforced by PHPStan Level 9 + Strict Rules)
- **Strict Typing**: ALWAYS add `declare(strict_types=1);` to every PHP file. No exceptions.
- **Type Coverage**: ALL properties, parameters, and return types MUST be typed. No mixed types.
- **Final Classes**: Make classes `final` by default unless inheritance is needed (enforced by PHP-CS-Fixer).
- **No Dead Code**: Unused code detected by PHPStan strict rules and Rector.
- **API Documentation**: Custom controllers MUST have `#[CustomOperation]` attribute (enforced by CustomOperationAttributeRule).
- **Quality Commands**:
  - `make phpstan` - Run static analysis (PHPStan level 9)
  - `make cs-fix` - Fix code style (PSR-12 + Symfony)
  - `make rector` - Auto-refactor code
  - `make qa` - Run all checks
  - `make qa-fix` - Auto-fix all issues

### Code Style Examples
```php
// ✅ GOOD: Strict types, typed properties, final class
<?php

declare(strict_types=1);

namespace App\Entity;

use Doctrine\ORM\Mapping as ORM;

#[ORM\Entity]
final class Campaign
{
    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    private ?int $id = null;

    #[ORM\Column]
    private string $name;

    public function getId(): ?int
    {
        return $this->id;
    }

    public function getName(): string
    {
        return $this->name;
    }
}

// ❌ BAD: Missing strict types, no type hints, not final
<?php
namespace App\Entity;

class Campaign
{
    private $id;
    private $name;

    public function getName() { return $this->name; }
}
```

## 🎨 Frontend Conventions (React 19 + TypeScript)

### React Compiler Rules
- **NO `useMemo`** - React Compiler optimizes automatically
- **NO `useCallback`** - React Compiler optimizes automatically
- **NO `React.memo`** - React Compiler optimizes automatically
- Let the compiler handle memoization. Write clean code without manual optimization.

### TypeScript Standards
- **Strict Mode**: ALWAYS enable `strict: true` in `tsconfig.json`
- **No `any`**: Use proper types. Use `unknown` if type is truly unknown.
- **Explicit Return Types**: Always specify return types on functions
- **No Type Assertions**: Avoid `as` unless absolutely necessary (use type guards)
- **Interface over Type**: Use `interface` for object shapes, `type` for unions/primitives

### Component Standards
- **Function Components Only**: No class components
- **Named Exports**: Export components by name, not default
- **Props Interface**: Always define props interface above component
- **Destructure Props**: Destructure in function parameters for clarity

### Code Style Examples

```tsx
// ✅ GOOD: Proper TypeScript, named export, explicit types
interface CampaignCardProps {
  campaign: Campaign;
  onEdit: (id: number) => void;
}

export function CampaignCard({ campaign, onEdit }: CampaignCardProps): JSX.Element {
  const handleClick = (): void => {
    onEdit(campaign.id);
  };

  return (
    <div onClick={handleClick}>
      <h3>{campaign.name}</h3>
    </div>
  );
}

// ❌ BAD: Default export, any types, no React Compiler awareness
export default function CampaignCard({ campaign, onEdit }: any) {
  const handleClick = useCallback(() => {  // ❌ Don't use useCallback
    onEdit(campaign.id);
  }, [campaign.id]);  // ❌ React Compiler handles this

  return <div onClick={handleClick}>{campaign.name}</div>;
}
```

### State Management
- **Server State**: Use TanStack Query (`useQuery`, `useMutation`)
- **Client State**: Use Zustand for global state
- **Local State**: Use `useState` for component-local state
- **Form State**: Use React Hook Form with Zod validation

### Hooks Conventions
- **Custom Hooks**: Prefix with `use` (e.g., `useAuth`, `useCampaigns`)
- **Fetch Data**: Use `useQuery` from TanStack Query
- **Mutations**: Use `useMutation` from TanStack Query
- **No Nested Hooks**: Don't call hooks inside loops/conditions

### Forms
```tsx
// ✅ GOOD: Zod + React Hook Form
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';

const schema = z.object({
  name: z.string().min(3).max(255),
  email: z.string().email(),
});

type FormData = z.infer<typeof schema>;

export function CampaignForm(): JSX.Element {
  const { register, handleSubmit, formState: { errors } } = useForm<FormData>({
    resolver: zodResolver(schema),
  });

  const onSubmit = (data: FormData): void => {
    // Handle submission
  };

  return (
    <form onSubmit={handleSubmit(onSubmit)}>
      <input {...register('name')} />
      {errors.name && <span>{errors.name.message}</span>}
    </form>
  );
}
```

### Styling
- **Tailwind First**: Use Tailwind utility classes by default
- **Component Classes**: Use `cn()` helper for conditional classes
- **SCSS Modules**: Only for complex component-specific styles
- **shadcn/ui**: Use components from `components/ui/` (already styled)

```tsx
// ✅ GOOD: Tailwind + cn() helper
import { cn } from '@/lib/utils';

export function Button({ variant = 'primary', children }: ButtonProps): JSX.Element {
  return (
    <button
      className={cn(
        'px-4 py-2 rounded',
        variant === 'primary' && 'bg-blue-500 text-white',
        variant === 'secondary' && 'bg-gray-200 text-gray-800'
      )}
    >
      {children}
    </button>
  );
}
```

### API Integration
```tsx
// ✅ GOOD: TanStack Query with proper typing
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';

interface Campaign {
  id: number;
  name: string;
}

export function useCampaigns() {
  return useQuery<Campaign[]>({
    queryKey: ['campaigns'],
    queryFn: async (): Promise<Campaign[]> => {
      const res = await fetch('/api/campaigns');
      return res.json();
    },
  });
}

export function useCreateCampaign() {
  const queryClient = useQueryClient();

  return useMutation({
    mutationFn: async (data: Omit<Campaign, 'id'>): Promise<Campaign> => {
      const res = await fetch('/api/campaigns', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(data),
      });
      return res.json();
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['campaigns'] });
    },
  });
}
```

### File Organization
```
src/
├── components/
│   ├── ui/                    # shadcn/ui components
│   ├── campaigns/             # Feature-specific components
│   └── layout/                # Layout components
├── hooks/
│   ├── useCampaigns.ts       # Custom hooks
│   └── useAuth.ts
├── lib/
│   ├── api.ts                # API client
│   └── utils.ts              # Utility functions
├── stores/
│   └── auth.ts               # Zustand stores
├── types/
│   └── index.ts              # Shared TypeScript types
└── locales/
    └── en.json               # i18n translations
```

### i18n
- **Every user-facing string** must have a translation key
- Use `useTranslation()` hook from react-i18next
- Keys should be descriptive: `campaign.create.title` not `t1`

```tsx
import { useTranslation } from 'react-i18next';

export function CampaignForm(): JSX.Element {
  const { t } = useTranslation();

  return (
    <div>
      <h1>{t('campaign.create.title')}</h1>
      <button>{t('common.save')}</button>
    </div>
  );
}
```

## ⚡ Agent Operational Shortcuts
- **New Feature**: Backend (DTO -> Service -> Controller) -> Frontend (Query Hook -> Component -> UI)
- **Forms**: Zod schema -> React Hook Form -> Submit mutation
- **Data Fetching**: Create `useQuery` hook -> Use in component
- **State**: Server state (TanStack Query) / Global (Zustand) / Local (useState)

## 📂 Source of Truth
- **Auth State**: Zustand (`stores/auth.ts`)
- **Server Data**: TanStack Query (cached, auto-refetch)
- **Styles**: Tailwind utility classes + shadcn/ui components
- **Types**: TypeScript interfaces (strict mode enabled)

## 🎁 Starter Template for New Projects
Location: `symfony-starter-template/` (23KB archive)

**Copy to new projects for:**
- PHPStan level 9 + CustomOperationAttributeRule (enforced API docs)
- PHP-CS-Fixer (PSR-12 + Symfony, strict types enforced)
- Rector (automated refactoring)
- API Platform + Custom Controllers (hybrid with unified OpenAPI)
- CI/CD (GitHub Actions with all checks)
- Use: `./setup.sh my-project` or copy files manually