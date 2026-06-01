<!-- markdownlint-disable-file -->
# Task Research: KDE Plasma Wallpaper Hotspot Launcher Widget

Research for turning `idea.md` into an implementation-ready plan for a KDE Plasma latest-version compatible widget that lets the user create transparent clickable regions over desktop wallpaper and launch configured applications from those regions.

## Task Implementation Requests

* Build a KDE Plasma widget installable from a local file through Plasma edit mode / widget installation flow.
* Support manually created and resized clickable image-aligned areas, at minimum squares or rectangles, with polygon support if feasible.
* Allow each area to launch one configured application on double click.
* Allow area styling controls for fill color, opacity, border color, border opacity, border visibility, and border width, while supporting normally transparent regions.
* Research feasibility, recommended architecture, implementation patterns, packaging, configuration, and risks for current KDE Plasma.

## Scope and Success Criteria

* Scope: Research only. Covers KDE Plasma widget architecture, QML editor patterns, launcher execution options, local packaging, and implementation alternatives.
* Assumptions:
  * Target is KDE Plasma 6 or latest stable Plasma.
  * The initial workspace has only `idea.md`; no implementation exists yet.
  * A desktop plasmoid widget is acceptable if it can sit over the wallpaper and receive input inside its own bounds.
  * A compiled C++ helper is acceptable for local/personal install if robust application launching is required.
* Success Criteria:
  * Confirm whether a Plasma widget can overlay transparent click regions on the desktop.
  * Select one implementation approach with rationale and rejected alternatives.
  * Provide an implementation-oriented file structure and example snippets.
  * Document packaging/install steps for local installation.
  * Capture risks, limitations, and follow-up research items.

## Outline

1. Use a Plasma 6 QML desktop plasmoid as the main UI and configuration surface.
2. Implement rectangular hotspots first; add polygon hotspots after the rectangle workflow is stable.
3. Store hotspot definitions as a JSON string in KConfig via `plasmoid.configuration.hotspotsJson`.
4. Launch applications by desktop service/storage ID through a small C++ helper using `KService` and `KIO::ApplicationLauncherJob`.
5. Package as a Plasma applet with `metadata.json`, `contents/ui/main.qml`, and optional compiled helper build files.

## Potential Next Research

* C++ helper packaging pattern for a Plasma 6 plasmoid.
  * Reasoning: The selected approach needs robust `.desktop` app launching; final implementation must choose between a QML module/plugin bundled with the applet or an external helper installed beside it.
  * Reference: `.copilot-tracking/research/subagents/2026-06-01/application-launching-research.md`
* Multi-monitor and wallpaper scaling behavior.
  * Reasoning: Hotspots align to visual wallpaper elements; display scaling, per-monitor geometry, and wallpaper crop/fill mode may affect whether normalized hotspot coordinates stay aligned.
  * Reference: `.copilot-tracking/research/subagents/2026-06-01/plasma-widget-architecture-research.md`
* Friendly application picker design.
  * Reasoning: A desktop ID text field is acceptable for MVP, but a better v1 should expose a searchable application list backed by `KService`.
  * Reference: `.copilot-tracking/research/subagents/2026-06-01/application-launching-research.md`

## Research Executed

### File Analysis

* `idea.md`
  * Lines 1-13 describe desired desktop wallpaper-aligned transparent clickable regions that can be manually created/resized, assigned to launch an application, installed as a KDE Plasma widget, and customized for color, opacity, and borders.
* `.copilot-tracking/research/subagents/2026-06-01/plasma-widget-architecture-research.md`
  * Documents Plasma 6 applet package structure, metadata requirements, local install commands, desktop placement behavior, and widget-bound input limitations.
* `.copilot-tracking/research/subagents/2026-06-01/hotspot-editor-qml-research.md`
  * Documents QML rectangle/polygon rendering and editing options, normalized geometry storage, pointer handling, double-click behavior, and edit/run mode design.
* `.copilot-tracking/research/subagents/2026-06-01/application-launching-research.md`
  * Documents pure QML launcher limitations, recommended C++ `KService` + `KIO::ApplicationLauncherJob` approach, app picker options, desktop-entry semantics, and command execution risks.

### Code Search Results

* Workspace implementation files
  * No implementation exists yet; workspace currently contains only `idea.md` and generated research artifacts.
* Local KDE tooling observed by subagent
  * `/usr/bin/kpackagetool6`, `/usr/bin/plasmawindowed`, and `/usr/bin/plasmashell` are present.
  * `plasmoidviewer` is not in PATH and likely requires `plasma-sdk` if desired for development testing.

