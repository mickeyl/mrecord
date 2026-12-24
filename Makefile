.DEFAULT_GOAL := help

APP_DIR ?= /Applications
BIN_DIR ?= $(HOME)/.local/bin
APP := $(APP_DIR)/Bildfang.app
BUNDLE_ID := de.vanille-media.Bildfang
VERSION := $(shell /usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)
ARCHIVE := build/Bildfang-$(VERSION)-macOS.zip
NOTARY_PROFILE ?=
FOREIGN_CLIENT = { [ -e "$(BIN_DIR)/mrecord" ] || [ -L "$(BIN_DIR)/mrecord" ]; } && \
	case "$$(readlink "$(BIN_DIR)/mrecord")" in */Bildfang.app/Contents/Helpers/mrecord) false;; esac

.PHONY: help build test install run stop uninstall reset-permission package release clean

help: ## Show this help.
	@awk 'BEGIN { printf "Bildfang developer targets\n\nUsage:\n  make <target>\n\nTargets:\n" } /^[a-zA-Z0-9_.-]+:.*##/ { split($$0, a, ":.*## "); printf "  %-18s %s\n", a[1], a[2] }' $(MAKEFILE_LIST)
	@printf '\nOverrides:\n  APP_DIR=%s\n  BIN_DIR=%s\n  SIGN_IDENTITY=<certificate>\n  NOTARY_PROFILE=<notarytool profile>\n''$(APP_DIR)' '$(BIN_DIR)'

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
	@if $(FOREIGN_CLIENT); then \
		echo "$(BIN_DIR)/mrecord is not from Bildfang and stays. Set BIN_DIR to link the client elsewhere." >&2; \
	else \
		ln -sf "$(APP)/Contents/Helpers/mrecord" "$(BIN_DIR)/mrecord"; \
	fi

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
	@if $(FOREIGN_CLIENT); then \
		echo "$(BIN_DIR)/mrecord is not from Bildfang and stays." >&2; \
	else \
		rm -f "$(BIN_DIR)/mrecord"; \
	fi

reset-permission: stop ## Forget the screen recording permission, so that macOS asks again.
	tccutil reset ScreenCapture $(BUNDLE_ID)

package: ## Build a Developer ID archive for notarization.
	NOTARIZABLE=1 Scripts/package_app.sh
	ditto -c -k --keepParent --sequesterRsrc --zlibCompressionLevel 9 build/Bildfang.app $(ARCHIVE)

release: ## Notarize and staple the archive. Needs NOTARY_PROFILE, publishes nothing.
	@test -n "$(NOTARY_PROFILE)" || { echo "Set NOTARY_PROFILE to a notarytool keychain profile." >&2; exit 1; }
	@test -z "$$(git status --porcelain)" || { echo "Commit first, the build number counts commits." >&2; exit 1; }
	$(MAKE) test package
	xcrun notarytool submit $(ARCHIVE) --keychain-profile "$(NOTARY_PROFILE)" --wait
	xcrun stapler staple build/Bildfang.app
	spctl -a -vv -t exec build/Bildfang.app
	ditto -c -k --keepParent --sequesterRsrc --zlibCompressionLevel 9 build/Bildfang.app $(ARCHIVE)
	shasum -a 256 $(ARCHIVE)

clean: ## Remove build artifacts.
	rm -rf build .build
