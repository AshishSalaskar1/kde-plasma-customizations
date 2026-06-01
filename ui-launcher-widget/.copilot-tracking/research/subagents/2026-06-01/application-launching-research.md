<!-- markdownlint-disable-file -->
# Subagent Research: Launching Configured Applications from KDE Plasma 6 QML Plasmoids

Date: 2026-06-01
Scope: Research only. Focused on safe/recommended ways for a KDE Plasma 6 QML plasmoid widget to launch configured applications from user-defined hotspots.

## Executive Summary

The most robust architecture is a small C++ QML plugin/helper that accepts a stored desktop service ID, resolves it with `KService::serviceByStorageId(...)` or `KService::serviceByDesktopName(...)`, and launches it with `KIO::ApplicationLauncherJob`. This is the same family of APIs used by KDE's own Kicker/Kickoff application launcher backend.

A pure QML plasmoid can hand URLs/files to the desktop using `Qt.openUrlExternally(...)`, and Plasma 6 still exposes old data-engine support through `org.kde.plasma.plasma5support.DataSource`. However, neither is ideal as the primary application launcher path for this widget:

* `Qt.openUrlExternally(...)` is URL/file-oriented, not a desktop-service launcher. It only reports that the request was handed to the OS, not that the app actually launched.
* `Plasma5Support.DataSource`/`executable` is a compatibility path for Plasma 5-era data engines and implies arbitrary command execution risks.
* `KProcess`, `KIO::ApplicationLauncherJob`, `KIO::CommandLauncherJob`, `KIO::OpenUrlJob`, `KService`, and application chooser widgets are C++ APIs, not directly available to ordinary plasmoid QML unless exposed by a plugin/native interface.

Recommendation: Store applications as desktop IDs/storage IDs, not raw commands. Build a minimal C++ helper for launching and, ideally, for listing/selecting applications in the configuration UI.

## Research Inputs

### Local Workspace

* `idea.md`: User wants transparent desktop wallpaper hotspots that launch configured applications on double click.
* Primary research document: `.copilot-tracking/research/2026-06-01/kde-plasma-wallpaper-hotspot-launcher-widget-research.md` identifies application-launching research as a pending subagent task.

### Authoritative / Upstream Sources Consulted

* KDE Plasma widget docs:
  * `https://develop.kde.org/docs/plasma/widget/`
  * `https://develop.kde.org/docs/plasma/widget/configuration/`
  * `https://develop.kde.org/docs/plasma/widget/plasma-qml-api/`
  * `https://develop.kde.org/docs/plasma/widget/porting_kf6/`
  * `https://develop.kde.org/docs/plasma/widget/c-api/`
* Qt 6 docs:
  * `https://doc.qt.io/qt-6/qml-qtqml-qt.html#openUrlExternally-method`
  * `https://doc.qt.io/qt-6/qdesktopservices.html`
* Freedesktop Desktop Entry Specification:
  * `https://specifications.freedesktop.org/desktop-entry-spec/latest/file-naming.html`
  * `https://specifications.freedesktop.org/desktop-entry-spec/latest/recognized-keys.html`
  * `https://specifications.freedesktop.org/desktop-entry-spec/latest/exec-variables.html`
* KDE source inspected via shallow sparse checkouts:
  * `plasma/plasma-desktop`, applets `kicker` and `kickoff` QML.
  * `plasma/plasma-workspace`, `applets/kicker` C++ backend.
* Locally installed KDE Frameworks 6 headers:
  * `/usr/include/KF6/KIOGui/kio/applicationlauncherjob.h`
  * `/usr/include/KF6/KIOGui/kio/commandlauncherjob.h`
  * `/usr/include/KF6/KIOGui/kio/openurljob.h`
  * `/usr/include/KF6/KIOCore/kio/untrustedprogramhandlerinterface.h`
* Locally installed Plasma QML type metadata:
  * `/usr/lib/qt6/qml/org/kde/plasma/plasma5support/plasma5supportplugin.qmltypes`
  * `/usr/lib/qt6/qml/org/kde/plasma/core/corebindingsplugin.qmltypes`

## Launching Options Evaluated

### 1. C++ Helper Using `KService` + `KIO::ApplicationLauncherJob` - Recommended

What it does:

* Store a desktop entry identifier in QML config, typically a storage ID such as `org.kde.dolphin.desktop`, `systemsettings.desktop`, or another menu/application ID.
* C++ resolves the ID to `KService::Ptr` using `KService::serviceByStorageId(...)` or `KService::serviceByDesktopName(...)`.
* C++ launches the service with `KIO::ApplicationLauncherJob(service)`.

