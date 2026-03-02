# API Platform Guide

## Decision: When to Use What?

```
Need an endpoint?
├─ Standard CRUD? → API Platform (#[ApiResource])
├─ Filtering/search? → API Platform + Filters
└─ Auth/webhook/complex logic? → Custom Controller (#[CustomOperation])
```

### Use API Platform For:
- ✅ CRUD operations (GET, POST, PUT, DELETE)
- ✅ Filtering & pagination
- ✅ Simple validation
- ✅ Embedded relations

### Use Custom Controllers For:
- ✅ Authentication (login, refresh, 2FA)
- ✅ Webhooks (Stripe, external)
- ✅ Complex business logic (multi-entity transactions)
- ✅ Non-RESTful actions (unlock, publish, mark-as-read)

---

## API Platform Resource

```php
<?php

declare(strict_types=1);

namespace App\Entity;

use ApiPlatform\Metadata\ApiResource;
use ApiPlatform\Metadata\{Get, GetCollection, Post, Put, Delete};
use Doctrine\ORM\Mapping as ORM;
use Symfony\Component\Serializer\Attribute\Groups;
use Symfony\Component\Validator\Constraints as Assert;

#[ApiResource(
    operations: [
        new GetCollection(),
        new Get(),
        new Post(security: "is_granted('ROLE_USER')"),
        new Put(security: "is_granted('ROLE_USER')"),
        new Delete(security: "is_granted('ROLE_ADMIN')"),
    ],
    normalizationContext: ['groups' => ['campaign:read']],
    denormalizationContext: ['groups' => ['campaign:write']],
)]
#[ORM\Entity]
final class Campaign
{
    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    #[Groups(['campaign:read'])]
    private ?int $id = null;

    #[ORM\Column]
    #[Groups(['campaign:read', 'campaign:write'])]
    #[Assert\NotBlank]
    #[Assert\Length(min: 3, max: 255)]
    private string $name;

    public function getId(): ?int
    {
        return $this->id;
    }

    public function getName(): string
    {
        return $this->name;
    }

    public function setName(string $name): void
    {
        $this->name = $name;
    }
}
```

**Automatically creates:**
- `GET /api/campaigns` - List all
- `GET /api/campaigns/{id}` - Get one
- `POST /api/campaigns` - Create (ROLE_USER)
- `PUT /api/campaigns/{id}` - Update (ROLE_USER)
- `DELETE /api/campaigns/{id}` - Delete (ROLE_ADMIN)

---

## Filters

```php
use ApiPlatform\Doctrine\Orm\Filter\{SearchFilter, DateFilter, OrderFilter};
use ApiPlatform\Metadata\ApiFilter;

#[ApiResource]
#[ApiFilter(SearchFilter::class, properties: [
    'name' => 'partial',
    'status' => 'exact',
    'brand.id' => 'exact',
])]
#[ApiFilter(DateFilter::class, properties: ['startDate'])]
#[ApiFilter(OrderFilter::class, properties: ['createdAt', 'name'])]
final class Campaign { }
```

**Usage:**
```
GET /api/campaigns?name=summer&status=active&order[createdAt]=desc
GET /api/campaigns?brand.id=5
GET /api/campaigns?startDate[after]=2025-01-01
```

---

## Custom Controller

```php
<?php

declare(strict_types=1);

namespace App\Controller;

use App\Attribute\CustomOperation;
use App\Entity\{Creator, User};
use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\Routing\Attribute\Route;
use Symfony\Component\Security\Http\Attribute\CurrentUser;

#[Route('/api')]
#[CustomOperation(
    summary: 'Creator-specific operations',
    description: 'Handles creator unlocking and token management',
    tags: ['Creator', 'Tokens'],
    responses: [
        200 => ['description' => 'Success'],
        400 => ['description' => 'Insufficient tokens'],
    ]
)]
final class CreatorController extends AbstractController
{
    public function __construct(
        private readonly TokenService $tokenService,
    ) {}

    #[Route('/creators/{id}/unlock', methods: ['POST'])]
    public function unlock(
        Creator $creator,
        #[CurrentUser] User $user,
    ): JsonResponse {
        $this->tokenService->unlockCreator($user, $creator);

        return $this->json(['success' => true]);
    }
}
```

**Key points:**
- Must have `#[CustomOperation]` attribute (enforced by PHPStan)
- Use `#[CurrentUser]` for authenticated user
- Use `EntityValueResolver` (type-hint entities directly)
- Routes automatically appear in OpenAPI docs

---

## Security

```php
// All operations require ROLE_USER
#[ApiResource(
    security: "is_granted('ROLE_USER')"
)]

// Per-operation security
#[ApiResource(
    operations: [
        new GetCollection(),  // Public
        new Post(security: "is_granted('ROLE_USER')"),
        new Delete(security: "is_granted('ROLE_ADMIN')"),
    ]
)]

// Item-level security (use voter)
#[ApiResource(
    operations: [
        new Put(security: "is_granted('EDIT', object)"),
    ]
)]
```

---

## Validation

```php
use Symfony\Component\Validator\Constraints as Assert;

#[ORM\Column]
#[Assert\NotBlank]
#[Assert\Length(min: 3, max: 255)]
private string $name;

#[ORM\Column]
#[Assert\Email]
private string $email;

#[ORM\Column]
#[Assert\Choice(['draft', 'published', 'archived'])]
private string $status;

#[ORM\Column]
#[Assert\GreaterThan(0)]
private int $price;
```

---

## Pagination

Default: 30 items per page

```php
// In entity
#[ApiResource(
    paginationItemsPerPage: 30,
    paginationMaximumItemsPerPage: 100,
)]

// Client usage
GET /api/campaigns?page=2&itemsPerPage=50
```

---

## Common Commands

```bash
# View API docs
open https://api.sc.local/api/docs

# Export OpenAPI spec
php bin/console api:openapi:export --yaml > openapi.yaml

# Make commands
make api-docs     # Show docs URL
make api-export   # Export OpenAPI spec
```

---

## Quick Examples

### API Platform Resource (CRUD)
```php
#[ApiResource]
#[ORM\Entity]
final class Post { }
```
Creates: GET, POST, PUT, DELETE automatically

### API Platform with Filters
```php
#[ApiResource]
#[ApiFilter(SearchFilter::class, properties: ['title' => 'partial'])]
final class Post { }
```
Usage: `GET /api/posts?title=symfony`

### Custom Controller
```php
#[Route('/api')]
#[CustomOperation(summary: 'Auth', tags: ['Auth'])]
final class AuthController extends AbstractController
{
    #[Route('/auth/login', methods: ['POST'])]
    public function login(): JsonResponse { }
}
```
Route appears in OpenAPI docs automatically