### External Research

* KDE Plasma Widget setup: `https://develop.kde.org/docs/plasma/widget/setup/`
  * Defines Plasma widget package folder structure, `metadata.json`, `contents/ui/main.qml`, and configuration files.
* KDE Plasma Widget KF6 porting guide: `https://develop.kde.org/docs/plasma/widget/porting_kf6/`
  * Defines Plasma 6 `PlasmoidItem` root, JSON metadata expectations, unversioned imports, and configuration UI changes.
* KDE Plasma Widget properties: `https://develop.kde.org/docs/plasma/widget/properties/`
  * Documents `Plasmoid.backgroundHints` and `PlasmaCore.Types.NoBackground` for hiding widget background.
* KDE Plasma Widget configuration: `https://develop.kde.org/docs/plasma/widget/configuration/`
  * Documents `contents/config/main.xml` and access through `plasmoid.configuration.variableName`.
* KDE Plasma Widget testing: `https://develop.kde.org/docs/plasma/widget/testing/`
  * Documents `plasmawindowed`, `plasmoidviewer`, and Plasma testing routes.
* Qt MouseArea: `https://doc.qt.io/qt-6/qml-qtquick-mousearea.html`
  * Confirms invisible mouse input areas and `doubleClicked` behavior.
* Qt TapHandler: `https://doc.qt.io/qt-6/qml-qtquick-taphandler.html`
  * Confirms double-tap handling for pointer-handler based implementation.
* Qt Shape / ShapePath: `https://doc.qt.io/qt-6/qml-qtquick-shapes-shape.html` and `https://doc.qt.io/qt-6/qml-qtquick-shapes-shapepath.html`
  * Supports polygon rendering and fill containment checks for polygon hit testing.
* Qt `Qt.openUrlExternally`: `https://doc.qt.io/qt-6/qml-qtqml-qt.html#openUrlExternally-method`
  * Useful for URL/file opening, but does not provide reliable application-service launch semantics.
* Freedesktop Desktop Entry specification: `https://specifications.freedesktop.org/desktop-entry-spec/latest/`
  * Desktop entries have ID, `Exec`, `TryExec`, `DBusActivatable`, `Terminal`, and field-code semantics; do not parse `Exec` manually.
* KDE KIO `ApplicationLauncherJob`: `https://invent.kde.org/frameworks/kio/-/blob/master/src/gui/applicationlauncherjob.h`
  * Designed to run an application desktop service with startup notification and error reporting.
* KDE KIO `CommandLauncherJob`: `https://invent.kde.org/frameworks/kio/-/blob/master/src/gui/commandlauncherjob.h`
  * Suitable for explicit advanced command launching, but shell-string constructor requires careful quoting.

### Project Conventions

* Standards referenced: No `.github/copilot-instructions.md` or implementation files are present yet.
* Instructions followed: Task Researcher mode; research artifacts are contained under `.copilot-tracking/research/`.

## Key Discoveries

### Project Structure

The workspace currently contains only `idea.md`; implementation structure is not yet present. The recommended project should introduce a Plasma applet package plus optional C++ helper build files.

```text
package/
  metadata.json
  contents/
    config/
      config.qml
      main.xml
    ui/
      main.qml
      HotspotEditor.qml
      RectHotspot.qml
      PolygonHotspot.qml
      configGeneral.qml
CMakeLists.txt
src/
  launcherhelper.h
  launcherhelper.cpp
```

For a rectangles-only MVP, `PolygonHotspot.qml` can be omitted until phase 2.

### Implementation Patterns

* A normal Plasma 6 desktop plasmoid can be placed on the desktop, resized, made visually transparent, and receive pointer input within its rectangular applet bounds.
* Use `PlasmoidItem` as the Plasma 6 root object and `PlasmaCore.Types.NoBackground` to remove the themed widget background.
* Keep edit mode as an explicit widget state rather than relying only on Plasma global edit mode.
* In edit mode: visible fill/border/handles, single-click select, drag to move, drag handles to resize, no launching.
* In run mode: hide handles/editor controls, optionally hide fill/border, keep double-click input active, and launch only on double click.
* Store geometry normalized to the plasmoid size so resizing the widget preserves relative wallpaper alignment.
* Rectangles satisfy the core workflow with much lower risk than polygons.
* Polygons are feasible, but editing vertices and reliable shape hit testing should be second phase.
* Application launch targets should be desktop service/storage IDs, not parsed `Exec` strings.

### Complete Examples

Minimal Plasma 6 metadata:

```json
{
  "KPlugin": {
    "Authors": [
      {
        "Name": "Ashish"
      }
    ],
    "Category": "Application Launchers",
    "Description": "Transparent desktop hotspots that launch configured applications.",
    "Icon": "application-x-executable",
    "Id": "com.github.ashish.wallpaperhotspotlauncher",
    "Name": "Wallpaper Hotspot Launcher",
    "Version": "0.1.0"
  },
  "KPackageStructure": "Plasma/Applet",
  "X-Plasma-API-Minimum-Version": "6.0"
}
```

Minimal `main.qml` shape:

```qml
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    width: 640
    height: 480
    Layout.minimumWidth: 160
    Layout.minimumHeight: 120

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    fullRepresentation: HotspotEditor {
        anchors.fill: parent
    }
}
```

Rectangle hotspot pattern:

```qml
Rectangle {
    id: hotspotItem

    property var hotspot

    property real fillAlpha: root.editMode ? Math.max(hotspot.style.fillOpacity, 0.15) : hotspot.style.fillOpacity

    x: hotspot.geometry.x * root.width
    y: hotspot.geometry.y * root.height
    width: hotspot.geometry.width * root.width
    height: hotspot.geometry.height * root.height
    color: Qt.rgba(hotspot.style.fill.r, hotspot.style.fill.g, hotspot.style.fill.b, fillAlpha)
    border.color: hotspot.style.borderVisible ? hotspot.style.borderColor : "transparent"
    border.width: hotspot.style.borderVisible ? hotspot.style.borderWidth : 0

    DragHandler {
        enabled: root.editMode
        target: hotspotItem
        onActiveChanged: if (!active) root.saveHotspotGeometry(hotspot, hotspotItem)
    }

    TapHandler {
        enabled: !root.editMode && hotspot.enabled
        acceptedButtons: Qt.LeftButton
        exclusiveSignals: TapHandler.DoubleTap
        onDoubleTapped: root.launchHotspot(hotspot)
    }
}
```

Configuration storage:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<kcfg xmlns="http://www.kde.org/standards/kcfg/1.0"
      xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
      xsi:schemaLocation="http://www.kde.org/standards/kcfg/1.0 http://www.kde.org/standards/kcfg/1.0/kcfg.xsd">
  <kcfgfile name=""/>
  <group name="General">
    <entry name="hotspotsJson" type="String">
      <default>[]</default>
    </entry>
    <entry name="editMode" type="Bool">
      <default>true</default>
    </entry>
  </group>
</kcfg>
```

Recommended hotspot data model:

```json
[
  {
    "id": "hotspot-001",
    "type": "rect",
    "name": "Browser hotspot",
    "enabled": true,
    "z": 0,
    "geometry": {
      "x": 0.12,
      "y": 0.18,
      "width": 0.22,
      "height": 0.14
    },
    "style": {
      "fillColor": "#3b82f6",
      "fillOpacity": 0.08,
      "borderColor": "#60a5fa",
      "borderOpacity": 0.8,
      "borderWidth": 2,
      "borderVisible": true,
      "showInRunMode": false
    },
    "launcher": {
      "kind": "desktopEntry",
      "desktopEntry": "firefox.desktop",
      "command": "",
      "url": ""
    }
  }
]
```

Recommended C++ launch helper sketch:

```cpp
#include <KIO/ApplicationLauncherJob>
#include <KNotificationJobUiDelegate>
#include <KService>

