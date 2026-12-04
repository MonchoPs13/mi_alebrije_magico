# Mi Alebrije Mágico — developer commands. See SPEC.md §4 and docs/guides/.
#
# Linux: core package targets only (core-*, format, lint).
# macOS: everything.

SHELL := /bin/bash
.DEFAULT_GOAL := help

CORE_PKG    := Packages/AlebrijeCore
SWIFT       ?= swift
FORMAT_DIRS := $(wildcard Packages MiAlebrije MiAlebrijeTests MiAlebrijeUITests)
UNAME_S     := $(shell uname -s)

# Xcode settings (macOS only)
PROJECT := MiAlebrije.xcodeproj
SCHEME  := MiAlebrije
DEST    ?= platform=iOS Simulator,name=iPhone SE (3rd generation)

.PHONY: help core-build core-test format lint generate build test ui-test docs all-checks require-macos

help: ## List the available commands
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

# ---------------------------------------------------------------- Linux + macOS

core-build: ## Build the AlebrijeCore package
	$(SWIFT) build --package-path $(CORE_PKG)

core-test: ## Run the AlebrijeCore tests
	$(SWIFT) test --package-path $(CORE_PKG)

format: ## Reformat all Swift sources in place
	$(SWIFT) format --in-place --recursive --parallel $(FORMAT_DIRS)

lint: ## Check formatting and documentation rules (fails on any warning)
	$(SWIFT) format lint --strict --recursive --parallel $(FORMAT_DIRS)

# ---------------------------------------------------------------- macOS only

require-macos:
ifneq ($(UNAME_S),Darwin)
	@echo "This target requires macOS with Xcode. On Linux use: make core-build | core-test | format | lint" >&2
	@exit 1
endif

generate: require-macos ## Generate MiAlebrije.xcodeproj from project.yml (XcodeGen)
	xcodegen generate

build: generate ## Build the app for the simulator
	xcodebuild build -project $(PROJECT) -scheme $(SCHEME) -destination '$(DEST)'

test: generate ## Run app unit and snapshot tests
	xcodebuild test -project $(PROJECT) -scheme $(SCHEME) -destination '$(DEST)' -only-testing:MiAlebrijeTests

ui-test: generate ## Run XCUITest flows
	xcodebuild test -project $(PROJECT) -scheme $(SCHEME) -destination '$(DEST)' -only-testing:MiAlebrijeUITests

docs: generate ## Build DocC documentation into build/docs
	xcodebuild docbuild -project $(PROJECT) -scheme $(SCHEME) -destination 'generic/platform=iOS' -derivedDataPath build/docs

all-checks: lint core-test test ui-test ## Everything that must pass before a merge