Evidence:

* KDE's Kicker/Kickoff backend uses `KIO::ApplicationLauncherJob` for app entries. In `AppEntry::run`, upstream code constructs `new KIO::ApplicationLauncherJob(m_service)` or `new KIO::ApplicationLauncherJob(*m_serviceAction)`, sets a notification UI delegate, and starts the job.
* `RecentUsageModel::trigger` resolves `applications:<storageId>` resources with `KService::serviceByStorageId(storageId)` and launches with `KIO::ApplicationLauncherJob(service)`.
* The KF6 header says `ApplicationLauncherJob` runs an application, creates startup notification, reports startup errors such as program not found, supports desktop-file services and service actions, and has `setStartupId(...)` for X11 startup notification / Wayland XDG activation tokens.

Benefits:

* Uses desktop files correctly, including `Exec`, `TryExec`, `DBusActivatable`, `Terminal`, startup notification, service actions, icon/name metadata, MIME support, and KDE integration.
* Avoids shell quoting issues because the helper never concatenates user input into a shell command.
* Gives better error handling through `KJob` result signals and `KNotificationJobUiDelegate` / `KIO::createDefaultJobUiDelegate(...)`.
* Aligns with KDE's own launcher implementation.

Implementation sketch:

```cpp
// launcherhelper.h
#pragma once

#include <QObject>

class LauncherHelper : public QObject
{
    Q_OBJECT
public:
    Q_INVOKABLE bool launchDesktopId(const QString &storageId);
};
```

```cpp
// launcherhelper.cpp
#include "launcherhelper.h"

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

QML call shape:

```qml
MouseArea {
    acceptedButtons: Qt.LeftButton
    onDoubleClicked: launcherHelper.launchDesktopId(hotspot.desktopId)
}
```

Notes:

* Do not block with `exec()` for normal launches. The `ApplicationLauncherJob` header explicitly says it is potentially a GUI job and `start()` should be used.
* For desktop service actions, expose a separate method that accepts a validated action ID and uses `KServiceAction` only after resolving it from the service's action list. Do not accept arbitrary action command strings from QML.

### 2. C++ Helper Using `KIO::CommandLauncherJob` - Acceptable for Expert/Advanced Command Mode Only

What it does:

* Launches a command either as a shell command string or as an executable plus argument list.

Evidence:

* KDE Kicker's `ProcessRunner::runMenuEditor` uses `KService::serviceByDesktopName("org.kde.kmenuedit")`, then `KIO::CommandLauncherJob(service->exec(), {arg})`, sets `setDesktopName(service->desktopEntryName())`, and starts it.
* The KF6 header says `CommandLauncherJob` creates startup notification, reports program-not-found, and finishes when the command is started.
* The header warns the single-string constructor passes the command to the shell "as is" and it must already be quoted. It recommends the executable/args constructor when launching a filename/executable.

Benefits:

* Useful for an optional "custom command" mode.
* Supports startup notification via `setDesktopName(...)` or executable name.

Risks:

* The shell-command constructor is injection-prone if any user-configurable pieces are concatenated.
* Quoting rules become the widget's responsibility.
* Commands lack rich desktop-file metadata unless carefully paired with `setDesktopName(...)`.

Recommendation:

* If custom commands are supported, make them explicit advanced settings.
* Prefer storing an executable path plus an array/list of arguments and use `CommandLauncherJob(executable, args)`.
* Do not interpolate hotspot names, labels, URLs, or other user strings into a shell command.
* Do not use a custom command as the default beginner path.

### 3. `KIO::OpenUrlJob` - Good for Opening Files/URLs, Not Primary App Launch

What it does:

* Opens a URL with the associated application, handles MIME type lookup, and can run desktop files/executables depending on explicit settings/dialogs.

Evidence:

* Kicker `RecentUsageModel::trigger` uses `KIO::OpenUrlJob(resourceUrl, mimeType)` for recent documents, sets a UI delegate, enables `setShowOpenOrExecuteDialog(true)`, and starts it.
* The KF6 header says `OpenUrlJob` finds the right way to open a URL, including MIME type, associated application, desktop files, executables, and browser preferences.
* Security defaults changed from old `KRun`: `setRunExecutables` is off by default, and executable/open dialogs are separate.

Use cases for this widget:

* Optional hotspot target type: open a document, folder, web URL, or `mailto:` link.
* Not ideal for "launch this configured application" when a desktop service ID is known.

Recommendation:

* Use `OpenUrlJob` for URL/file targets through the C++ helper.
* Keep application targets and URL/file targets separate in the data model.

### 4. `Qt.openUrlExternally(...)` - Pure QML Fallback for URLs Only

What it does:

* QML wrapper around desktop URL handling, backed by `QDesktopServices::openUrl(...)`.

Evidence:

* Qt docs say it attempts to open a target URL in an external application based on desktop preferences.
* Return value `true` means the request was successfully handed to the OS; the launched app may still fail later and that is not reported back.
* `QDesktopServices` docs describe opening web URLs and local files using suitable applications. They also warn that executable handling depends on desktop settings and may involve permission prompts or prevention.

Use cases:

* Pure QML fallback for `https://`, `file://`, `mailto:`, or folders/documents.
* Not recommended for launching `.desktop` application IDs. A string like `org.kde.dolphin.desktop` is not a URL. A `file:///usr/share/applications/org.kde.dolphin.desktop` URL may be opened as a desktop file, text, or execution prompt depending on trust/executable state and desktop policy.

