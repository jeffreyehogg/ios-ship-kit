.PHONY: help generate build test preflight screenshots frame asc-setup status dry-run sync

help: ## Show available commands
	@echo "iOS Ship Kit Commands:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  make %-14s %s\n", $$1, $$2}'

generate: ## Regenerate .xcodeproj from project.yml (via XcodeGen)
	xcodegen generate

build: ## Build the app for iOS Simulator
	@XCODEPROJ="$$(ls -d *.xcodeproj 2>/dev/null | head -n 1)"; \
	if [ -z "$$XCODEPROJ" ]; then xcodegen generate; XCODEPROJ="$$(ls -d *.xcodeproj 2>/dev/null | head -n 1)"; fi; \
	SCHEME="$${XCODEPROJ%.xcodeproj}"; \
	xcodebuild -project "$$XCODEPROJ" -scheme "$$SCHEME" \
		-destination 'generic/platform=iOS Simulator' \
		build CODE_SIGNING_ALLOWED=NO

test: ## Run unit tests on an available iPhone Simulator
	@XCODEPROJ="$$(ls -d *.xcodeproj 2>/dev/null | head -n 1)"; \
	if [ -z "$$XCODEPROJ" ]; then xcodegen generate; XCODEPROJ="$$(ls -d *.xcodeproj 2>/dev/null | head -n 1)"; fi; \
	SCHEME="$${XCODEPROJ%.xcodeproj}"; \
	SIM_INFO="$$(python3 -c 'import json,re,subprocess,sys; d=json.loads(subprocess.check_output(["xcrun","simctl","list","devices","available","-j"],text=True)); c=[(tuple(int(n) for n in re.findall(r"\d+",rt)),dev["name"],dev["udid"]) for rt,devs in d.get("devices",{}).items() if "iOS" in rt for dev in devs if dev.get("isAvailable") and "iPhone" in dev.get("name","")]; sys.exit(1) if not c else None; c.sort(key=lambda x:(x[0],x[1])); print(f"{c[-1][1]}|{c[-1][2]}")')" || (echo "No iPhone Simulator installed in Xcode." && exit 1); \
	SIM_NAME="$${SIM_INFO%%|*}"; \
	SIM_UDID="$${SIM_INFO#*|}"; \
	echo "Testing $$SCHEME on $$SIM_NAME ($$SIM_UDID)..."; \
	xcodebuild test -project "$$XCODEPROJ" -scheme "$$SCHEME" \
		-destination "platform=iOS Simulator,id=$$SIM_UDID" \
		-only-testing:"$${SCHEME}Tests" CODE_SIGNING_ALLOWED=NO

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

dry-run: ## Optional: preview App Store Connect metadata payload without writing
	python3 scripts/asc_sync.py --dry-run

sync: ## Optional: push APP_STORE.md copy to App Store Connect (run make dry-run first)
	python3 scripts/asc_sync.py --sync-metadata
