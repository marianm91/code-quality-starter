.PHONY: help install test cs phpstan rector qa qa-fix up down logs shell db-migrate db-reset api-docs

.DEFAULT_GOAL := help

DOCKER_COMPOSE = docker compose
PHP_CONTAINER = php
DB_CONTAINER = postgres

## —— 🎯 Makefile ———————————————————————————————————————————————————————————
help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'

## —— 🚀 Project Setup ————————————————————————————————————————————————————————
install: ## Install dependencies
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) composer install

up: ## Start all containers
	$(DOCKER_COMPOSE) up -d

down: ## Stop all containers
	$(DOCKER_COMPOSE) down

restart: down up ## Restart all containers

logs: ## Show logs
	$(DOCKER_COMPOSE) logs -f

shell: ## Access PHP container shell
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) sh

## —— 🧪 Testing ——————————————————————————————————————————————————————————————
test: ## Run tests
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) composer test

test-coverage: ## Run tests with coverage
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) composer test:coverage

## —— 🔍 Code Quality ————————————————————————————————————————————————————————
phpstan: ## Run PHPStan
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) composer phpstan

phpstan-baseline: ## Generate PHPStan baseline
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) composer phpstan:baseline

cs-check: ## Check code style
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) composer cs:check

cs-fix: ## Fix code style
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) composer cs:fix

rector: ## Run Rector
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) composer rector

rector-dry: ## Run Rector (dry run)
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) composer rector:dry

qa: ## Run all quality checks
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) composer qa

qa-fix: ## Run all quality fixes
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) composer qa:fix

## —— 🗄️ Database ————————————————————————————————————————————————————————————
db-create: ## Create database
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console doctrine:database:create --if-not-exists

db-migrate: ## Run migrations
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console doctrine:migrations:migrate --no-interaction

db-migration: ## Generate new migration
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console doctrine:migrations:generate

db-diff: ## Generate migration from diff
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console doctrine:migrations:diff

db-reset: ## Reset database
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console doctrine:database:drop --force --if-exists
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console doctrine:database:create
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console doctrine:migrations:migrate --no-interaction

db-fixtures: ## Load fixtures
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console doctrine:fixtures:load --no-interaction

db-setup: db-create db-migrate db-fixtures ## Setup database with fixtures

## —— 📚 API Platform ——————————————————————————————————————————————————————————
api-docs: ## View API documentation URL
	@echo "https://api.sc.local/api/docs"

api-export: ## Export OpenAPI spec
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console api:openapi:export --yaml > openapi.yaml
	@echo "OpenAPI spec exported to openapi.yaml"

## —— 🧹 Cleanup —————————————————————————————————————————————————————————————
cache-clear: ## Clear cache
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console cache:clear

cache-warmup: ## Warmup cache
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console cache:warmup

clean: ## Clean cache and logs
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) rm -rf var/cache/* var/log/*

## —— 🛠️ Development ————————————————————————————————————————————————————————
entity: ## Create new entity
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console make:entity

controller: ## Create new controller
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console make:controller

crud: ## Create CRUD controller
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console make:crud

test-unit: ## Create unit test
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console make:test

subscriber: ## Create event subscriber
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console make:subscriber

command: ## Create console command
	$(DOCKER_COMPOSE) exec $(PHP_CONTAINER) php bin/console make:command

## —— 🎨 Pre-commit ——————————————————————————————————————————————————————————
pre-commit: cs-fix rector phpstan test ## Run pre-commit checks
