<!-- markdownlint-disable-file -->
# Implementation Details: KDE Plasma Wallpaper Hotspot Launcher Widget

## Context Reference

Sources: idea.md (Lines 1-12), .copilot-tracking/research/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-research.md, .copilot-tracking/research/subagents/2026-06-01/plasma-widget-architecture-research.md, .copilot-tracking/research/subagents/2026-06-01/hotspot-editor-qml-research.md, .copilot-tracking/research/subagents/2026-06-01/application-launching-research.md.

## Implementation Phase 1: Scaffold Plasma 6 Applet Package

<!-- parallelizable: false -->

### Step 1.1: Create the Plasma applet package structure

Create the Plasma 6 applet package and source tree using the current KDE package conventions. The package directory should be the installable applet payload, while source and build files live outside it.

Files:
* package/metadata.json - Plasma 6 applet metadata using KPackageStructure Plasma/Applet and X-Plasma-API-Minimum-Version 6.0.
* package/contents/ui/main.qml - PlasmoidItem entry point that forces fullRepresentation and disables the themed background.
* package/contents/config/main.xml - KConfig schema for hotspotsJson, editMode, and future settings.
* package/contents/config/config.qml - Configuration dialog tab registration.
* package/contents/ui/configGeneral.qml - General configuration UI shell.
* CMakeLists.txt - Project build entry for optional native helper and install packaging.
* src/ - Native launcher helper source directory.

Discrepancy references:
* DD-01: Selects a Plasma applet package rather than a wallpaper plugin or KWin-level integration.

Success criteria:
* The package folder matches KDE Plasma 6 applet layout.
* metadata.json contains a stable KPlugin.Id and Plasma 6 minimum API marker.
* main.qml loads as a PlasmoidItem and uses PlasmaCore.Types.NoBackground.

Context references:
* .copilot-tracking/research/subagents/2026-06-01/plasma-widget-architecture-research.md (Lines 45-93) - Canonical package structure.
* .copilot-tracking/research/subagents/2026-06-01/plasma-widget-architecture-research.md (Lines 96-132) - Metadata requirements.
* .copilot-tracking/research/subagents/2026-06-01/plasma-widget-architecture-research.md (Lines 135-171) - PlasmoidItem root requirements.

Dependencies:
* KDE Plasma 6 runtime and Qt 6 QML modules available locally.
* No implementation files currently exist, so create new files rather than modifying existing source.

### Step 1.2: Add local installation, archive, and development commands

Add repository documentation or scripts that make local install, .plasmoid archive creation, and test commands repeatable. Keep commands aligned with local tooling observed during research.

Files:
* README.md - Build, install, upgrade, local file archive, and test instructions for widget development.
* scripts/install-local.sh - Optional helper script for kpackagetool6 install or upgrade flow.
* scripts/package-plasmoid.sh - Optional helper script that creates a .plasmoid archive from package/ for Plasma's local file installation UI.

Success criteria:
* Instructions include kpackagetool6 --type Plasma/Applet --install package.
* Instructions include kpackagetool6 --type Plasma/Applet --upgrade package for iteration.
* Instructions mention plasmawindowed as the available local test runner and note that plasmoidviewer may require plasma-sdk.
* Instructions include creating a .plasmoid archive for GUI installation from local file, using kpackagetool6 directory install as the development path.

Context references:
* .copilot-tracking/research/subagents/2026-06-01/plasma-widget-architecture-research.md (Lines 21-42) - Local tooling and install commands.

Dependencies:
* Step 1.1 package metadata must define the final applet ID.

### Step 1.3: Validate scaffold phase

Run package validation after scaffold creation.

Validation commands:
* kpackagetool6 --type Plasma/Applet --install package - Verify the package can be installed locally.
* plasmawindowed com.github.ashish.wallpaperhotspotlauncher - Verify the applet loads in a windowed Plasma host.

## Implementation Phase 2: Build Rectangle Hotspot Editor and Runtime

<!-- parallelizable: false -->

### Step 2.1: Implement hotspot data model and persistence

Represent hotspots as JSON in plasmoid.configuration.hotspotsJson. Store geometry normalized to the widget bounds so resizing the applet preserves alignment with wallpaper elements.

Files:
* package/contents/config/main.xml - Add hotspotsJson String defaulting to [] and editMode Bool defaulting to true.
* package/contents/ui/HotspotEditor.qml - Parse, validate, mutate, and save hotspot JSON.
* package/contents/ui/hotspotDefaults.js - Optional shared factory for default hotspot style and geometry.

Discrepancy references:
* DR-03: Uses desktop ID text entry initially while leaving richer application picker as follow-on work.

