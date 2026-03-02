# Symfony 8.4 Starter Template

Production-ready Symfony template with strict type safety and automated quality checks.

## Quick Setup

### Option 1: Automated
```bash
./setup.sh my-project
cd my-project
make qa
```

### Option 2: Manual Copy
Copy files to your Symfony project:
```bash
cp phpstan.neon.dist /path/to/project/
cp .php-cs-fixer.dist.php /path/to/project/
cp rector.php /path/to/project/
cp Makefile /path/to/project/
cp -r src/* /path/to/project/src/
cp -r config/* /path/to/project/config/packages/
cp .github/workflows/ci.yml /path/to/project/.github/workflows/
```

Then install dependencies:
```bash
composer require api-platform/core lexik/jwt-authentication-bundle \
  nelmio/cors-bundle scheb/2fa-bundle

composer require --dev phpstan/phpstan phpstan/phpstan-symfony \
  phpstan/phpstan-doctrine phpstan/phpstan-strict-rules \
  friendsofphp/php-cs-fixer rector/rector
```

Add to `config/services.yaml`:
```yaml
services:
    App\OpenApi\CustomOperationDecorator:
        decorates: 'api_platform.openapi.factory'
        arguments:
            $decorated: '@.inner'
            $router: '@router'
```

## What's Included

### Backend Configuration
- `phpstan.neon.dist` - PHPStan level 9
- `.php-cs-fixer.dist.php` - PSR-12 + Symfony standards
- `rector.php` - Auto-refactoring
- `Makefile` - Common commands
- `composer.json` - Dependencies reference

### Frontend Configuration
- `tsconfig.json` - TypeScript strict mode
- `.eslintrc.json` - ESLint with strict TypeScript rules
- `.prettierrc.json` - Prettier code formatter
- `package.json` - Dependencies & scripts

### Source Code
- `src/Attribute/CustomOperation.php` - Controller attribute
- `src/OpenApi/CustomOperationDecorator.php` - OpenAPI generator
- `src/PHPStan/Rule/CustomOperationAttributeRule.php` - Custom rule for API docs

### API Platform Config
- `config/api_platform.yaml` - API Platform setup
- `config/services_additions.yaml` - Service definitions

### CI/CD
- `.github/workflows/ci.yml` - GitHub Actions pipeline

### Documentation
- `AGENTS.md` - Instructions for AI agents (coding conventions, architecture)
- `docs/API_PLATFORM.md` - API Platform guide (when to use, examples, reference)

## What Gets Enforced

### Backend
✅ Strict types (`declare(strict_types=1)`)
✅ Full type coverage (no mixed types)
✅ No unused code (PHPStan level 9)
✅ Final classes by default
✅ API documentation required
✅ PSR-12 + Symfony standards

### Frontend
✅ TypeScript strict mode
✅ No `any` types
✅ Explicit function return types
✅ No unused variables
✅ No `useMemo`/`useCallback`/`React.memo` (React Compiler)
✅ Named exports only
✅ Prettier formatting

## Daily Commands

### Backend
```bash
make qa          # Run all checks
make qa-fix      # Auto-fix issues
make phpstan     # Static analysis
make cs-fix      # Code style
make rector      # Refactoring
make test        # Run tests
```

### Frontend
```bash
npm run qa           # Run all checks (type-check + lint + format)
npm run qa:fix       # Auto-fix all issues
npm run type-check   # TypeScript check
npm run lint         # ESLint
npm run format       # Prettier
```

## Custom PHPStan Rule

**CustomOperationAttributeRule** - Enforces `#[CustomOperation]` attribute on custom controllers for API documentation

All other quality checks (unused code, typed properties, etc.) are handled by built-in PHPStan rules at level 9 with strict-rules extension.

## Code Examples

### API Platform Resource
```php
<?php

declare(strict_types=1);

namespace App\Entity;

use ApiPlatform\Metadata\ApiResource;
use Doctrine\ORM\Mapping as ORM;

#[ApiResource]
#[ORM\Entity]
final class Campaign
{
    #[ORM\Id]
    #[ORM\Column]
    private ?int $id = null;

    #[ORM\Column]
    private string $name;
}
```

### Custom Controller
```php
<?php

declare(strict_types=1);

namespace App\Controller;

use App\Attribute\CustomOperation;

#[Route('/api')]
#[CustomOperation(
    summary: 'Auth endpoints',
    tags: ['Auth'],
)]
final class AuthController extends AbstractController
{
    #[Route('/auth/login', methods: ['POST'])]
    public function login(): JsonResponse
    {
        // Implementation
    }
}
```

## Resources

- See `AGENTS.md` for full coding conventions and architecture guidelines
- See `docs/API_PLATFORM.md` for API Platform guide (when to use, examples, reference)
