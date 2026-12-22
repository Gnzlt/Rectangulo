BUILD   := build
APP     := $(BUILD)/Rectangulo.app
BIN     := $(APP)/Contents/MacOS/Rectangulo
DEST    := $(HOME)/Applications/Rectangulo.app
INSTALLED := $(DEST)/Contents/MacOS/Rectangulo
TARGET  := arm64-apple-macosx15.0
# A certificate keeps the Accessibility permission across rebuilds. Without one, signs ad hoc.
SIGN    ?= $(or $(shell security find-identity -v -p codesigning | awk '/Apple Development/ {print $$2; exit}'),-)

.PHONY: build test dist icon install uninstall status clean

build: $(BIN)

$(BIN): $(wildcard Sources/*.swift) Info.plist Resources/Rectangulo.icns Resources/Assets.car Makefile
	mkdir -p $(dir $@) $(APP)/Contents/Resources
	cp Resources/Rectangulo.icns Resources/Assets.car $(APP)/Contents/Resources/
	cp Info.plist $(APP)/Contents/Info.plist
	swiftc -O -whole-module-optimization -target $(TARGET) Sources/*.swift -o $@
	strip -x $@
	codesign --force --timestamp=none --sign "$(SIGN)" $(APP)

test:
	mkdir -p build
	swiftc Sources/Geometry.swift Sources/Update.swift Tests/main.swift -o build/tests
	./build/tests

# The download for GitHub releases. The release workflow signs it with the app's own certificate, so the
# Accessibility permission survives updates. Otherwise it's signed ad hoc. Neither contains personal details.
DIST_SIGN ?= -
dist: test
	rm -rf build/dist
	$(MAKE) build BUILD=build/dist SIGN=$(DIST_SIGN)
	ln -s /Applications build/dist/Applications  # To drag the app onto.
	hdiutil create -volname Rectangulo -srcfolder build/dist -format ULFO -ov build/Rectangulo.dmg
	rm -rf build/dist  # So Spotlight doesn't find a second app.

# Run after changing Resources/Rectangulo.icon. Needs Xcode; the results are committed so that building doesn't.
icon:
	mkdir -p build
	DEVELOPER_DIR=/Applications/Xcode.app xcrun actool "$(CURDIR)/Resources/Rectangulo.icon" \
		--compile "$(CURDIR)/Resources" --app-icon Rectangulo --output-partial-info-plist "$(CURDIR)/build/icon.plist" \
		--platform macosx --target-device mac --minimum-deployment-target 15.0 \
		--output-format human-readable-text --errors --warnings

install: test build
	-pkill -x Rectangulo
	mkdir -p "$(HOME)/Applications"
	rm -rf "$(DEST)"
	mv $(APP) "$(DEST)"  # Moved, not copied, so Spotlight finds only one.
	"$(INSTALLED)" --enable-login
	open "$(DEST)"

uninstall:
	-pkill -x Rectangulo
	-"$(INSTALLED)" --disable-login
	-tccutil reset Accessibility com.gnzlt.rectangulo  # Only works while the app exists.
	rm -rf "$(DEST)"
	-defaults delete com.gnzlt.rectangulo

status:
	@pgrep -x Rectangulo >/dev/null && echo "Running: yes" || echo "Running: no"
	@"$(INSTALLED)" --status

clean:
	rm -rf build
