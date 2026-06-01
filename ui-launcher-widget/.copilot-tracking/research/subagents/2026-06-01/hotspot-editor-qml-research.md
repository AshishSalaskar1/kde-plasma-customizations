<!-- markdownlint-disable-file -->
# Researcher Subagent: QML Hotspot Editor Feasibility

Date: 2026-06-01

## Scope

This note researches the QML/Qt Quick feasibility of editable transparent hotspot regions for a KDE Plasma widget. It focuses on rectangles and polygons, drawing options, pointer handling, hit testing, storage schema, and edit-mode versus run-mode behavior.

## Short Answer

The feature is feasible in a Plasma 6 plasmoid using pure QML for the editor and runtime overlay. Rectangular hotspots are straightforward with `Rectangle`, `MouseArea`, `DragHandler`, and small resize handles. Polygon hotspots are also feasible, but should be treated as a second phase: rendering is easy with `QtQuick.Shapes` or `Canvas`, while editing vertices and reliable hit testing require more custom logic.

Recommended baseline:

1. Implement rectangles first with editable drag and resize handles.
2. Store all hotspot definitions as one JSON string in `plasmoid.configuration.hotspotsJson`.
3. Use `QtQuick.Shapes.Shape` + `ShapePath` for final polygon rendering, preferably with a bound `PathSvg { path: ... }` generated from points.
4. Use `TapHandler` or `MouseArea.onDoubleClicked` for run-mode launching.
5. In edit mode, expose handles and consume drags; in run mode, hide handles, keep fill nearly transparent, and only react to double-clicks inside active hotspots.

## Verified API Findings

### Plasma Configuration

KDE Plasma widgets expose configurable values through `plasmoid.configuration`. The KDE widget documentation states values are defined in `contents/config/main.xml`, are accessible as `plasmoid.configuration.variableName`, and can also be assigned directly from QML. Common KConfig types include `String`, `StringList`, `Int`, `Double`, `Bool`, `Color`, and `Path`.

For this widget, a single JSON string is preferable to `StringList` because each hotspot has nested geometry, style, and launcher metadata.

Example `main.xml` entry:

```xml
<entry name="hotspotsJson" type="String">
    <default>[]</default>
</entry>
<entry name="editMode" type="Bool">
    <default>false</default>
</entry>
```

In QML:

```qml
property var hotspots: []

Component.onCompleted: {
    try {
        hotspots = JSON.parse(plasmoid.configuration.hotspotsJson || "[]")
    } catch (error) {
        hotspots = []
    }
}

function saveHotspots() {
    plasmoid.configuration.hotspotsJson = JSON.stringify(hotspots)
}
```

### Drawing Rectangles

Rectangles are the lowest-risk implementation. Qt Quick `Rectangle` natively supports fill color, opacity through alpha colors, border color, border width, radius if ever needed, and can contain a `MouseArea` or pointer handlers.

Use no anchors on draggable items because `MouseArea.drag` documentation notes an item cannot be dragged along an axis if it is anchored on that axis. For this project, set `x`, `y`, `width`, and `height` from model data.

Minimal rectangle hotspot delegate:

```qml
Rectangle {
    id: hotspotItem
    x: modelData.geometry.x
    y: modelData.geometry.y
    width: modelData.geometry.width
    height: modelData.geometry.height
    color: Qt.rgba(modelData.style.fill.r,
                   modelData.style.fill.g,
                   modelData.style.fill.b,
                   modelData.style.fillOpacity)
    border.color: modelData.style.borderVisible ? modelData.style.borderColor : "transparent"
    border.width: modelData.style.borderVisible ? modelData.style.borderWidth : 0

    DragHandler {
        enabled: root.editMode
        target: hotspotItem
        onActiveChanged: if (!active) {
            modelData.geometry.x = hotspotItem.x
            modelData.geometry.y = hotspotItem.y
            root.saveHotspots()
        }
    }

    TapHandler {
        enabled: !root.editMode
        acceptedButtons: Qt.LeftButton
        exclusiveSignals: TapHandler.DoubleTap
        onDoubleTapped: root.launchHotspot(modelData)
    }
}
```

