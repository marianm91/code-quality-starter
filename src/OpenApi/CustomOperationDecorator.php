<?php

namespace App\OpenApi;

use ApiPlatform\OpenApi\Factory\OpenApiFactoryInterface;
use ApiPlatform\OpenApi\Model\Operation;
use ApiPlatform\OpenApi\Model\PathItem;
use ApiPlatform\OpenApi\Model\RequestBody;
use ApiPlatform\OpenApi\Model\Response as OpenApiResponse;
use ApiPlatform\OpenApi\OpenApi;
use App\Attribute\CustomOperation;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\Routing\Route;
use Symfony\Component\Routing\RouterInterface;

/**
 * Decorates the OpenAPI specification to include custom controller routes.
 *
 * This decorator scans all routes for controllers marked with #[CustomOperation]
 * and automatically adds them to the API Platform documentation.
 */
final class CustomOperationDecorator implements OpenApiFactoryInterface
{
    public function __construct(
        private readonly OpenApiFactoryInterface $decorated,
        private readonly RouterInterface $router,
    ) {
    }

    public function __invoke(array $context = []): OpenApi
    {
        $openApi = ($this->decorated)($context);

        $routeCollection = $this->router->getRouteCollection();

        foreach ($routeCollection as $routeName => $route) {
            if (!$this->isApiRoute($route)) {
                continue;
            }

            $controller = $route->getDefault('_controller');
            if (!$controller || !str_contains($controller, '::')) {
                continue;
            }

            [$controllerClass, $method] = explode('::', $controller, 2);

            if (!class_exists($controllerClass)) {
                continue;
            }

            $reflectionClass = new \ReflectionClass($controllerClass);
            $customOpAttribute = $reflectionClass->getAttributes(CustomOperation::class)[0] ?? null;

            if (!$customOpAttribute) {
                continue;
            }

            /** @var CustomOperation $customOp */
            $customOp = $customOpAttribute->newInstance();

            $this->addCustomRoute($openApi, $route, $routeName, $customOp, $method);
        }

        return $openApi;
    }

    private function isApiRoute(Route $route): bool
    {
        $path = $route->getPath();
        return str_starts_with($path, '/api/') && $path !== '/api/docs' && $path !== '/api/docs.json';
    }

    private function addCustomRoute(
        OpenApi $openApi,
        Route $route,
        string $routeName,
        CustomOperation $customOp,
        string $methodName
    ): void {
        $path = $route->getPath();
        $methods = $route->getMethods() ?: ['GET'];

        $paths = $openApi->getPaths();
        $pathItem = $paths->getPath($path) ?? new PathItem();

        foreach ($methods as $httpMethod) {
            $httpMethod = strtolower($httpMethod);

            $operation = new Operation(
                operationId: $routeName,
                tags: $customOp->tags ?: ['Custom'],
                responses: $this->buildResponses($customOp),
                summary: $customOp->summary,
                description: $customOp->description,
            );

            // Add request body for POST/PUT/PATCH
            if (in_array($httpMethod, ['post', 'put', 'patch'], true)) {
                $operation = $operation->withRequestBody(
                    new RequestBody(
                        description: 'Request payload',
                        content: new \ArrayObject([
                            'application/json' => [
                                'schema' => [
                                    'type' => 'object',
                                ],
                            ],
                        ]),
                    )
                );
            }

            $pathItem = match ($httpMethod) {
                'get' => $pathItem->withGet($operation),
                'post' => $pathItem->withPost($operation),
                'put' => $pathItem->withPut($operation),
                'patch' => $pathItem->withPatch($operation),
                'delete' => $pathItem->withDelete($operation),
                default => $pathItem,
            };
        }

        $paths->addPath($path, $pathItem);
    }

    private function buildResponses(CustomOperation $customOp): \ArrayObject
    {
        $responses = new \ArrayObject();

        if (empty($customOp->responses)) {
            $responses[Response::HTTP_OK] = new OpenApiResponse(description: 'Successful response');
            return $responses;
        }

        foreach ($customOp->responses as $statusCode => $responseData) {
            $description = $responseData['description'] ?? 'Response';
            $responses[$statusCode] = new OpenApiResponse(description: $description);
        }

        return $responses;
    }
}