bool LauncherHelper::launchDesktopId(const QString &storageId)
{
    if (storageId.trimmed().isEmpty()) {
        return false;
    }

    KService::Ptr service = KService::serviceByStorageId(storageId);
    if (!service && storageId.endsWith(QStringLiteral(".desktop"))) {
        const QString desktopName = storageId.left(storageId.size() - 8);
        service = KService::serviceByDesktopName(desktopName);
    }

    if (!service || !service->isValid()) {
        return false;
    }

    auto *job = new KIO::ApplicationLauncherJob(service);
    job->setUiDelegate(new KNotificationJobUiDelegate(KJobUiDelegate::AutoHandlingEnabled));
    job->start();
    return true;
}
```

Package creation and installation:

```bash
kpackagetool6 --type Plasma/Applet --install package
kpackagetool6 --type Plasma/Applet --upgrade package
kpackagetool6 --type Plasma/Applet --remove com.github.ashish.wallpaperhotspotlauncher
kpackagetool6 --type Plasma/Applet --list
```

Archive package:

```bash
cd package
zip -r ../wallpaper-hotspot-launcher.plasmoid .
cd ..
kpackagetool6 --type Plasma/Applet --install wallpaper-hotspot-launcher.plasmoid
```

Important: `metadata.json` must be at the archive root, not inside an extra top-level `package/` folder.

### API and Schema Documentation

* `metadata.json`: Use top-level `KPackageStructure: "Plasma/Applet"` and `X-Plasma-API-Minimum-Version: "6.0"`.
* `contents/ui/main.qml`: Plasma 6 entry point; root must be `PlasmoidItem`.
* `Plasmoid.backgroundHints`: Set to `PlasmaCore.Types.NoBackground` for transparent desktop appearance.
* `contents/config/main.xml`: Defines serialized config keys exposed through `plasmoid.configuration`.
* `hotspotsJson`: Store all nested hotspot data in one JSON string; avoid spreading nested model state across scalar KConfig entries.
* `launcher.kind`: Initial recommended values are `desktopEntry` and optional `url`; defer `command` until an explicit advanced mode is needed.

### Configuration Examples

Config UI should use Plasma 6/KF6 configuration components, normally `KCM.SimpleKCM` from `org.kde.kcmutils`, plus Qt Quick Controls and Kirigami layout. For MVP, expose:

```text
General page
  Edit mode toggle
  Hotspot list
  Add rectangle
  Delete selected
  Selected hotspot settings
    Name
    Desktop entry ID
    Fill color
    Fill opacity
    Border color
    Border opacity
    Border width
    Show in run mode
```

Better v1 can replace desktop ID text entry with a searchable app picker backed by a C++ `KService` model.

## Technical Scenarios

### Desktop Hotspot Launcher Plasmoid

This is the selected approach for the first build. The widget is a standard Plasma applet that the user installs locally, adds to the desktop in edit mode, resizes over the wallpaper area, and configures with transparent rectangular launch zones.

**Requirements:**

* Installable as a KDE Plasma widget from local directory or `.plasmoid` archive.
* Transparent visual background.
* Rectangular hotspots that can be created, moved, resized, styled, and assigned to one app.
* Double-click launches the assigned app.
* Configuration persists across Plasma restarts.

**Preferred Approach:**

* Build a Plasma 6 QML applet with `PlasmoidItem`, `NoBackground`, `HotspotEditor`, and per-hotspot QML delegates.
* Store hotspots in `plasmoid.configuration.hotspotsJson` using normalized coordinates.
* Launch desktop apps through a C++ helper with `KService` and `KIO::ApplicationLauncherJob`.
* Start with rectangles only; they fully satisfy the user's stated square-area requirement and reduce the first implementation risk.

```text
package/
  metadata.json
  contents/
    config/
      config.qml
      main.xml
    ui/
      main.qml
      HotspotEditor.qml
      RectHotspot.qml
      configGeneral.qml
CMakeLists.txt
src/
  launcherhelper.h
  launcherhelper.cpp
```

```mermaid
flowchart TD
    A[Desktop plasmoid] --> B[HotspotEditor QML]
    B --> C[hotspotsJson in KConfig]
    B --> D[RectHotspot delegates]
    D --> E[Double click]
    E --> F[LauncherHelper C++]
    F --> G[KService resolves desktop ID]
    G --> H[KIO ApplicationLauncherJob starts app]