Success criteria:
* Invalid or empty JSON recovers to an empty hotspot list without breaking the widget.
* Each hotspot records id, type, enabled, geometry, style, and launch target fields.
* Geometry is saved using normalized x, y, width, and height values between 0 and 1.

Context references:
* .copilot-tracking/research/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-research.md (Lines 224-242) - Configuration storage example.
* .copilot-tracking/research/subagents/2026-06-01/hotspot-editor-qml-research.md (Lines 24-57) - Plasma configuration and JSON persistence.

Dependencies:
* Implementation Phase 1 package configuration files exist.

### Step 2.2: Implement editable rectangular hotspots

Create a rectangle delegate with visible edit styling, drag-to-move behavior, corner resize handles, selection state, and bounds clamping. Keep launch disabled in edit mode.

Files:
* package/contents/ui/RectHotspot.qml - Rectangle rendering, selection, movement, resize handles, and double-click tap handling.
* package/contents/ui/HotspotEditor.qml - Repeater/ListModel integration, add/delete/select actions, and edit/run mode orchestration.

Discrepancy references:
* DD-02: Implements rectangles first and defers polygon creation/editing.

Success criteria:
* Users can create, select, move, resize, and delete rectangular hotspots.
* Edit mode shows handles and enough temporary opacity to locate transparent regions.
* Run mode hides handles, respects configured opacity/borders, and responds only to double click.
* Movement and resizing save normalized geometry back to hotspotsJson.

Context references:
* .copilot-tracking/research/subagents/2026-06-01/hotspot-editor-qml-research.md (Lines 59-100) - Rectangle drawing and pointer handler pattern.
* .copilot-tracking/research/subagents/2026-06-01/hotspot-editor-qml-research.md (Lines 102-152) - Resize handle pattern.

Dependencies:
* Step 2.1 data model and save function complete.

### Step 2.3: Implement styling and configuration controls

Expose controls for fill color, fill opacity, border color, border opacity, border visibility, border width, hotspot enabled state, and target desktop ID.

Files:
* package/contents/ui/HotspotEditor.qml - Inline editing controls or an inspector panel for selected hotspot properties.
* package/contents/ui/configGeneral.qml - Widget-level defaults such as default edit mode or default hotspot style.

Success criteria:
* A selected hotspot can be styled without editing JSON manually.
* Users can make fill and border fully transparent for normal use.
* Border visibility and width can be adjusted independently from fill opacity.
* Target desktop ID can be entered for the launch helper.

Context references:
* idea.md (Lines 2-12) - User requirement for transparent configurable regions and double-click app launch.
* .copilot-tracking/research/subagents/2026-06-01/hotspot-editor-qml-research.md (Lines 14-22) - Recommended baseline workflow.

Dependencies:
* Step 2.2 selected hotspot state exists.

### Step 2.4: Validate hotspot editor phase

Run QML load and package checks after editor implementation.

Validation commands:
* plasmawindowed com.github.ashish.wallpaperhotspotlauncher - Verify editor renders, creates hotspots, and persists settings after close/reopen.
* kpackagetool6 --type Plasma/Applet --upgrade package - Verify local upgrade flow keeps configuration readable.

## Implementation Phase 3: Add KDE-Native Application Launching

<!-- parallelizable: false -->

### Step 3.1: Implement C++ launcher helper

Expose a QML-invokable helper that accepts a desktop service/storage ID, resolves it through KService, and launches it using KIO::ApplicationLauncherJob.

Files:
* src/launcherhelper.h - QObject class with launchDesktopId(QString) invokable method.
* src/launcherhelper.cpp - KService lookup, validation, ApplicationLauncherJob startup, and error return handling.
* CMakeLists.txt - Link Qt6, KF6::Service, and KF6::KIOGui, then register the helper as a Qt 6 QML module or plugin imported by the applet.

Discrepancy references:
* DD-03: Requires a compiled helper instead of pure QML-only execution.

Success criteria:
* Empty or unknown desktop IDs fail without launching a shell command.
* Valid desktop storage IDs launch through ApplicationLauncherJob.
* The helper does not parse Exec fields or concatenate arbitrary shell strings.

Context references:
* .copilot-tracking/research/subagents/2026-06-01/application-launching-research.md (Lines 55-135) - Recommended KService and ApplicationLauncherJob approach.
* .copilot-tracking/research/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-research.md (Lines 34-34) - Selected launcher architecture summary.

Dependencies:
* KDE Frameworks 6 development packages for KService and KIOGui.
* Qt 6 QML module registration support through CMake.
* Implementation Phase 2 target desktop ID field complete.

