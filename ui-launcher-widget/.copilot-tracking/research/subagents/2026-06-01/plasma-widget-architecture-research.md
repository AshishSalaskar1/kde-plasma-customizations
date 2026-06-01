<!-- markdownlint-disable-file -->
# Researcher Subagent: Plasma 6 Widget Architecture For Wallpaper Hotspot Launcher

Date: 2026-06-01
Workspace: `/home/ashish/dev/github/kde-customization/ui-launcher-widget`
Primary research doc: `.copilot-tracking/research/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-research.md`
Subagent output: `.copilot-tracking/research/subagents/2026-06-01/plasma-widget-architecture-research.md`

## Status

Research complete for Plasma 6 plasmoid architecture, package structure, metadata, local installation, and desktop overlay feasibility. The recommended baseline is a Plasma 6 QML applet installed as `Plasma/Applet`, placed manually on the desktop containment, with `NoBackground`, full representation forced, transparent rectangle hotspots, and a small C++ launch helper only if reliable `.desktop` application launching is required.

## Local Workspace Findings

- `idea.md` lines 1-13 request a KDE Plasma latest-version compatible widget installable from a local file, providing transparent manually created/resized wallpaper-aligned areas that double-click to launch configured apps, with color/opacity/border controls.
- The primary research doc is currently a scaffold with pending external/API research sections. This file fills the Plasma architecture and packaging portion.
- The workspace currently has no implementation package yet.

## Local Tooling Observed

Commands checked on this machine:

```text
/usr/bin/kpackagetool6
/usr/bin/plasmawindowed
/usr/bin/plasmashell
```

`plasmoidviewer` was not found in PATH, which matches KDE docs saying it comes from the `plasma-sdk` package.

Local `kpackagetool6 --help` reports these relevant options:

```text
-t, --type <type>       Package type, e.g. Plasma/Applet
-i, --install <path>    Install package at <path>
-u, --upgrade <path>    Upgrade package at <path>
-l, --list              List installed packages
-r, --remove <name>     Remove package named <name>
-g, --global            Operate on packages installed for all users
-p, --packageroot <path> Absolute package root override
```

Local `kpackagetool6 --list-types` includes `Plasma/Applet` with path `plasma/plasmoids/`. Local `kpackagetool6 --type Plasma/Applet --list` lists user applets in `/home/ashish/.local/share/plasma/plasmoids/`.

## Canonical Plasma 6 Widget Package Structure

KDE's Plasma Widget setup docs define the current package layout as:

```text
package/
  metadata.json
  contents/
    ui/
      main.qml
      configGeneral.qml
    config/
      config.qml
      main.xml
```

Source: KDE Plasma Widget setup, "Folder Structure" and `metadata.json`: https://develop.kde.org/docs/plasma/widget/setup/#folder-structure and https://develop.kde.org/docs/plasma/widget/setup/#metadatajson

Important details from that doc:

- Everything under `package/` is what gets installed under `~/.local/share/plasma/plasmoids/<plugin-id>/`.
- A bare widget can technically contain only `metadata.json` and `contents/ui/main.qml`.
- `contents/config/main.xml` defines serialized configuration keys.
- `contents/config/config.qml` defines configuration dialog tabs.
- Config tab QML files normally live under `contents/ui/`.

For this widget, a practical initial structure is:

```text
package/
  metadata.json
  contents/
    ui/
      main.qml
      HotspotItem.qml
      HotspotEditor.qml
      configGeneral.qml
    config/
      main.xml
      config.qml
```

Optional later if using a C++ launch helper:

```text
CMakeLists.txt
src/
  launcherhelper.h
  launcherhelper.cpp
```

## Metadata Format For Plasma 6

Use `metadata.json`, not `metadata.desktop`, for Plasma 6. KDE's setup docs state that `metadata.desktop` is discouraged and JSON is directly supported. The KF6 porting guide states all Plasma 6 plasmoids must use JSON metadata and must set `"X-Plasma-API-Minimum-Version": "6.0"`; otherwise the system assumes Plasma 5 compatibility and the widget is not shown in the UI.

Sources:

- Setup metadata example: https://develop.kde.org/docs/plasma/widget/setup/#metadatajson
- KF6 porting metadata changes: https://develop.kde.org/docs/plasma/widget/porting_kf6/#porting-an-existing-plasmoid
- Widget properties `metadata.json` section: https://develop.kde.org/docs/plasma/widget/properties/#metadatajson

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

Compatibility notes:

- In Plasma 6, `ui/main.qml` is always the entry point; remove/omit `X-Plasma-MainScript`.
- Remove/omit `X-Plasma-API`; it was needed for KF5 but should not be used for Plasma 6 metadata.
- Replace old `ServiceTypes: ["Plasma/Applet"]` with top-level `"KPackageStructure": "Plasma/Applet"`.
- `Id` is the installed folder name/namespace. Choose a stable reverse-DNS-ish id and avoid changing it after users install/configure the widget.

