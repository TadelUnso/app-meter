# Swift Testing in Command Line Tools (without full Xcode) ships as a separate
# framework; the SwiftPM test runner needs a global -F flag, otherwise
# canImport(Testing) == false and tests silently do not run.
FRAMEWORKS = /Library/Developer/CommandLineTools/Library/Developer/Frameworks
TESTFLAGS = -Xswiftc -F -Xswiftc $(FRAMEWORKS)

APP_NAME = App Meter
DIST = dist/$(APP_NAME).app
APPEX = $(DIST)/Contents/PlugIns/AppMeterWidgetExtension.appex

# macOS will not load a widget from an ad-hoc signed bundle, so local builds
# sign with a real identity. Override for another one: make app SIGN="…"
SIGN ?= Apple Development
# The hardened runtime turns on library validation, under which an ad-hoc main
# binary may not load the ad-hoc Sparkle.framework: dyld refuses and the app
# dies at launch. Only notarisation needs it, and that is release.yml's job.
RUNTIME = $(if $(filter -,$(SIGN)),,--options runtime)

.PHONY: run test app clean

run:
	swift run AppMeter

# make test               — run all tests
# make test FILTER=Layout — run only suites/tests matching FILTER
test:
	swift test $(TESTFLAGS) $(if $(FILTER),--filter $(FILTER))

app:
	swift build -c release
	rm -rf "$(DIST)"
	mkdir -p "$(DIST)/Contents/MacOS"
	cp .build/release/AppMeter "$(DIST)/Contents/MacOS/AppMeter"
	cp Resources/Info.plist "$(DIST)/Contents/Info.plist"
	mkdir -p "$(DIST)/Contents/Resources"
	cp Resources/AppIcon.icns "$(DIST)/Contents/Resources/AppIcon.icns"
	mkdir -p "$(DIST)/Contents/Frameworks"
	cp -R .build/release/Sparkle.framework "$(DIST)/Contents/Frameworks/Sparkle.framework"
	install_name_tool -add_rpath "@executable_path/../Frameworks" "$(DIST)/Contents/MacOS/AppMeter"
	mkdir -p "$(APPEX)/Contents/MacOS"
	cp .build/release/AppMeterWidgetExtension "$(APPEX)/Contents/MacOS/AppMeterWidgetExtension"
	cp Resources/Widget-Info.plist "$(APPEX)/Contents/Info.plist"
	plutil -replace CFBundleShortVersionString -string "$$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)" "$(APPEX)/Contents/Info.plist"
	plutil -replace CFBundleVersion -string "$$(plutil -extract CFBundleVersion raw Resources/Info.plist)" "$(APPEX)/Contents/Info.plist"
	codesign --force --sign "$(SIGN)" "$(DIST)/Contents/Frameworks/Sparkle.framework"
	codesign --force $(RUNTIME) --entitlements Resources/Widget.entitlements --sign "$(SIGN)" "$(APPEX)"
	codesign --force $(RUNTIME) --entitlements Resources/App.entitlements --sign "$(SIGN)" "$(DIST)"
	@echo "Done: $(DIST)"

clean:
	rm -rf .build dist
