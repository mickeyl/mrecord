.DEFAULT_GOAL := help

APP_DIR ?= /Applications
BIN_DIR ?= $(HOME)/.local/bin
APP := $(APP_DIR)/Bildfang.app
BUNDLE_ID := de.vanille-media.Bildfang

.PHONY: help build test install run stop uninstall reset-permission clean

help: ## Show this help.
	@awk 'BEGIN { printf "Bildfang developer targets\n\nUsage:\n  make <target>\n\nTargets:\n" } /^[a-zA-Z0-9_.-]+:.*##/ { split($$0, a, ":.*## "); printf "  %-18s %s\n", a[1], a[2] }' $(MAKEFILE_LIST)
	@printf '\nOverrides:\n  APP_DIR=%s\n  BIN_DIR=%s\n  SIGN_IDENTITY=<certificate>\n' '$(APP_DIR)' '$(BIN_DIR)'

build: ## Build and sign the app and the command line client.
	Scripts/package_app.sh

test: ## Run the test suite.
	swift test

# A second copy with the same bundle ID confuses macOS permissions, login items and the client.
install: build stop ## Install the app and mrecord, leaving a single copy of the app.
	rm -rf "$(APP)"
	ditto build/Bildfang.app "$(APP)"
	codesign --verify --strict "$(APP)"
	rm -rf build/Bildfang.app
	mkdir -p "$(BIN_DIR)"
	install -m 755 build/mrecord "$(BIN_DIR)/mrecord"

run: install ## Install and launch through LaunchServices, like a double-click.
	open "$(APP)"

stop: ## Quit a running instance, but never during a recording.
	@if pgrep -xq Bildfang; then \
		osascript -e 'tell application id "$(BUNDLE_ID)" to quit' >/dev/null || true; \
		for i in 1 2 3 4 5 6 7 8 9 10; do pgrep -xq Bildfang || exit 0; sleep 0.5; done; \
		echo "Bildfang is still running. Finish the recording or close its dialogs first." >&2; exit 1; \
	fi

uninstall: stop ## Remove the app and the client. Recordings stay.
	rm -rf "$(APP)"
	rm -f "$(BIN_DIR)/mrecord"

reset-permission: stop ## Forget the screen recording permission, so that macOS asks again.
	tccutil reset ScreenCapture $(BUNDLE_ID)

clean: ## Remove build artifacts.
	rm -rf build .build