`TapHandler` has `doubleTapped`, `tapCount`, device filtering, and configurable gesture policy. `MouseArea` also has `doubleClicked`, `drag.target`, `drag.minimumX`, `drag.maximumX`, `hoverEnabled`, and `cursorShape`; either is valid. Pointer handlers are cleaner for separate drag, tap, and hover responsibilities.

### Rectangle Resize Handles

Resize handles can be ordinary child `Rectangle` items shown only in edit mode. Give each handle its own `DragHandler` with `target: null`, then update the parent geometry manually from `activeTranslation` or axis delta callbacks. This avoids fighting the parent drag handler.

Example bottom-right handle:

```qml
Rectangle {
    id: bottomRightHandle
    visible: root.editMode && hotspotItem.selected
    width: 12
    height: 12
    x: hotspotItem.width - width / 2
    y: hotspotItem.height - height / 2
    radius: 2
    color: "#ffffff"
    border.color: "#1d4ed8"
    border.width: 1

    DragHandler {
        id: resizeDrag
        target: null
        cursorShape: Qt.SizeFDiagCursor
        property real startWidth: 0
        property real startHeight: 0

        onActiveChanged: {
            if (active) {
                startWidth = hotspotItem.width
                startHeight = hotspotItem.height
            } else {
                modelData.geometry.width = hotspotItem.width
                modelData.geometry.height = hotspotItem.height
                root.saveHotspots()
            }
        }

        onActiveTranslationChanged: {
            hotspotItem.width = Math.max(16, startWidth + activeTranslation.x)
            hotspotItem.height = Math.max(16, startHeight + activeTranslation.y)
        }
    }
}
```

Recommended handles for phase 1: four corners. Edge handles can be added later if desired.

### Drawing Polygons With Shape

`QtQuick.Shapes.Shape` renders paths by triangulating geometry from a `QPainterPath`. The Qt docs explicitly position `Shape` as different from Canvas/QQuickPaintedItem because it is not rasterized in software, making it more suitable for larger screen areas than Canvas when frequently visible. A `Shape` contains one or more `ShapePath` children. `ShapePath` supports `fillColor`, `strokeColor`, `strokeWidth`, `strokeStyle`, `dashPattern`, `joinStyle`, `fillRule`, and path elements such as `PathLine` and `PathSvg`.

Important API detail: `Shape.containsMode` can be set to `Shape.FillContains` so `Shape.contains()` checks the filled path, not only the rectangular bounding box. The docs warn this is less efficient for complex or numerous paths, so keep polygon vertex counts modest and consider a simpler hit-test outline for event delivery.

Recommended polygon render approach:

```qml
Shape {
    id: polygonShape
    x: modelData.geometry.x
    y: modelData.geometry.y
    width: modelData.geometry.width
    height: modelData.geometry.height
    containsMode: Shape.FillContains

    ShapePath {
        strokeColor: modelData.style.borderVisible ? modelData.style.borderColor : "transparent"
        strokeWidth: modelData.style.borderVisible ? modelData.style.borderWidth : -1
        fillColor: Qt.rgba(modelData.style.fill.r,
                           modelData.style.fill.g,
                           modelData.style.fill.b,
                           modelData.style.fillOpacity)
        fillRule: ShapePath.OddEvenFill
        joinStyle: ShapePath.RoundJoin
        startX: modelData.points[0].x
        startY: modelData.points[0].y

        PathSvg {
            path: root.svgPathFromPoints(modelData.points)
        }
    }

    TapHandler {
        enabled: !root.editMode
        exclusiveSignals: TapHandler.DoubleTap
        onDoubleTapped: root.launchHotspot(modelData)
    }
}
```

Helper:

```qml
function svgPathFromPoints(points) {
    if (!points || points.length < 2) {
        return ""
    }

    var commands = []
    for (var index = 1; index < points.length; index += 1) {
        commands.push("L " + points[index].x + " " + points[index].y)
    }
    commands.push("Z")
    return commands.join(" ")
}
```