```

**Implementation Details:**

* Widget bounds are the interaction surface. The user must resize the applet to cover the wallpaper region where hotspots should work.
* Use a visible edit mode for authoring and a mostly invisible run mode for normal desktop use.
* Save config only on completed drag/resize/settings edits, not on every pointer movement.
* Use `z` in hotspot data to resolve overlap; highest `z` wins.
* Keep arbitrary command launching out of v0.1. Use desktop entry IDs first.

#### Considered Alternatives

* Pure QML app launcher with `Qt.openUrlExternally`
  * Rejected as the primary app launch path because it is URL/file-oriented, does not reliably launch a specific `.desktop` service, and only reports that a request was handed to the OS.
* Pure QML executable data engine through `Plasma5Support.DataSource`
  * Rejected because it is a Plasma 5 compatibility path, expands command-execution risk, and is less aligned with Plasma 6 direction.
* Polygon-first editor
  * Rejected for v0.1 because rectangle hotspots meet the core use case and polygon editing adds custom vertex management and hit testing.
* Wallpaper plugin or containment plugin
  * Rejected for the first build because the user explicitly asked for a widget installable through Plasma's widget workflow. These alternatives may be more natural for full-wallpaper coordinate ownership but have a larger packaging/configuration burden.
* KWin effect/script overlay
  * Rejected because it is less widget-like, harder to configure through normal widget UI, and unnecessary for the requested desktop widget workflow.

### Polygon Hotspots As Phase 2

Polygon hotspots are feasible after the rectangle workflow is stable. Rendering should use `QtQuick.Shapes.Shape` with `ShapePath` and `PathSvg`; editing should expose draggable vertex handles.

**Requirements:**

* Draw arbitrary simple polygons.
* Persist point lists.
* Double-click only inside the polygon fill, not its bounding box.
* Support fill/border style controls equivalent to rectangles.

**Preferred Approach:**

* Use `Shape` + generated `PathSvg` string for rendering.
* Use `Shape.containsMode: Shape.FillContains` initially for hit testing.
* If overlap or hit delivery becomes unreliable, switch to one top-level pointer handler that tests hotspots from highest to lowest `z` with a JavaScript point-in-polygon function.

**Implementation Details:**

```qml
function pointInPolygon(x, y, points) {
    var inside = false
    for (var i = 0, j = points.length - 1; i < points.length; j = i++) {
        var xi = points[i].x
        var yi = points[i].y
        var xj = points[j].x
        var yj = points[j].y
        var intersects = ((yi > y) !== (yj > y))
            && (x < (xj - xi) * (y - yi) / (yj - yi) + xi)
        if (intersects) {
            inside = !inside
        }
    }
    return inside
}
```

#### Considered Alternatives

* Canvas-only polygon drawing
  * Not selected because Canvas is flexible but lacks item-level hit testing and can incur texture upload cost for large/frequent redraws.
* Rectangular MouseArea around polygon with ignored outside clicks
  * Acceptable fallback, but it can still compete with desktop events inside the polygon bounding box unless event acceptance is handled carefully.

### URL/File Hotspots As Optional Extension

The same hotspot model can support URLs or files in addition to applications.

**Requirements:**

* Open a website, document, folder, or mail link from a hotspot.
* Keep application launching separate from URL/file opening.

**Preferred Approach:**

* Use C++ `KIO::OpenUrlJob` for KDE-native URL/file opening if the helper already exists.
* Use `Qt.openUrlExternally` only as a pure-QML fallback for URL/file target types.

#### Considered Alternatives

* Treat `.desktop` files as file URLs
  * Rejected because desktop file trust/executability rules vary and can open the file as text or prompt instead of launching a known app.
* Parse `Exec` manually from `.desktop` files
  * Rejected because Desktop Entry `Exec` semantics include field codes, quoting rules, `DBusActivatable`, terminal behavior, and environment-specific rules that should be handled by `KService`/KIO.

## Selected Approach

Build version 0.1 as a Plasma 6 desktop plasmoid with rectangular transparent hotspots, persisted as JSON in KConfig, and launched by desktop service/storage ID through a minimal C++ helper using `KService` + `KIO::ApplicationLauncherJob`.

This approach best matches the user's request because it stays inside the Plasma widget installation/editing workflow, supports transparent desktop overlay behavior within widget bounds, avoids unsafe command parsing, and keeps the first implementation small enough to finish. Polygon hotspots should be planned as a second phase rather than blocking the core launcher workflow.

## Actionable Next Steps For Implementation

1. Create the `package/` applet skeleton with Plasma 6 `metadata.json`, `contents/ui/main.qml`, and `contents/config/main.xml`.
2. Implement `HotspotEditor.qml` and `RectHotspot.qml` with add/move/resize/select/delete behavior.
3. Add config serialization helpers for `hotspotsJson`, including parse fallback for malformed JSON.
4. Add CMake and a minimal `LauncherHelper` C++ object exposed to QML.
5. Implement desktop ID launch and validation using `KService` + `KIO::ApplicationLauncherJob`.
6. Add a basic config UI with edit mode toggle, selected-hotspot styling controls, and desktop entry ID field.
7. Test install/upgrade with `kpackagetool6 --type Plasma/Applet --install package` and `--upgrade package`.
8. Test runtime with `plasmawindowed com.github.ashish.wallpaperhotspotlauncher`, then on the actual Plasma desktop.

## Residual Risks

* A desktop plasmoid only receives input inside its rectangular widget bounds; full-desktop invisible hit regions require making the widget cover the desired desktop area.
* If the widget is fully transparent but its handlers are active, it will still consume clicks inside hotspots by design.
* Compiled helper packaging is more complex than a pure QML `.plasmoid`; local install is still reasonable, but KDE Store-style distribution may require more packaging work.
* Wallpaper alignment may shift if the widget is resized, the screen resolution changes, or the wallpaper fill/crop mode changes.
* Private KDE launcher models should be avoided unless the project accepts breakage risk across Plasma updates.
