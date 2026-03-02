<?php

namespace App\Attribute;

use Attribute;

/**
 * Marks a controller as containing custom operations that should be included in API Platform documentation.
 *
 * Use this attribute on controller classes that implement non-RESTful endpoints.
 * All routes in the controller will be automatically added to the OpenAPI specification.
 *
 * @see backend/docs/API_PLATFORM_GUIDELINES.md for usage guidelines
 */
#[Attribute(Attribute::TARGET_CLASS)]
class CustomOperation
{
    /**
     * @param string $summary Short description of the controller's purpose (shown in API docs)
     * @param string|null $description Detailed explanation of what this controller does
     * @param array<string> $tags OpenAPI tags for grouping endpoints (e.g., ['Auth', 'Users'])
     * @param array<int, array<string, mixed>> $responses Expected HTTP responses [statusCode => ['description' => 'text']]
     */
    public function __construct(
        public readonly string $summary,
        public readonly ?string $description = null,
        public readonly array $tags = [],
        public readonly array $responses = [],
    ) {
    }
}
