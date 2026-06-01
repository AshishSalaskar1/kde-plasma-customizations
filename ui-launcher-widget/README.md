# Wallpaper Hotspot Launcher

Wallpaper Hotspot Launcher is a KDE Plasma 6 applet scaffold for desktop wallpaper-aligned launcher hotspots. Phase 1 provides the loadable Plasma package, configuration shell, local install scripts, and packaging workflow. Rectangle editing and application launching are planned for later phases.

## Requirements

- KDE Plasma 6
- `kpackagetool6`
- `plasmawindowed` for quick local testing
- `cmake` and KDE Frameworks development packages only if using the optional CMake install path

`plasmoidviewer` is another useful tester, but it usually comes from the `plasma-sdk` package and may not be installed by default.

## Package Layout

```text
package/
  metadata.json
  contents/
    config/
      config.qml
      main.xml
    ui/
      main.qml
      configGeneral.qml
src/
  CMakeLists.txt
```

The `package/` directory is the installable Plasma applet payload. Build files, helper scripts, and future native helper sources live outside it.

## Install For Local Development

Install the package directly from the working tree:

```sh
kpackagetool6 --type Plasma/Applet --install package
```

For iteration after the applet is already installed, use upgrade:

```sh
kpackagetool6 --type Plasma/Applet --upgrade package
```

The helper script chooses install or upgrade based on whether the applet ID is already present:

```sh
./scripts/install-local.sh
```

If Plasma has cached the old QML, restart Plasma Shell after upgrading:

```sh
systemctl --user restart plasma-plasmashell.service
```

## Create A Local `.plasmoid` Archive

Create an archive that can be selected from Plasma edit mode's local widget installation flow:

```sh
./scripts/package-plasmoid.sh
```

The archive is written to `dist/com.github.ashish.wallpaperhotspotlauncher.plasmoid`.

## Test The Applet

After installing or upgrading, launch the applet in a windowed Plasma host:

```sh
plasmawindowed com.github.ashish.wallpaperhotspotlauncher
```

You can also add the widget to the desktop from Plasma edit mode. A transparent applet only receives pointer input inside its own rectangular widget bounds, so resize the widget to cover the wallpaper region that should contain hotspots.

The applet can be resized down to a very small 24x24 area. Its edit-mode label is hidden by default; enable and customize it from the widget configuration if you want temporary text while positioning the widget.

## Optional CMake Install

When KDE Frameworks package development files are available, CMake can install the package too:

```sh
cmake -S . -B build
cmake --build build
cmake --install build
```

For normal local widget development, `kpackagetool6 --type Plasma/Applet --upgrade package` is the fastest path.