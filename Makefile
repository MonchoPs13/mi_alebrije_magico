# Mi Alebrije Mágico — developer commands. See SPEC.md §4 and docs/guides/.
#
# Linux: core package and asset targets (core-*, catalog-check, color-assets, placeholder-icon, placeholder-art,
# design-check, format, lint).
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
# Extra xcodebuild options for test, ui-test and ci-test, e.g. -resultBundlePath (used by .github/workflows/mac.yml)
XCODEBUILD_FLAGS ?=
# Where ci-build puts its products, so ci-test finds them
DERIVED ?= build/DerivedData

CATALOG     := MiAlebrije/Resources/catalog.json
# Art the catalog needs (parts, stickers, scenes…); colors and the icon are in Assets.xcassets
ASSETS      := MiAlebrije/Resources/Art.xcassets
STRINGS     := MiAlebrije/Resources/Localizable.xcstrings

COVERAGE_MIN := 90

ASSET_CATALOG := MiAlebrije/Resources/Assets.xcassets

.PHONY: help core-build core-test core-coverage catalog-check color-assets placeholder-icon placeholder-art design-check format lint generate build test ui-test ci-build ci-test docs all-checks require-macos

help: ## List the available commands
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

# ---------------------------------------------------------------- Linux + macOS

core-build: ## Build the AlebrijeCore package
	$(SWIFT) build --package-path $(CORE_PKG)

core-test: ## Run the AlebrijeCore tests
	$(SWIFT) test --package-path $(CORE_PKG)

core-coverage: ## Run the AlebrijeCore tests with coverage; fails below $(COVERAGE_MIN) %
	$(SWIFT) test --package-path $(CORE_PKG) --enable-code-coverage
	$(SWIFT) scripts/coverage-check.swift "$$($(SWIFT) test --package-path $(CORE_PKG) --show-codecov-path)" $(COVERAGE_MIN)

catalog-check: ## Check the app's catalog.json (plus art and strings once they exist)
	@if [ ! -f $(CATALOG) ]; then echo "catalog-check: skipped, $(CATALOG) doesn't exist yet"; exit 0; fi; \
	args="$(CATALOG)"; \
	if [ -d $(ASSETS) ]; then args="$$args --assets $(ASSETS)"; fi; \
	if [ -f $(STRINGS) ]; then args="$$args --strings $(STRINGS)"; fi; \
	$(SWIFT) run --package-path $(CORE_PKG) catalog-lint $$args

color-assets: ## Regenerate the app's color sets from ColorToken (ADR 0009)
	$(SWIFT) run --package-path $(CORE_PKG) color-assets $(ASSET_CATALOG)

placeholder-icon: ## Write the placeholder app icon (until release-polish delivers the real one)
	python3 scripts/make-placeholder-icon.py $(ASSET_CATALOG)/AppIcon.appiconset

placeholder-art: ## Redraw the placeholder art for catalog.json (never touches final art; ADR 0011)
	python3 scripts/make-placeholder-art.py $(CATALOG) $(ASSETS) --check

design-check: ## Fail if screens set colors, fonts or paddings by hand instead of using the design system
	scripts/design-check.sh MiAlebrije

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
	@command -v xcodegen >/dev/null || { echo "xcodegen not found: brew install xcodegen (see docs/guides/setup-mac.md)" >&2; exit 1; }
	xcodegen generate

build: generate ## Build the app for the simulator
	xcodebuild build -project $(PROJECT) -scheme $(SCHEME) -destination '$(DEST)'

test: generate ## Run app unit and snapshot tests
	xcodebuild test -project $(PROJECT) -scheme $(SCHEME) -destination '$(DEST)' -only-testing:MiAlebrijeTests $(XCODEBUILD_FLAGS)

ui-test: generate ## Run XCUITest flows
	xcodebuild test -project $(PROJECT) -scheme $(SCHEME) -destination '$(DEST)' -only-testing:MiAlebrijeUITests $(XCODEBUILD_FLAGS)

ci-build: generate ## Compile the app and both test targets once, running nothing (the cloud Mac's first step)
	xcodebuild build-for-testing -project $(PROJECT) -scheme $(SCHEME) -destination '$(DEST)' -derivedDataPath $(DERIVED)

ci-test: require-macos ## Run unit and UI tests together from the ci-build products, without building again
	xcodebuild test-without-building -project $(PROJECT) -scheme $(SCHEME) -destination '$(DEST)' -derivedDataPath $(DERIVED) $(XCODEBUILD_FLAGS)

docs: generate ## Build DocC documentation into build/docs
	xcodebuild docbuild -project $(PROJECT) -scheme $(SCHEME) -destination 'generic/platform=iOS' -derivedDataPath build/docs

all-checks: lint core-test test ui-test ## Everything that must pass before a merge