Why `PathSvg`: `Path.pathElements` is a read-only list and dynamic arbitrary `PathLine` children are awkward to manage from a JavaScript array. `PathSvg` accepts one SVG path-data string, so model changes can rebuild the string directly. For simple polygons, generate `L x y ... Z` commands from points.

### Drawing Polygons With Canvas

`Canvas` supports HTML5-like 2D drawing from QML JavaScript. It has `onPaint`, `getContext("2d")`, `requestPaint()`, and `markDirty()`. The docs also warn that large canvases, frequent updates, and animation should generally be avoided because `Canvas.Image` updates cause texture uploads under accelerated graphics APIs.

Canvas is still useful for editor overlays, vertex previews, or a single full-widget paint pass if the number of hotspots is small.

Example Canvas polygon drawing:

```qml
Canvas {
    id: hotspotCanvas
    anchors.fill: parent

    onPaint: {
        var context = getContext("2d")
        context.clearRect(0, 0, width, height)

        for (var i = 0; i < root.hotspots.length; i += 1) {
            var hotspot = root.hotspots[i]
            if (hotspot.type !== "polygon" || hotspot.points.length < 3) {
                continue
            }

            context.beginPath()
            context.moveTo(hotspot.points[0].x, hotspot.points[0].y)
            for (var pointIndex = 1; pointIndex < hotspot.points.length; pointIndex += 1) {
                context.lineTo(hotspot.points[pointIndex].x, hotspot.points[pointIndex].y)
            }
            context.closePath()
            context.fillStyle = hotspot.style.fillCss
            context.strokeStyle = hotspot.style.borderColor
            context.lineWidth = hotspot.style.borderVisible ? hotspot.style.borderWidth : 0
            context.fill()
            if (hotspot.style.borderVisible) {
                context.stroke()
            }
        }
    }
}
```

Canvas does not provide item-level polygon hit testing by itself. Use a full-screen `MouseArea` and a JavaScript point-in-polygon function, or pair Canvas rendering with invisible `Shape` hit regions. For maintainability, prefer `Shape` for each polygon hotspot in run mode.

### Polygon Editing

Polygon editing is feasible with the following interaction model:

* Store points as coordinates relative to the hotspot item's local geometry, or as normalized coordinates relative to the plasmoid size.
* Render the polygon with `Shape`/`PathSvg`.
* Render one visible vertex handle per point in edit mode.
* Each vertex handle gets a `DragHandler { target: null }` and updates `points[index].x/y`.
* Add points by double-clicking an edge in edit mode or by a toolbar action such as "Add point", then insert the new point into the nearest edge.
* Remove points by selecting a vertex and pressing Delete, or with a small contextual action. Keep a minimum of 3 points.

Example vertex handle delegate:

```qml
Repeater {
    model: polygonHotspot.points

    Rectangle {
        required property int index
        required property var modelData

        visible: root.editMode && polygonShape.selected
        width: 12
        height: 12
        radius: width / 2
        x: modelData.x - width / 2
        y: modelData.y - height / 2
        color: "#ffffff"
        border.color: "#1d4ed8"

        DragHandler {
            target: null
            cursorShape: Qt.SizeAllCursor
            property real startX: 0
            property real startY: 0

            onActiveChanged: {
                if (active) {
                    startX = polygonHotspot.points[index].x
                    startY = polygonHotspot.points[index].y
                } else {
                    root.saveHotspots()
                }
            }

            onActiveTranslationChanged: {
                var point = polygonHotspot.points[index]
                point.x = Math.max(0, Math.min(polygonShape.width, startX + activeTranslation.x))
                point.y = Math.max(0, Math.min(polygonShape.height, startY + activeTranslation.y))
                polygonPathSvg.path = root.svgPathFromPoints(polygonHotspot.points)
            }
        }
    }
}
```

Implementation note: `activeTranslation` is cumulative during a drag, so the snippet stores `startX/startY` when the drag begins and derives the live point position from those saved values.

### Polygon Hit Testing

There are two practical options:

1. `Shape.containsMode: Shape.FillContains` with pointer handlers on the `Shape`. This is direct and uses Qt's path containment, but can be slower with many complex polygons.
2. Manual point-in-polygon in JavaScript using a full-item `MouseArea`, then dispatch to the topmost hotspot. This gives complete control and works consistently with Canvas rendering.

Recommended run-mode hit strategy:

* For rectangles, use actual `Rectangle` delegates with `TapHandler`/`MouseArea`.
* For polygons, use `Shape.containsMode: Shape.FillContains` initially.
* If overlapping hotspots or event delivery get unreliable, switch to one top-level `MouseArea` that tests hotspots from last to first and launches the first match.

Manual point-in-polygon helper:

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

For normalized storage, map pointer coordinates into the same coordinate system before testing.

## Recommended Data Model

Store a JSON array of hotspot objects. Use normalized coordinates so the widget can be resized and still match the wallpaper placement reasonably. Normalized values are fractions of the plasmoid item size. During rendering, multiply by `root.width`/`root.height`.

Recommended schema:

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
  },
  {
    "id": "hotspot-002",
    "type": "polygon",
    "name": "Terminal hotspot",
    "enabled": true,
    "z": 1,
    "points": [
      { "x": 0.50, "y": 0.40 },
      { "x": 0.62, "y": 0.42 },
      { "x": 0.59, "y": 0.55 },
      { "x": 0.48, "y": 0.52 }
    ],
    "style": {
      "fillColor": "#22c55e",
      "fillOpacity": 0.08,
      "borderColor": "#86efac",
      "borderOpacity": 0.8,
      "borderWidth": 2,
      "borderVisible": true,
      "showInRunMode": false
    },
    "launcher": {
      "kind": "desktopEntry",
      "desktopEntry": "org.kde.konsole.desktop",
      "command": "",
      "url": ""
    }
  }
]
```

Notes:

* `fillColor` and `fillOpacity` should be separate to make transparent default styling simple and preserve a color for edit-mode display.
* `borderOpacity` should be separate from `borderVisible`; a user may want a visible but faint border.
* `showInRunMode` controls whether the region is truly invisible during normal use.
* `launcher.kind` should initially support `desktopEntry` and optionally `url`/`command` after launcher research confirms the safest Plasma 6 API.
* `z` resolves overlapping hotspot precedence. Higher z should win.

## Edit Mode Versus Run Mode

### Edit Mode

Edit mode should be an explicit widget state, not inferred from Plasma global edit mode alone. Plasma has a `Plasmoid.editMode` property documented as only available to containments like the panel widget, so this applet should store its own `plasmoid.configuration.editMode` or expose a contextual action/config button.

Edit-mode behavior:

* Single-click selects a hotspot.
* Drag inside selected hotspot moves it.
* Drag handles resize rectangles or move polygon vertices.
* Double-click should not launch applications.
* Fill opacity should temporarily increase to a visible editor value, for example `Math.max(savedOpacity, 0.15)`.
* Border and handles should be visible even if the run-mode region is transparent.
* Save after drag end, resize end, or explicit apply. Avoid writing JSON on every pointer move.

### Run Mode

Run-mode behavior:

* Hide handles and editor controls.
* Apply configured `showInRunMode`, fill opacity, and border visibility.
* Launch only on double-click to avoid accidental launches while using the desktop.
* Disable drag handlers and edit hit regions.
* For invisible regions, keep the input handler enabled even when visual opacity is zero.

### Double-Click Details

`MouseArea.doubleClicked(mouse)` is verified and works for mouse double-clicks. Its docs state `accepted` defaults to true; if set false in the double-click handler, the second click's pressed/released/clicked signals are emitted. `TapHandler.doubleTapped(eventPoint, button)` is also verified and follows platform double-click interval/distance via `QStyleHints`.

Recommendation:

* Use `TapHandler` for new code, because it composes cleanly with `DragHandler` and supports mouse/touch/stylus devices.
* Set `exclusiveSignals: TapHandler.DoubleTap` if available in the Plasma target Qt version so a single tap does not also trigger run behavior.
* Use `MouseArea` if Plasma's runtime Qt version or imports make `TapHandler.exclusiveSignals` problematic.

MouseArea fallback:

```qml
MouseArea {
    anchors.fill: parent
    enabled: !root.editMode
    acceptedButtons: Qt.LeftButton
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onDoubleClicked: root.launchHotspot(modelData)
}
```

## Approach Comparison

| Approach | Best For | Pros | Risks |
| --- | --- | --- | --- |
| `Rectangle` + handlers | Rectangular hotspots | Very simple, fast, easy resize handles | Rectangular only |
| `Shape` + `PathSvg` | Polygon rendering and run-mode hit regions | Declarative, styled fill/stroke, `FillContains` hit testing | Dynamic path updates need string generation; complex shapes can slow hit testing |
| `Canvas` | Custom drawing, previews, one-pass overlay | Very flexible, easy to loop over points | Raster texture uploads; no native item hit testing |
| Full-screen `MouseArea` + JS hit testing | Overlap control and Canvas pairing | Deterministic z-order dispatch | More custom code; must maintain geometry transforms carefully |

## Recommended Implementation Plan

1. Create `HotspotModel.js` helper functions for parse/save, normalized-to-pixel mapping, SVG path generation, and point-in-polygon.
2. Build `RectHotspot.qml` with selection, move drag, and four corner resize handles.
3. Build `PolygonHotspot.qml` with `Shape`, `PathSvg`, selection, move drag, vertex handles, and minimum 3-point enforcement.
4. Add a top-level editor toolbar or context actions: add rectangle, add polygon, duplicate, delete, edit launcher, toggle edit/run mode.
5. Persist only on completed edits, not during every pointer update.
6. Treat polygon creation as phase 2 if schedule is tight; rectangles alone satisfy the user's core wallpaper-launcher workflow.

## Risks And Mitigations

* Transparent visual items can still intercept input if their handlers are enabled. This is desired for hotspots, but edit controls must disable run handlers in edit mode.
* A fully transparent widget background should use `Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground`; otherwise the plasmoid theme may draw a background behind the hotspots.
* Wallpaper alignment depends on plasmoid size and placement. Normalized coordinates help, but the user may still need the widget to fill the desktop area manually.
* Complex polygon hit testing through `Shape.FillContains` may be expensive. Keep polygons simple, and fall back to JavaScript hit testing if many hotspots are expected.
* `plasmoid.configuration` is serialized by Plasma; avoid frequent writes during drags.
* Launcher execution is a separate research area. The geometry model should support `.desktop` entry IDs first, then commands/URLs if safe APIs are verified.

## Open Questions For Main Research

1. What is the most reliable Plasma 6 QML API for launching a configured `.desktop` application from a plasmoid?
2. Can the widget be made to cover the full desktop reliably without interfering with normal desktop context menus and icon interactions?
3. Should edit mode be toggled from a custom in-widget control, a plasmoid contextual action, or both?
4. Is polygon support required in the first implementation, or can rectangles ship first with polygon editing behind an experimental flag?

## Key External References Consulted

* Qt 6 `MouseArea` QML type: `doubleClicked`, `drag.target`, event propagation, `hoverEnabled`, `cursorShape`.
* Qt 6 `TapHandler` QML type: `doubleTapped`, `exclusiveSignals`, platform double-click interval/distance behavior.
* Qt 6 `DragHandler` QML type: `target`, `target: null`, `activeTranslation`, axis constraints, cursor shape.
* Qt 6 `Canvas` QML type: `onPaint`, `getContext("2d")`, `requestPaint()`, performance warnings for large/frequent updates.
* Qt 6 `Shape` and `ShapePath` QML types: path rendering, `containsMode: Shape.FillContains`, `fillColor`, `strokeColor`, `strokeWidth`, performance notes.
* Qt 6 `Path`, `PathLine`, and `PathSvg` QML types: path element support and SVG path-data string binding.
* KDE Plasma widget properties/configuration docs: `plasmoid.configuration`, KConfig entries, `Plasmoid.backgroundHints`, `PlasmaCore.Types.NoBackground`, Plasma 6 `ui/main.qml` entry point.