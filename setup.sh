#!/bin/bash

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
PROJECT_NAME=${1:-my-symfony-project}
SYMFONY_VERSION="8.4"
TEMPLATE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo -e "${GREEN}╔═══════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║   Symfony 8.4 Starter Template Setup                 ║${NC}"
echo -e "${GREEN}║   Production-ready with strict quality standards     ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════════════╝${NC}"
echo ""

# Check if Symfony CLI is installed
if ! command -v symfony &> /dev/null; then
    echo -e "${RED}Error: Symfony CLI not found.${NC}"
    echo "Install from: https://symfony.com/download"
    exit 1
fi

# Create project
echo -e "${YELLOW}→ Creating Symfony ${SYMFONY_VERSION} project: ${PROJECT_NAME}${NC}"
symfony new "${PROJECT_NAME}" --version="${SYMFONY_VERSION}" --webapp --no-git

cd "${PROJECT_NAME}"

# Copy configuration files
echo -e "${YELLOW}→ Copying quality tool configurations${NC}"
cp "${TEMPLATE_DIR}/STARTER_TEMPLATE_phpstan.neon" phpstan.neon.dist
cp "${TEMPLATE_DIR}/STARTER_TEMPLATE_.php-cs-fixer.dist.php" .php-cs-fixer.dist.php
cp "${TEMPLATE_DIR}/STARTER_TEMPLATE_rector.php" rector.php
cp "${TEMPLATE_DIR}/STARTER_TEMPLATE_Makefile" Makefile

# Copy CI/CD
echo -e "${YELLOW}→ Setting up GitHub Actions${NC}"
mkdir -p .github/workflows
cp "${TEMPLATE_DIR}/STARTER_TEMPLATE_github_ci.yml" .github/workflows/ci.yml

# Copy documentation
echo -e "${YELLOW}→ Copying documentation${NC}"
mkdir -p docs
cp "${TEMPLATE_DIR}/API_PLATFORM_GUIDELINES.md" docs/
cp "${TEMPLATE_DIR}/API_PLATFORM_SETUP.md" docs/
cp "${TEMPLATE_DIR}/API_PLATFORM_CHEATSHEET.md" docs/
cp "${TEMPLATE_DIR}/README.md" docs/
cp "${TEMPLATE_DIR}/STARTER_TEMPLATE_README.md" README.md

# Copy source code
echo -e "${YELLOW}→ Copying source code (attributes, decorators, PHPStan rules)${NC}"
mkdir -p src/Attribute src/OpenApi src/PHPStan/Rule

# Find and copy source files
SRC_DIR="$(dirname "${TEMPLATE_DIR}")"
cp "${SRC_DIR}/src/Attribute/CustomOperation.php" src/Attribute/ 2>/dev/null || echo "Note: CustomOperation.php not found"
cp "${SRC_DIR}/src/OpenApi/CustomOperationDecorator.php" src/OpenApi/ 2>/dev/null || echo "Note: CustomOperationDecorator.php not found"
cp "${SRC_DIR}/src/PHPStan/Rule/"*.php src/PHPStan/Rule/ 2>/dev/null || echo "Note: PHPStan rules not found"

# Install dependencies
echo -e "${YELLOW}→ Installing core dependencies${NC}"
composer require \
    api-platform/core \
    doctrine/mongodb-odm-bundle \
    lexik/jwt-authentication-bundle \
    gesdinet/jwt-refresh-token-bundle \
    nelmio/cors-bundle \
    scheb/2fa-bundle \
    stripe/stripe-php \
    --no-interaction

echo -e "${YELLOW}→ Installing dev dependencies${NC}"
composer require --dev \
    phpstan/phpstan \
    phpstan/phpstan-symfony \
    phpstan/phpstan-doctrine \
    phpstan/phpstan-phpunit \
    phpstan/phpstan-strict-rules \
    phpstan/phpstan-deprecation-rules \
    friendsofphp/php-cs-fixer \
    rector/rector \
    dama/doctrine-test-bundle \
    --no-interaction