Recommendation:

* Safe to expose as `openUrl` target mode, not as the app launcher mode.
* Treat a `true` return as "request submitted", not "application launched".

### 5. `Plasma5Support.DataSource` with `executable` Engine - Possible Pure QML Compatibility Path, Not Recommended

What it does:

* Plasma 5-era data engine/service mechanism, now in `org.kde.plasma.plasma5support` for Plasma 6.
* The old pattern is to set `engine: "executable"` and connect to a command source or request a service operation.

Evidence:

* Plasma 6 porting docs say data-engine types moved from `PlasmaCore` to the new `Plasma5Support` library:
  * `PlasmaCore.DataSource` -> `Plasma5Support.DataSource`
  * `PlasmaCore.DataModel` -> `Plasma5Support.DataModel`
* Local qmltypes confirm `org.kde.plasma.plasma5support/DataSource 2.0` exposes `engine`, `connectedSources`, `connectSource(source)`, `disconnectSource(source)`, `serviceForSource(source)`, and `newData(...)`.

Use cases:

* Legacy QML-only plasmoids that already rely on data engines.
* Quick prototypes where the user knowingly enters a command.

Risks:

* It is explicitly compatibility support, not the modern Plasma 6 direction.
* Command execution from QML expands the widget's attack surface.
* Shell quoting and injection risks are easy to introduce.
* Less clear startup notification and Wayland activation behavior than KIO launcher jobs.

Recommendation:

* Do not make this the primary implementation for the wallpaper hotspot launcher.
* If used temporarily, restrict it to fixed commands controlled by the widget developer, not user-provided arbitrary command text.

### 6. Direct `KProcess` from QML - Not Available Without C++

`KProcess` is a C++ API. Pure plasmoid QML cannot instantiate or use it unless a plugin exposes a wrapper. If a C++ helper is being built anyway, prefer `KIO::ApplicationLauncherJob` for desktop applications and `KIO::CommandLauncherJob`/`QProcess` only for advanced custom command behavior.

## Pure QML vs C++ Capability Matrix

| Capability | Pure QML Plasmoid | Requires C++ Helper/Plugin | Notes |
| --- | --- | --- | --- |
| Open HTTP/file/mail URL | Yes, via `Qt.openUrlExternally(...)` | Optional | Good fallback for URL target mode. Limited error feedback. |
| Launch desktop app by service/storage ID | Not cleanly via public QML APIs | Yes | Recommended: `KService` + `KIO::ApplicationLauncherJob`. |
| Parse desktop files correctly | No practical public QML API | Yes | Let `KService` and KIO handle desktop-entry semantics. |
| Launch desktop service action/jumplist | No practical public QML API | Yes | Use `KServiceAction` after resolving from service. |
| Launch arbitrary command | Possible via `Plasma5Support.DataSource` compatibility path | Better with C++ | Strong security and quoting concerns. |
| Use `KProcess` | No | Yes | Prefer KIO launcher jobs for this use case. |
| Show native app chooser/open-with dialog | No simple public QML app picker found | Yes | C++ can expose `KService` model or use KIOWidgets/KOpenWithDialog where appropriate. |
| List installed applications for config UI | Not through stable public QML found | Yes, or risky private Kicker import | KDE's own launchers use private Kicker models. |

## Application Selection UI Research

### Plasma Config Basics

KDE's plasmoid config docs say:

* `contents/config/main.xml` defines KConfig entries serialized into `~/.config/plasma-org.kde.plasma.desktop-appletsrc`.
* Config entries are exposed as `plasmoid.configuration.variableName`.
* Config pages define `property alias cfg_name: control.property` so Apply/Discard works.
* For Plasma 6, config page roots should be KCM components from `org.kde.kcmutils`, commonly `KCM.SimpleKCM`.
* Config UI should use normal `QtQuick.Controls` plus Kirigami layout, not Plasma panel-styled controls.

Potential config schema for hotspot app targets:

```xml
<entry name="hotspotsJson" type="String">
    <default>[]</default>
</entry>
```

Each hotspot target object can store:

```json
{
  "id": "hotspot-1",
  "targetType": "desktopId",
  "desktopId": "org.kde.dolphin.desktop",
  "displayName": "Dolphin",
  "iconName": "org.kde.dolphin"
}
```

### App Picker Options

1. C++ exposed application model - recommended.

   Build a `QAbstractListModel` that enumerates `KServiceGroup::root()` / application services and exposes roles such as `name`, `genericName`, `iconName`, `storageId`, `desktopEntryName`, `comment`, and maybe category. The config page can present a searchable `ListView`/dialog in QML and store the selected `storageId`.

   This avoids private API dependency and enables validation before saving.

2. Text field for desktop ID - acceptable MVP.

   A config page can use `TextField` for `desktopId` plus a validation button backed by C++. This is less friendly but safe if launch always resolves through `KService` and refuses unknown IDs.

3. FileDialog for `.desktop` files - partial fallback.

   KDE config docs show a `FileDialog` pattern for `Path` entries. A `.desktop` file path can be selected, but direct launching by path is trickier and less ideal than a storage ID because desktop files outside standard application directories can be untrusted. If supporting this, C++ should convert standard-location desktop files to storage IDs or use `KService::serviceByDesktopPath(...)` and apply KDE trust checks.

4. Private `org.kde.plasma.private.kicker` models - possible but risky.

   KDE's Kickoff/Kicker QML imports `org.kde.plasma.private.kicker as Kicker` and uses `Kicker.RootModel`, `AppsModel`, favorites models, and `model.trigger(...)`. The Plasma C++ API docs explicitly warn that private QML plugins can be imported by other widgets, but may break when Plasma updates. This can be useful for experiments but should not be the project's main architecture.

5. Native open-with/application chooser dialogs.

   `KIO::ApplicationLauncherJob` can invoke an open-with dialog when constructed without a service, and KIOWidgets has `KOpenWithDialog`, but these are C++/widgets facilities, not a direct public QML plasmoid config control. They are better suited for choosing an app to open a specific file/URL than selecting a general launcher target.

## Desktop File / Service ID Handling

Freedesktop desktop-entry spec findings:

* Applications are described by `.desktop` files.
* A desktop file ID is based on a desktop file installed under an `applications/` directory in an `$XDG_DATA_DIRS` component, removing the `applications/` prefix and turning `/` into `-`.
* Example: `/usr/share/applications/foo/bar.desktop` has ID `foo-bar.desktop`.
* If duplicate IDs exist, `$XDG_DATA_DIRS` precedence determines the winner.
* Application desktop filenames should follow reverse-DNS conventions, e.g. `org.example.FooViewer.desktop`.
* `Exec` is not a plain shell snippet. It has desktop-entry-specific quoting and field-code rules (`%f`, `%F`, `%u`, `%U`, `%i`, `%c`, `%k`, etc.).
* `DBusActivatable=true` means launchers should ignore `Exec` and use D-Bus activation, while still keeping `Exec` for compatibility.
* `TryExec`, `NoDisplay`, `Hidden`, `OnlyShowIn`, `NotShowIn`, `Terminal`, `StartupNotify`, and `StartupWMClass` all affect whether and how a launcher should present/run an app.

Implication: The widget should not parse or execute the `Exec` key itself. Store a service/storage ID and let `KService`/KIO handle the desktop-entry semantics.

## Security and Platform Risks

### Arbitrary Command Execution

Risk: A wallpaper hotspot that runs arbitrary command strings is a local code execution feature. That may be fine for a personal widget but should be explicit, constrained, and never mixed with untrusted inputs.

Mitigations:

* Default target type should be `desktopId`, not `command`.
* Store and launch desktop service IDs via `KService`, not raw `Exec` strings.
* If custom command mode exists, label it as advanced, keep it off by default, and prefer executable + args over shell command strings.
* Never concatenate user-provided hotspot labels, paths, or URLs into shell commands.
* Validate IDs at config time and launch time.

