---
applyTo: '.copilot-tracking/changes/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-changes.md'
---
<!-- markdownlint-disable-file -->
# Implementation Plan: KDE Plasma Wallpaper Hotspot Launcher Widget

## Overview

Implement a locally installable KDE Plasma 6 desktop widget that lets users create transparent rectangular wallpaper hotspots, style them, assign desktop application IDs, and launch those applications on double click.

## Objectives

### User Requirements

* Create manually positioned and resized transparent desktop image areas that act as launchers — Source: idea.md (Lines 1-5)
* Build a KDE Plasma latest-version compatible widget installable from a local file through Plasma edit mode — Source: idea.md (Lines 8-9)
* Allow polygon or square/rectangle areas where each area launches one configured application on double click — Source: idea.md (Lines 11-11)
* Allow area customization for color, opacity, and borders while supporting normally transparent regions — Source: idea.md (Lines 12-12)

### Derived Objectives

* Implement rectangular hotspots first and defer polygon editing to follow-on work — Derived from: research identifies rectangles as straightforward while polygon hit testing and vertex editing increase complexity.
* Persist hotspot definitions as JSON in Plasma KConfig — Derived from: research recommends hotspotsJson for nested geometry, styling, and launcher metadata.
* Launch applications by desktop service/storage ID using a C++ helper — Derived from: research recommends KService and KIO::ApplicationLauncherJob for KDE-native desktop-file semantics.
* Document applet-bound input limitations — Derived from: research confirms a transparent applet can receive input only inside its own rectangular widget bounds.

## Context Summary

### Project Files

* idea.md - Source idea and user requirements for wallpaper-aligned transparent launch regions.
* .copilot-tracking/research/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-research.md - Primary research synthesis and selected architecture.
* .copilot-tracking/research/subagents/2026-06-01/plasma-widget-architecture-research.md - Plasma 6 applet package, metadata, installation, and desktop overlay feasibility.
* .copilot-tracking/research/subagents/2026-06-01/hotspot-editor-qml-research.md - QML editor, persistence, rectangle, resize, and polygon feasibility findings.
* .copilot-tracking/research/subagents/2026-06-01/application-launching-research.md - Application launching options and C++ helper recommendation.

### References

* KDE Plasma Widget setup documentation - Defines package layout, metadata, config files, and installable widget structure.
* KDE Plasma KF6 porting guide - Defines Plasma 6 PlasmoidItem root, metadata.json expectations, and unversioned imports.
* Qt Quick MouseArea and TapHandler documentation - Defines double-click/double-tap and pointer handling behavior.
* Freedesktop Desktop Entry specification - Defines desktop service IDs, Exec semantics, and why Exec should not be parsed manually.

### Standards References

* No .github/copilot-instructions.md exists in this workspace.
* .copilot-tracking/research/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-research.md (Lines 75-76) - Confirms no repository implementation conventions exist yet.

## Implementation Checklist

### [ ] Implementation Phase 1: Scaffold Plasma 6 Applet Package

<!-- parallelizable: false -->

* [ ] Step 1.1: Create the Plasma applet package structure
  * Details: .copilot-tracking/details/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-details.md (Lines 12-40)
* [ ] Step 1.2: Add local installation, .plasmoid archive, and development commands
  * Details: .copilot-tracking/details/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-details.md (Lines 42-61)
* [ ] Step 1.3: Validate scaffold phase
  * Details: .copilot-tracking/details/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-details.md (Lines 63-69)

### [ ] Implementation Phase 2: Build Rectangle Hotspot Editor and Runtime

<!-- parallelizable: false -->

* [ ] Step 2.1: Implement hotspot data model and persistence
  * Details: .copilot-tracking/details/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-details.md (Lines 75-97)
* [ ] Step 2.2: Implement editable rectangular hotspots
  * Details: .copilot-tracking/details/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-details.md (Lines 99-121)
* [ ] Step 2.3: Implement styling and configuration controls
  * Details: .copilot-tracking/details/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-details.md (Lines 123-142)
* [ ] Step 2.4: Validate hotspot editor phase
  * Details: .copilot-tracking/details/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-details.md (Lines 144-150)

### [ ] Implementation Phase 3: Add KDE-Native Application Launching

<!-- parallelizable: false -->

* [ ] Step 3.1: Implement C++ launcher helper
  * Details: .copilot-tracking/details/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-details.md (Lines 156-180)
* [ ] Step 3.2: Wire launch helper into run-mode hotspot actions
  * Details: .copilot-tracking/details/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-details.md (Lines 182-202)
* [ ] Step 3.3: Validate launcher phase
  * Details: .copilot-tracking/details/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-details.md (Lines 204-211)

### [ ] Implementation Phase 4: Package, Document, and Final Validation

<!-- parallelizable: false -->

* [ ] Step 4.1: Finalize packaging and documentation
  * Details: .copilot-tracking/details/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-details.md (Lines 217-242)
* [ ] Step 4.2: Run full project validation
  * Details: .copilot-tracking/details/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-details.md (Lines 244-258)
* [ ] Step 4.3: Fix minor validation issues
  * Details: .copilot-tracking/details/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-details.md (Lines 260-272)

## Planning Log

See .copilot-tracking/plans/logs/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-log.md for discrepancy tracking, implementation paths considered, and suggested follow-on work.

## Dependencies

* KDE Plasma 6 runtime.
* Qt 6 QML modules including QtQuick, QtQuick.Layouts, and KDE Plasma QML imports.
* KDE Frameworks 6 development packages for KService and KIOGui.
* Qt 6 CMake support for registering the native launcher helper as an importable QML module or plugin.
* CMake and a C++ compiler for the native launch helper.
* kpackagetool6 and plasmawindowed for local install and test.

## Success Criteria

* A Plasma 6 applet package can be installed or upgraded locally with kpackagetool6 and can be archived as a .plasmoid file for Plasma's local-file install UI — Traces to: idea.md (Lines 8-9) and plasma architecture research.
* The applet loads with a transparent background and full representation on the desktop — Traces to: plasma-widget-architecture-research.md (Lines 135-226).
* Users can create, select, move, resize, style, and persist rectangular transparent hotspots — Traces to: idea.md (Lines 2-12) and hotspot editor research.
* Users can assign a desktop service/storage ID to each hotspot — Traces to: application launching research.
* Double-clicking a configured hotspot in run mode launches the configured application through KService and KIO::ApplicationLauncherJob — Traces to: application-launching-research.md (Lines 55-135).
* README documents rectangle-first scope, polygon follow-on status, local install commands, and applet-bound input limitations — Traces to: planning log DR-01, DR-02, DD-01, and DD-02.