# Configure API Platform
echo -e "${YELLOW}→ Configuring API Platform${NC}"
cat > config/packages/api_platform.yaml <<EOF
api_platform:
    title: '${PROJECT_NAME} API'
    version: '1.0.0'
    description: 'API Platform + Custom Controllers'

    defaults:
        stateless: true
        cache_headers:
            vary: ['Content-Type', 'Authorization', 'Origin']

    enable_swagger_ui: true
    enable_swagger: true

    openapi:
        contact:
            name: API Support
        license:
            name: Proprietary

    mapping:
        paths:
            - '%kernel.project_dir%/src/Entity'

    doctrine:
        enabled: true

    formats:
        jsonld: ['application/ld+json']
        json: ['application/json']
        html: ['text/html']

    collection:
        pagination:
            enabled: true
            client_enabled: true
            client_items_per_page: true
            items_per_page: 30
            maximum_items_per_page: 100

    exception_to_status:
        Symfony\Component\Serializer\Exception\ExceptionInterface: 400
        ApiPlatform\Exception\InvalidArgumentException: 400
EOF

# Register OpenAPI decorator
echo -e "${YELLOW}→ Registering OpenAPI decorator${NC}"
cat >> config/services.yaml <<EOF

    # OpenAPI decorator for custom operations
    App\OpenApi\CustomOperationDecorator:
        decorates: 'api_platform.openapi.factory'
        arguments:
            \$decorated: '@.inner'
            \$router: '@router'
EOF

# Create .env.local
echo -e "${YELLOW}→ Creating .env.local${NC}"
cp .env .env.local

# Generate JWT keys
echo -e "${YELLOW}→ Generating JWT keys${NC}"
php bin/console lexik:jwt:generate-keypair --skip-if-exists

# Initialize git
echo -e "${YELLOW}→ Initializing Git repository${NC}"
git init
git add .
git commit -m "feat: initial commit with starter template

- PHPStan level 9 configuration
- PHP-CS-Fixer with Symfony standards
- Rector for automated refactoring
- API Platform + Custom Controllers hybrid
- Custom PHPStan rules (unused code, typed entities, API docs)
- GitHub Actions CI/CD pipeline
- Makefile with common commands
- Comprehensive documentation"

# Success message
echo ""
echo -e "${GREEN}╔═══════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║   ✓ Setup Complete!                                  ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo ""
echo -e "  1. ${GREEN}cd ${PROJECT_NAME}${NC}"
echo -e "  2. ${GREEN}Edit .env.local with your database credentials${NC}"
echo -e "  3. ${GREEN}make up${NC}               # Start Docker containers"
echo -e "  4. ${GREEN}make db-setup${NC}         # Setup database"
echo -e "  5. ${GREEN}make qa${NC}               # Run quality checks"
echo -e "  6. ${GREEN}make api-docs${NC}         # View API documentation"
echo ""
echo -e "${YELLOW}Documentation:${NC}"
echo -e "  - README.md                            # Project setup guide"
echo -e "  - docs/API_PLATFORM_GUIDELINES.md      # When to use what"
echo -e "  - docs/API_PLATFORM_SETUP.md           # Implementation guide"
echo -e "  - docs/API_PLATFORM_CHEATSHEET.md      # Quick reference"
echo ""
echo -e "${YELLOW}Quality tools configured:${NC}"
echo -e "  ✓ PHPStan level 9 (maximum strictness)"
echo -e "  ✓ PHP-CS-Fixer (PSR-12 + Symfony)"
echo -e "  ✓ Rector (automated refactoring)"
echo -e "  ✓ PHPUnit 11 (testing)"
echo -e "  ✓ Custom rules (unused code, typed entities, API docs)"
echo ""
echo -e "${GREEN}Happy coding! 🚀${NC}"