## QML Root And Plasma 6 Architecture

In Plasma 6, the root QML object of an applet must be `PlasmoidItem` from `org.kde.plasma.plasmoid`. This is a major Plasma 5 to Plasma 6 change.

Source: KDE KF6 porting guide, "How it works in Plasma 6" and minimal Qt6 example: https://develop.kde.org/docs/plasma/widget/porting_kf6/#how-it-works-in-plasma-6

Recommended `main.qml` shape:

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

    fullRepresentation: Item {
        anchors.fill: parent
        // Hotspot editor/viewer lives here.
    }
}
```

Notes:

- KDE docs say desktop widgets can be resized by users and `width`/`height` define the default desktop widget size, while `Layout.minimumWidth`/`Layout.minimumHeight` define minimum size.
- For a desktop overlay tool, force `preferredRepresentation: fullRepresentation`; otherwise Plasma may switch to compact icon behavior when the applet is small.
- Use unversioned QML imports in Qt 6/Plasma 6; the KF6 porting guide recommends this.

## Desktop Placement And Overlay Feasibility

Answer: yes, a normal plasmoid can be placed on the desktop, made visually transparent, sized/resized, and receive mouse input over its own rectangular applet bounds.

Evidence:

- KDE setup docs explicitly say a widget can be on the desktop as a desktop widget and can be resized by the user: https://develop.kde.org/docs/plasma/widget/setup/#contentsuimainqml
- KDE Plasma overview says a Plasma Widget is embedded in the current Plasma layout, either on the desktop or a panel, and widgets are QML: https://develop.kde.org/docs/plasma/#plasma-widget
- KDE widget properties document `Plasmoid.backgroundHints` and says `PlasmaCore.Types.NoBackground` hides a desktop widget background: https://develop.kde.org/docs/plasma/widget/properties/#plasmoidbackgroundhints
- Qt Quick `MouseArea` is invisible and handles mouse input; disabled/hidden MouseAreas become transparent to events: https://doc.qt.io/qt-6/qml-qtquick-mousearea.html#detailed-description

Practical constraints:

- Input is only reliable inside the applet's own rectangular QQuickItem area. A transparent visual fill does not mean click-through if a `MouseArea`/handler accepts events.
- If the user wants many disconnected wallpaper targets across the desktop, they either need one large widget covering the whole relevant wallpaper region, or multiple applet instances placed near different elements.
- A normal applet cannot globally intercept arbitrary desktop coordinates outside its own bounds. For true whole-wallpaper interaction independent of widget bounds, research a wallpaper plugin, containment plugin, or KWin effect/script instead.
- Desktop containment right-click/context menu and widget edit mode may compete with the widget. The applet should have a clear edit mode and should not consume every mouse event unless needed.

## Transparent Hotspot Input Behavior

Rectangles are straightforward:

```qml
Rectangle {
    id: hotspot
    x: model.x
    y: model.y
    width: model.width
    height: model.height
    color: Qt.rgba(fillRed, fillGreen, fillBlue, model.opacity)
    border.color: model.borderColor
    border.width: model.borderWidth

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        hoverEnabled: true
        onDoubleClicked: launch(model.launchTarget)
    }
}
```

Qt references:

- `MouseArea` is invisible and can handle clicks, double-clicks, hover, drag, and wheel: https://doc.qt.io/qt-6/qml-qtquick-mousearea.html
- `MouseArea.doubleClicked` exists and suppresses second-click press/release/click unless rejected: https://doc.qt.io/qt-6/qml-qtquick-mousearea.html#doubleClicked-signal
- `TapHandler.doubleTapped` is also available for mouse/touch double-tap handling: https://doc.qt.io/qt-6/qml-qtquick-taphandler.html#doubleTapped-signal

Recommended input approach:

- Use `MouseArea` for initial implementation because it has built-in drag support (`drag.target`) and double-click handling.
- Use separate resize handles in edit mode so users can drag/resize without accidentally launching.
- In normal mode, keep each hotspot visually transparent but keep the hotspot's `MouseArea` enabled.
- Add an edit-mode toggle/context action so the same region can switch between launching and editing.

## Polygon Feasibility

Polygon visuals are feasible with Qt Quick `Shape`/`ShapePath` or Canvas, but polygon hit testing is not as simple as rectangle `MouseArea` hit testing.

Recommended versioning:

- Version 0.1: rectangular hotspots only.
- Version 0.2+: polygon display and custom hit testing.

Pitfalls:

- A `MouseArea` is rectangular. A polygon drawn inside it will still receive rectangular bounding-box input unless custom hit testing rejects points outside the polygon.
- For polygon hit testing, store points normalized to widget dimensions and run a point-in-polygon algorithm in `onPressed`/`onDoubleClicked`. Reject/ignore events outside the polygon.
- Transparent polygon areas still block desktop clicks if their bounding `MouseArea` accepts the event. Consider `mouse.accepted = false` on `onPressed` outside the polygon, and keep `propagateComposedEvents` behavior in mind.

## Configuration Storage

KDE config docs state `contents/config/main.xml` defines properties serialized into `~/.config/plasma-org.kde.plasma.desktop-appletsrc`, accessible as `plasmoid.configuration.variableName`.

Source: https://develop.kde.org/docs/plasma/widget/configuration/#contentsconfigmainxml

For multiple hotspots, the simplest KConfig key is a JSON string:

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

Why JSON string rather than `StringList`:

- Each hotspot has nested fields: geometry, styling, launch target, name, shape type, points.
- KConfig scalar/list types are fine for simple values, but a single JSON string is easier to evolve.
- Write through `plasmoid.configuration.hotspotsJson = JSON.stringify(hotspots)` after edit operations.

Config UI compatibility note:

- Plasma 6 config pages should use `org.kde.kcmutils` roots such as `KCM.SimpleKCM`, per the KF6 porting guide configuration UI section: https://develop.kde.org/docs/plasma/widget/porting_kf6/#configuration-ui
- KDE's older config tutorial still shows pre-KF6 style examples, so prefer the KF6 guidance for new Plasma 6 work.

## Launching Applications

There are two tiers.

### Pure QML Tier

Qt QML exposes `Qt.openUrlExternally(url)`, which delegates to `QDesktopServices::openUrl`. Qt docs say it opens URLs/files using external applications based on desktop preferences and returns only whether the request was made, not whether the external application actually launched successfully.

Sources:

- Qt QML `Qt.openUrlExternally`: https://doc.qt.io/qt-6/qml-qtqml-qt.html#openUrlExternally-method
- `QDesktopServices::openUrl`: https://doc.qt.io/qt-6/qdesktopservices.html#openUrl

Good for:

- Opening a file/folder/URL configured by the user.
- Possibly delegating to handlers for custom schemes.

Not ideal for:

- Robustly launching a specific `.desktop` application by service id.
- Reporting launch errors in Plasma-native style.

### C++ Helper Tier, Recommended For App Launching

KIO provides `KIO::ApplicationLauncherJob`, which is designed to run an application desktop file, create startup notification, and report launch errors such as "program not found". Header evidence: https://invent.kde.org/frameworks/kio/-/blob/master/src/gui/applicationlauncherjob.h#L24-66

KIO also provides `KIO::CommandLauncherJob`, which runs a command and creates startup notification, but its docs warn that a command string is passed to the shell "as is" and must already be quoted. Header evidence: https://invent.kde.org/frameworks/kio/-/blob/master/src/gui/commandlauncherjob.h#L23-61

Recommended architecture:

- Store a desktop service id such as `org.kde.dolphin.desktop` or a command as a fallback.
- Provide a small C++ QObject exposed to QML, e.g. `LauncherHelper.launchDesktopFile(QString desktopEntryName)` and `LauncherHelper.launchCommand(QString executable, QStringList args)`.
- Use `KService::serviceByDesktopName()` or equivalent lookup, then `KIO::ApplicationLauncherJob` for desktop services.
- Use `CommandLauncherJob(executable, args)` only for explicit user commands, never by concatenating untrusted strings.

Security/pitfall notes:

- Do not use shell command strings for user-provided app names if a desktop service id is available.
- If command launching is exposed, split executable and args instead of asking users to type a shell pipeline.
- `ApplicationLauncherJob` can refuse non-executable desktop files without a UI delegate; the header documents this behavior around executable/desktop-file safety checks.

## Packaging And Local Installation

### Install From A Local Directory

From the project root after creating `package/metadata.json`:

```bash
kpackagetool6 --type Plasma/Applet --install package
```

Upgrade after edits:

```bash
kpackagetool6 --type Plasma/Applet --upgrade package
```

Remove:

```bash
kpackagetool6 --type Plasma/Applet --remove com.github.ashish.wallpaperhotspotlauncher
```

List installed applets:

```bash
kpackagetool6 --type Plasma/Applet --list
```

Source evidence:

- Local `kpackagetool6 --help` confirms `--type`, `--install`, `--upgrade`, `--list`, and `--remove`.
- KPackage source resolves relative install paths from current working directory and uses `PackageJob::install` for `--install`: https://invent.kde.org/frameworks/kpackage/-/blob/master/src/kpackagetool/kpackagetool.cpp#L102-150 and https://invent.kde.org/frameworks/kpackage/-/blob/master/src/kpackagetool/kpackagetool.cpp#L190-205

### Install From A Local File

Plasma packages are commonly shared as zipped package contents. Create an archive of the contents of `package/`, not a zip containing a top-level `package/` folder:

```bash
cd package
zip -r ../wallpaper-hotspot-launcher.plasmoid .
cd ..
kpackagetool6 --type Plasma/Applet --install wallpaper-hotspot-launcher.plasmoid
```

If an archive fails to install, the most common cause is wrong archive root. `metadata.json` must be at the archive root.

### Manual Development Copy

KDE docs say user-installed widgets live under:

```text
~/.local/share/plasma/plasmoids/<plugin-id>/
```

System/default widgets live under:

```text
/usr/share/plasma/plasmoids/<plugin-id>/
```

Source: https://develop.kde.org/docs/plasma/widget/setup/#metadatajson and https://develop.kde.org/docs/plasma/#plasma-widget

Manual copying can work for quick experiments, but `kpackagetool6` is preferable because it validates package metadata and follows KPackage behavior.

### Installing Through Plasma UI

Expected user flow in Plasma:

- Enter desktop edit mode.
- Add Widgets / Get New Widgets / Install widget from local file, depending on Plasma UI wording and distribution.
- Select the `.plasmoid`/zip package.
- Add the widget to the desktop and resize/reposition it over the wallpaper target area.

CLI installation remains the most deterministic local development path.

## Testing Commands

KDE testing docs define three routes:

- `plasmawindowed <plugin-id>` for installed widgets.
- `plasmoidviewer -a package` for installed or local package-folder testing; requires `plasma-sdk`.
- Install to Plasma and restart with `plasmashell --replace` for final testing.

Source: https://develop.kde.org/docs/plasma/widget/testing/

Local available route on this machine:

```bash
kpackagetool6 --type Plasma/Applet --install package
plasmawindowed com.github.ashish.wallpaperhotspotlauncher
```

If `plasma-sdk` is installed later:

```bash
plasmoidviewer -a package --location=floating --formfactor=planar
```

KDE docs explicitly note that `--location=desktop` is for desktop wallpaper, not desktop widgets; desktop widgets use `--location=floating` and `--formfactor=planar`.

## Recommended Implementation Decision

Build as a normal desktop plasmoid first.

Reasons:

- It matches the user's request: installable Plasma widget from local file, addable in edit mode.
- Desktop plasmoids support user resize/reposition and QML pointer handling.
- Transparency is supported via `Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground` and transparent item colors.
- Rectangular hotspots cover the core use case and avoid polygon hit-test complexity.

Rejected/secondary alternatives:

- Wallpaper plugin: best for full-wallpaper coordinate ownership, but does not match the user's "install widget/add widget" request as directly.
- KWin effect/script: can be global/overlay-like, but packaging and configuration are more complex and less widget-like.
- Multiple individual applet instances: simpler technically, but makes managing many hotspots and shared config harder.

## Pitfalls And Compatibility Notes

- Plasma 6 requires `PlasmoidItem` root. A root `Item`, `Rectangle`, or `MouseArea` that worked in Plasma 5 is not correct for new Plasma 6 work.
- Plasma 6 widgets need `metadata.json` and `X-Plasma-API-Minimum-Version: 6.0` to appear in the UI.
- Do not include `metadata.desktop`, `X-Plasma-API`, or `X-Plasma-MainScript` for a new Plasma 6-only widget.
- `PlasmaComponents 2` was removed in Plasma 6. Use unversioned imports and current Kirigami/PlasmaComponents 3 patterns.
- `PlasmaCore.DataSource` moved to `org.kde.plasma.plasma5support`; avoid building a new launcher around old data engines unless no better option exists.
- Transparent visuals and mouse transparency are separate. A fully transparent rectangle with an enabled `MouseArea` still captures clicks.
- Widget bounds matter. A transparent applet cannot receive input outside its own resized rectangle.
- `Qt.openUrlExternally()` cannot guarantee that the target app truly launched; it only reports that the open request was handed off.
- For proper `.desktop` launching, use a C++ helper with KIO launcher jobs.
- Archive root matters for local file install: `metadata.json` must be at the package/archive root.
- After package upgrades, Plasma may cache old QML/metadata; use `plasmashell --replace` for final verification if UI does not refresh.

## Open Questions / Next Research

- Exact C++ helper packaging pattern for a Plasma 6 applet in this repo: pure QML package plus external helper binary vs applet plugin with QML module.
- Best UI for choosing applications: integrate a KDE application model/runner, a `.desktop` file picker, or a simple text field for desktop service id initially.
- Polygon editor design: decide whether to support point editing in v0.2 or keep rectangles/squares as the only supported shapes.
- Multi-monitor and wallpaper scaling behavior: if hotspots are meant to align with wallpaper elements, config should consider screen resolution, containment size, and wallpaper fill/crop mode.