### Step 3.2: Wire launch helper into run-mode hotspot actions

Register/import the helper for QML and call it from RectHotspot only when the widget is not in edit mode and the hotspot is enabled.

Files:
* package/contents/ui/main.qml - Instantiate or import the launcher helper for the editor.
* package/contents/ui/HotspotEditor.qml - Provide launchHotspot(hotspot) wrapper and surface launch failures.
* package/contents/ui/RectHotspot.qml - Trigger launchHotspot on double click in run mode.

Success criteria:
* Double-clicking a configured hotspot launches the configured application.
* Single click does not launch an application.
* Edit mode never launches applications while moving or resizing hotspots.
* Failed launch attempts do not corrupt hotspot configuration.

Context references:
* .copilot-tracking/research/subagents/2026-06-01/hotspot-editor-qml-research.md (Lines 59-100) - Double-tap handling in rectangle delegate.
* .copilot-tracking/research/subagents/2026-06-01/application-launching-research.md (Lines 443-446) - Final launcher recommendation.

Dependencies:
* Step 3.1 helper builds and is available to QML.

### Step 3.3: Validate launcher phase

Run focused build and launch validation.

Validation commands:
* cmake -S . -B build - Configure native helper build.
* cmake --build build - Compile helper and package integration.
* plasmawindowed com.github.ashish.wallpaperhotspotlauncher - Configure a known desktop ID such as org.kde.dolphin.desktop and verify double-click launch.

## Implementation Phase 4: Package, Document, and Final Validation

<!-- parallelizable: false -->

### Step 4.1: Finalize packaging and documentation

Document the local file installation path, package upgrade flow, expected applet placement behavior, and known limitations.

Files:
* README.md - Usage, installation, local file archive creation, configuration, development, troubleshooting, and limitations.
* package/metadata.json - Confirm version, description, icon, and category.
* CMakeLists.txt - Confirm install target layout for package and helper.
* scripts/package-plasmoid.sh - Confirm archive creation flow if implemented.

Discrepancy references:
* DR-01: Documents polygon deferral.
* DR-02: Documents multi-monitor and wallpaper scaling limitations.
* DR-03: Documents desktop ID entry as MVP app selection.

Success criteria:
* README explains rectangle-first MVP behavior and polygon follow-on status.
* README explains that input works only inside the applet bounds.
* README includes install, upgrade, and .plasmoid archive creation commands.

Context references:
* .copilot-tracking/research/subagents/2026-06-01/plasma-widget-architecture-research.md (Lines 174-226) - Desktop overlay feasibility and constraints.
* .copilot-tracking/research/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-research.md (Lines 37-46) - Follow-on research items.

Dependencies:
* Implementation Phases 1 through 3 complete.

### Step 4.2: Run full project validation

Execute all validation commands for the project.

Validation commands:
* cmake -S . -B build
* cmake --build build
* kpackagetool6 --type Plasma/Applet --install package or kpackagetool6 --type Plasma/Applet --upgrade package
* plasmawindowed com.github.ashish.wallpaperhotspotlauncher

Success criteria:
* Build completes without compiler or CMake errors.
* Applet installs or upgrades locally.
* Applet loads with transparent background.
* Hotspots can be created, styled, persisted, and used to launch an app by double click.

### Step 4.3: Fix minor validation issues

Iterate on lint, build, QML load, and package install failures when fixes are small and isolated. Do not expand scope into polygon editing, wallpaper plugin work, or application picker redesign during this phase.

Files:
* Files modified in previous phases as needed for validation fixes.

Success criteria:
* Minor validation failures are corrected.
* Blocking issues are documented with reproduction steps and recommended follow-on planning.

Dependencies:
* Step 4.2 validation results.

## Dependencies

* KDE Plasma 6 runtime.
* Qt 6 QML modules including QtQuick, QtQuick.Layouts, and KDE Plasma QML imports.
* KDE Frameworks 6 development packages for KService and KIOGui.
* CMake and a C++ compiler for the native launch helper.
* kpackagetool6 and plasmawindowed for local install and test.

## Success Criteria

* A locally installable Plasma 6 applet package exists.
* Users can create and resize rectangular transparent hotspots over wallpaper-aligned areas.
* Users can configure fill color, fill opacity, border color, border opacity, border visibility, and border width.
* Users can assign a desktop service/storage ID to a hotspot.
* Double-clicking a configured hotspot in run mode launches the configured application through KDE-native APIs.
* The implementation documents rectangle-first scope, polygon follow-on status, and applet-bound input limitations.
