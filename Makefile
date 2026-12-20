.DEFAULT_GOAL := check

SHELL := /bin/bash -euo pipefail

BUILD_DIR ?= ./dist

.PHONY: install-deps
install-deps:
	go mod download

.PHONY: lint
lint:
	bun fmt --check
	golangci-lint fmt --diff
	golangci-lint run

.PHONY: lint-fix
lint-fix:
	bun fmt
	golangci-lint run --fix
	golangci-lint fmt

.PHONY: build
build:
	CGO_ENABLED=1 GOFLAGS="-buildvcs=false" \
	go build -trimpath -ldflags="-s -w" -o "$(BUILD_DIR)/telekilogram" ./cmd

.PHONY: check-generated
check-generated:
	go tool sqlc diff

.PHONY: check-deps
check-deps:
	go mod tidy -diff
	go mod verify

.PHONY: check-vulns
check-vulns:
	go tool govulncheck ./...

.PHONY: test
test:
	mkdir -p -- "$(BUILD_DIR)"
	go test \
		-race \
		-coverprofile="$(BUILD_DIR)/coverage.out" \
		-covermode=atomic \
		-coverpkg=./... \
		./...

.PHONY: check-coverage
check-coverage: test
	go tool go-test-coverage --config=./.testcoverage.yml --profile="$(BUILD_DIR)/coverage.out"

.PHONY: check-static
check-static: lint check-generated
	lefthook validate
	actionlint

.PHONY: check-static-fix
check-static-fix: lint-fix
	$(MAKE) check-static

.PHONY: check
check: check-static build check-deps check-vulns check-coverage

.PHONY: check-fix
check-fix: lint-fix
	$(MAKE) check

.PHONY: clean
clean:
	test -z "$(BUILD_DIR)" || rm -f -- "$(BUILD_DIR)/telekilogram" "$(BUILD_DIR)/coverage.out"

.PHONY: sqlc
sqlc:
	go tool sqlc generate
