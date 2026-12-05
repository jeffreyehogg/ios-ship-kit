.PHONY: help generate build test preflight screenshots frame asc-setup status sync

# Auto-detect project/scheme name (still works after ./scripts/init.sh renames ShipKitApp)
XCODEPROJ := $(shell ls -d *.xcodeproj 2>/dev/null | head -n 1)
SCHEME    := $(basename $(XCODEPROJ))

help: ## Show available commands
	@echo "iOS Ship Kit Commands:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  make %-14s %s\n", $$1, $$2}'

generate: ## Regenerate .xcodeproj from project.yml (via XcodeGen)
	xcodegen generate

build: ## Build the app for iOS Simulator
	@test -n "$(XCODEPROJ)" || $(MAKE) generate
	xcodebuild -project "$(XCODEPROJ)" -scheme "$(SCHEME)" \
		-destination 'generic/platform=iOS Simulator' \
		build CODE_SIGNING_ALLOWED=NO

test: ## Run unit tests on an available iPhone Simulator
	@test -n "$(XCODEPROJ)" || $(MAKE) generate
	@SIM_NAME="$$(xcrun simctl list devices available iPhone 2>/dev/null | grep -E 'iPhone [0-9]+' | tail -n 1 | cut -d'(' -f1 | xargs)"; \
	test -n "$$SIM_NAME" || (echo "No iPhone Simulator installed in Xcode." && exit 1); \
	echo "Testing $(SCHEME) on $$SIM_NAME..."; \
	xcodebuild test -project "$(XCODEPROJ)" -scheme "$(SCHEME)" \
		-destination "platform=iOS Simulator,name=$$SIM_NAME" \
		-only-testing:"$(SCHEME)Tests" CODE_SIGNING_ALLOWED=NO

preflight: ## Check App Store metadata, Guideline 2.3.7, versions, privacy & PNGs
	python3 scripts/preflight.py

screenshots: ## Capture 9:41 screenshots from Simulator + frame 6.9", 6.7", 6.3" PNGs
	./scripts/screenshots.sh

frame: ## Re-frame existing raw screenshots without launching Simulator
	swift scripts/frame_screenshots.swift

asc-setup: ## Optional: one-time wizard to connect App Store Connect API
	python3 scripts/asc_sync.py --setup

status: ## Optional: check App Store version & Xcode Cloud build status
	python3 scripts/asc_sync.py --status

sync: ## Optional: preview and sync APP_STORE.md copy to App Store Connect
	python3 scripts/asc_sync.py --sync-metadata