### Quoting and Desktop `Exec` Semantics

Risk: Desktop `Exec` lines are not shell commands and have special field-code expansion rules. Incorrect parsing can break apps or create injection bugs.

Mitigation: Do not parse `Exec`. Use `KService` + `ApplicationLauncherJob`.

### Untrusted `.desktop` Files

Risk: Launching a `.desktop` file selected from an arbitrary path may require trust prompts or may be refused. KIO has dedicated untrusted-program handling; Qt URL opening behavior depends on desktop settings.

Evidence:

* `OpenUrlJob` docs say running executables is off by default; executable/open dialogs and remote executable restrictions are explicit.
* `UntrustedProgramHandlerInterface` docs describe prompting for untrusted executables or desktop files outside standard locations and setting execute bits/making service files executable.

Mitigation:

* Prefer installed application IDs from standard app locations.
* If supporting file-path `.desktop` targets, run them through KIO/KService with a UI delegate and avoid bypassing trust checks.

### Wayland/X11 Activation

Risk: On Wayland, focus stealing prevention and activation tokens matter. Shelling out with raw commands gives weaker integration.

Evidence:

* `ApplicationLauncherJob` and `CommandLauncherJob` expose `setStartupId(...)`; docs identify X11 startup notification and Wayland XDG activation tokens.

Mitigation:

* Prefer KIO launcher jobs so startup notification and activation handling remain aligned with KDE.
* If focus/activation problems appear during implementation, research whether the plasmoid can provide a startup ID/token to the helper or whether KIO handles enough context automatically from Plasma.

### Sandboxing / Store Packaging

Risk: A compiled C++ plasmoid helper changes distribution. KDE widget docs note compiled widgets cannot be shipped as a simple KDE Store widget package in the same way as pure QML packages; distro packaging/AUR/OBS/PPA style distribution may be needed.

Mitigation:

* For local personal install, compiled helper is acceptable.
* If KDE Store distribution is a hard requirement, consider a pure-QML limited mode or split helper package.

### Private API Drift

Risk: Importing `org.kde.plasma.private.kicker` can work on a given Plasma version but may break across updates.

Mitigation:

* Do not depend on private Kicker models for the core product unless accepting a maintenance burden.
* If prototyping with private Kicker APIs, isolate behind a small adapter and keep the C++ helper plan as the stable path.

## Recommended Architecture for This Widget

1. Model hotspot launch targets as structured data:

```json
{
  "targetType": "desktopId",
  "desktopId": "org.kde.dolphin.desktop"
}
```

2. Implement a C++ QML plugin with:

* `launchDesktopId(storageId)`
* `validateDesktopId(storageId)`
* `applicationsModel` or `ApplicationModel` for config search/select
* Optional `openUrl(url)` implemented with `KIO::OpenUrlJob`
* Optional advanced `launchCommand(executable, args)` implemented with `KIO::CommandLauncherJob`

3. Config UI:

* MVP: `KCM.SimpleKCM` + `TextField` for desktop ID + validation/preview.
* Better: searchable application picker backed by the helper's model.
* Store only stable IDs and display metadata caches; re-resolve at launch time.

4. Launch flow:

```qml
function launchHotspot(hotspot) {
    if (hotspot.targetType === "desktopId") {
        launcher.launchDesktopId(hotspot.desktopId)
    } else if (hotspot.targetType === "url") {
        launcher.openUrl(hotspot.url)
    }
}
```

5. Avoid raw command mode for the first implementation unless the user explicitly wants it.

## Open Questions / Follow-Up Research

* Is a compiled helper acceptable for the user's desired "install from local file" workflow, or must the deliverable remain pure QML/KPackage? This decision changes the launch strategy sharply.
* Which installed Plasma version should be targeted first: 6.0+, 6.4+, or latest rolling? This affects available KF6 APIs and packaging details.
* Does the widget need to support launching Flatpak apps specifically? Flatpak app desktop IDs should work through desktop files, but testing on the target distro is recommended.
* Should hotspot targets include URL/file opening in addition to applications? If yes, expose `OpenUrlJob` separately.
* Does the implementation need a friendly app picker in v1, or is desktop ID entry acceptable for an MVP?

## Bottom Line

For the wallpaper hotspot launcher, the safe and KDE-native answer is: store a configured application as a `.desktop` service/storage ID and launch it through a small C++ helper using `KService` and `KIO::ApplicationLauncherJob`. Pure QML can open URLs and can probably execute commands through compatibility data engines, but those paths are less precise, less secure, and less aligned with Plasma 6's current architecture.