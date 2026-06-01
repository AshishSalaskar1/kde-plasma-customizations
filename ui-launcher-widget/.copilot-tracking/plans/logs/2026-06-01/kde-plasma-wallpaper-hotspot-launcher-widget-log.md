<!-- markdownlint-disable-file -->
# Planning Log: KDE Plasma Wallpaper Hotspot Launcher Widget

## Discrepancy Log

Gaps and differences identified between research findings and the implementation plan.

### Unaddressed Research Items

* DR-01: Full polygon hotspot creation, vertex editing, and precise polygon hit testing are not included in the first implementation path.
  * Source: .copilot-tracking/research/subagents/2026-06-01/plasma-widget-architecture-research.md (Lines 229-242)
  * Reason: Research identifies rectangles as straightforward and polygons as feasible but higher risk due to custom hit testing and vertex editing complexity.
  * Impact: medium
* DR-02: Multi-monitor wallpaper scaling and crop/fill behavior are not solved in the initial implementation path.
  * Source: .copilot-tracking/research/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-research.md (Lines 37-46)
  * Reason: The initial widget uses normalized applet-local coordinates; monitor-specific wallpaper alignment requires separate investigation after MVP behavior is visible.
  * Impact: medium
* DR-03: A friendly searchable application picker is not included in the first implementation path.
  * Source: .copilot-tracking/research/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-research.md (Lines 37-46)
  * Reason: Desktop service/storage ID entry is enough to validate launch behavior and keeps the MVP smaller; a picker can be added after the helper is available.
  * Impact: low

### Plan Deviations from Research

* DD-01: The plan implements a desktop plasmoid bounded by its applet geometry rather than a wallpaper plugin, containment plugin, KWin effect, or global desktop-coordinate interceptor.
  * Research recommends: A normal Plasma 6 desktop plasmoid is feasible but input is limited to its rectangular applet bounds.
  * Plan implements: A resizable transparent applet that users place over the wallpaper areas they want to activate.
  * Rationale: It satisfies the local widget installation requirement with the least architectural risk and follows Plasma widget conventions.
* DD-02: The plan implements rectangular hotspots first even though the user mentioned polygon or square areas.
  * Research recommends: Rectangle MVP first, polygon support in a later version.
  * Plan implements: Rectangular hotspots with normalized geometry, styling, resize handles, and double-click launch.
  * Rationale: Rectangles cover the stated square-area requirement and avoid delaying the core launch workflow behind polygon editing complexity.
* DD-03: The plan uses a compiled C++ helper for launching instead of a pure QML command execution path.
  * Research recommends: KService plus KIO::ApplicationLauncherJob for KDE-native application launching.
  * Plan implements: A QML-invokable C++ helper that launches desktop service/storage IDs.
  * Rationale: This avoids shell command injection risks and respects desktop file semantics.

## Implementation Paths Considered

### Selected: Plasma 6 Applet With Rectangle Hotspots and C++ Launcher Helper

* Approach: Build a Plasma 6 QML applet package with a transparent fullRepresentation, JSON-backed rectangular hotspots, edit/run mode, styling controls, and a native helper that launches configured desktop IDs through KService and KIO::ApplicationLauncherJob.
* Rationale: This directly satisfies the user's local Plasma widget requirement, covers the core transparent hotspot launcher workflow, and uses KDE-native launch APIs.
* Evidence: .copilot-tracking/research/subagents/2026-06-01/plasma-widget-architecture-research.md (Lines 11-11), .copilot-tracking/research/subagents/2026-06-01/application-launching-research.md (Lines 55-135)

### IP-01: Pure QML Applet Using Qt.openUrlExternally or Plasma5Support Executable Data Engine

* Approach: Avoid C++ by launching URLs, desktop files, or shell commands directly from QML.
* Trade-offs: Easier packaging and no native build, but weaker application-launch semantics, limited error reporting, less KDE integration, and greater command execution risk.
* Rejection rationale: Research recommends desktop service IDs and ApplicationLauncherJob for safe KDE-native launching.

### IP-02: Polygon-First Hotspot Editor

* Approach: Implement polygon rendering, vertex editing, and custom shape hit testing before rectangle workflow.
* Trade-offs: Better fit for irregular wallpaper elements, but substantially more pointer-state and hit-test complexity before validating the main product loop.
* Rejection rationale: The user's square-area requirement is covered by rectangles, while polygon support can be added after persistence, styling, and launching are stable.

### IP-03: Wallpaper Plugin, Containment Plugin, or KWin-Level Integration

* Approach: Implement interaction at the wallpaper or window-manager layer to handle arbitrary desktop coordinates outside a plasmoid rectangle.
* Trade-offs: Potentially better full-desktop alignment, but higher integration risk, less local-widget simplicity, and likely outside the user's install-from-widget flow.
* Rejection rationale: A desktop applet is confirmed feasible for transparent overlays inside applet bounds and best matches the local Plasma widget request.

## Suggested Follow-On Work

Items identified during planning that fall outside current scope.

* WI-01: Polygon hotspot support — Add polygon creation, vertex editing, and precise polygon hit testing after rectangle MVP succeeds. (medium priority)
  * Source: DR-01 and IP-02
  * Dependency: Rectangle hotspot model, editor, and persistence must be stable.
* WI-02: Searchable application picker — Add a KService-backed picker so users do not need to type desktop IDs manually. (medium priority)
  * Source: DR-03
  * Dependency: Native launcher helper or related service-list helper must be available.
* WI-03: Multi-monitor wallpaper alignment testing — Validate normalized hotspot alignment across monitor layouts, wallpaper fill modes, and Plasma scaling. (medium priority)
  * Source: DR-02
  * Dependency: MVP applet must exist so behavior can be tested on the actual desktop setup.
* WI-04: Native helper packaging refinement — If Qt QML plugin deployment proves cumbersome in a plasmoid package, compare an importable QML module against an installed helper executable. (low priority)
  * Source: Plan validation minor finding
  * Dependency: Initial CMake/QML helper integration attempt.
