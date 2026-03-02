<?php

namespace App\PHPStan\Rule;

use App\Attribute\CustomOperation;
use PhpParser\Node;
use PHPStan\Analyser\Scope;
use PHPStan\Node\InClassNode;
use PHPStan\Rules\Rule;
use PHPStan\Rules\RuleErrorBuilder;
use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;

/**
 * PHPStan rule that enforces the use of #[CustomOperation] attribute on custom controllers.
 *
 * This rule ensures that all controllers extending AbstractController and containing
 * routes under /api/ have the #[CustomOperation] attribute for proper API documentation.
 *
 * @implements Rule<InClassNode>
 */
class CustomOperationAttributeRule implements Rule
{
    public function getNodeType(): string
    {
        return InClassNode::class;
    }

    public function processNode(Node $node, Scope $scope): array
    {
        $classReflection = $node->getClassReflection();

        // Skip if not a controller
        if (!$classReflection->isSubclassOf(AbstractController::class)) {
            return [];
        }

        // Skip if already has CustomOperation attribute
        if ($this->hasCustomOperationAttribute($classReflection->getName())) {
            return [];
        }

        // Check if any method has an /api/ route
        if (!$this->hasApiRoutes($classReflection->getName())) {
            return [];
        }

        return [
            RuleErrorBuilder::message(
                sprintf(
                    'Controller "%s" contains API routes but is missing the #[CustomOperation] attribute. ' .
                    'Add the attribute to document these endpoints in the API specification. ' .
                    'See backend/docs/API_PLATFORM_GUIDELINES.md for details.',
                    $classReflection->getDisplayName()
                )
            )
            ->identifier('custom.missingCustomOperation')
            ->tip('Add: #[CustomOperation(summary: "Description", tags: ["YourTag"])]')
            ->build(),
        ];
    }

    private function hasCustomOperationAttribute(string $className): bool
    {
        try {
            $reflection = new \ReflectionClass($className);
            return !empty($reflection->getAttributes(CustomOperation::class));
        } catch (\ReflectionException) {
            return false;
        }
    }

    private function hasApiRoutes(string $className): bool
    {
        try {
            $reflection = new \ReflectionClass($className);

            // Check class-level Route attribute
            foreach ($reflection->getAttributes() as $attribute) {
                if ($attribute->getName() === 'Symfony\Component\Routing\Attribute\Route') {
                    $args = $attribute->getArguments();
                    $path = $args[0] ?? $args['path'] ?? null;
                    if ($path && str_starts_with($path, '/api/')) {
                        return true;
                    }
                }
            }

            // Check method-level Route attributes
            foreach ($reflection->getMethods() as $method) {
                foreach ($method->getAttributes() as $attribute) {
                    if ($attribute->getName() === 'Symfony\Component\Routing\Attribute\Route') {
                        $args = $attribute->getArguments();
                        $path = $args[0] ?? $args['path'] ?? null;
                        if ($path && str_starts_with($path, '/api/')) {
                            return true;
                        }
                    }
                }
            }

            return false;
        } catch (\ReflectionException) {
            return false;
        }
    }
}
