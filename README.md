# WinProcessExplorer

![Delphi](https://img.shields.io/badge/Delphi-12%20Athens-red?style=for-the-badge&logo=delphi&logoColor=white)
![Skia4Delphi](https://img.shields.io/badge/Skia4Delphi-UI-blue?style=for-the-badge)
![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Win32%20%7C%20Win64-lightgrey?style=for-the-badge&logo=windows&logoColor=white)
![Language](https://img.shields.io/badge/Language-Object%20Pascal-orange?style=for-the-badge)
![Architecture](https://img.shields.io/badge/Architecture-Native%20Windows-blueviolet?style=for-the-badge)

A Windows process and system monitoring application built with **Delphi 12 (VCL)** and **Skia4Delphi**. WinProcessExplorer brings live system telemetry and a Task Manager-style process view into a custom dark interface rendered with a set of reusable Skia-based VCL controls developed for this project.

> **Project status**
> WinProcessExplorer is a personal development / portfolio project. The README describes the implementation represented by the current source files. Screenshots and YouTube demonstrations should be added to the repository at the paths indicated below when they are available.

---

## Screenshots

The following images are intended to show the application UI and its custom controls. Add the screenshots to `Docs/screenshots/` using these filenames, or update the paths below to match the actual image names.

## 📸 Main Window

<p align="center">
  <img src="Docs/screenshots/main-window.png" alt="Main Window" width="800">
</p>

*The main window combines system-wide CPU, memory, disk and network indicators, historical charts, progress bars and a grouped process list.*

---

## Process list and application groups

<p align="center">
  <img src="Docs/screenshots/process-list.png" alt="Main Window" width="800">
</p>

*The process grid separates applications, background processes and Windows processes. Application processes are grouped under their visible top-level application, with child processes available through the expandable tree.*

## Process details

<p align="center">
  <img src="Docs/screenshots/process-details.png" alt="Main Window" width="800">
</p>

*The details dialog displays information about the selected process, including its PID, parent PID, user, category, thread count, memory usage, last displayed CPU value, status and executable path when it can be resolved.*

## Custom Skia controls

<p align="center">
  <img src="Docs/screenshots/skia-controls.png" alt="Main Window" width="800">
</p>

*The dashboard is built using reusable controls created for this application: cards, charts, progress indicators, buttons and a data grid.*

---

## YouTube videos

Video links can be added here when the demonstrations are published. The linked-thumbnail format below makes the preview image clickable and opens the video on YouTube.

- **Application overview** — [Watch on YouTube](https://www.youtube.com/watch?v=OVERVIEW_VIDEO_ID)
- **Process monitoring and grouping** — [Watch on YouTube](https://www.youtube.com/watch?v=PROCESS_VIDEO_ID)
- **Custom Skia VCL controls** — [Watch on YouTube](https://www.youtube.com/watch?v=SKIA_CONTROLS_VIDEO_ID)

To display a YouTube thumbnail instead of a text link, replace `YOUTUBE_VIDEO_ID` with the ID of the published video:

```markdown
[![WinProcessExplorer demo](https://img.youtube.com/vi/YOUTUBE_VIDEO_ID/0.jpg)](https://www.youtube.com/watch?v=YOUTUBE_VIDEO_ID)
```

---

## Overview

WinProcessExplorer is a native Windows desktop application for observing system activity and inspecting running processes.

The application presents four system-level metric cards:

- **CPU** — total processor utilization.
- **Memory** — physical memory usage as a percentage of installed RAM.
- **Disk** — physical disk throughput, displayed in MB/s.
- **Network** — combined network traffic, displayed in MB/s.

A time-series chart plots the collected telemetry over selectable time ranges. Progress indicators provide an additional compact view of CPU, memory and disk activity.

The lower part of the window contains a process grid inspired by the organization used in Windows Task Manager. Processes are classified into three main sections:

- **Apps** — processes associated with visible top-level application windows, with related child processes grouped beneath the application.
- **Background processes** — non-application processes that do not belong in the visible application groups.
- **Windows processes** — processes classified as system processes.

The process list includes executable name, PID, CPU usage, memory usage, thread count, user and status. Rows can be expanded or collapsed, and columns can be sorted.

The application also provides process details, a confirmation dialog for process termination, manual refresh and configurable telemetry / process-list settings.

---

## Features

### 1. Live system telemetry

System metrics are collected periodically and displayed in the dashboard.

| Metric | Collection method | Display |
|---|---|---|
| CPU usage | Windows `GetSystemTimes` API; calculated from changes in kernel, user and idle times | Percentage |
| Physical memory | Windows `GlobalMemoryStatusEx` API | Percentage of total physical RAM |
| Disk throughput | Windows Performance Data Helper (PDH), `PhysicalDisk(_Total)\Disk Bytes/sec` | MB/s |
| Disk active time | PDH `PhysicalDisk(_Total)\% Disk Time` counter | Percentage |
| Disk latency | PDH `PhysicalDisk(_Total)\Avg. Disk sec/Transfer` counter | Milliseconds |
| Network throughput | Windows IP Helper `GetIfTable`; inbound and outbound byte counters are combined | MB/s |

The network calculation excludes loopback interfaces. Disk counters are read through PDH; if the PDH library or counters are unavailable, the disk values remain at their initialized fallback values.

### 2. Process monitoring

The process snapshot is enumerated using the Windows Tool Help API:

- `CreateToolhelp32Snapshot`
- `Process32First`
- `Process32Next`

For accessible processes, the application queries process memory and timing information using Windows process APIs.

The memory value shown for an individual process is **Private Working Set**, obtained from `PROCESS_MEMORY_COUNTERS_EX.PrivateWorkingSetSize`. It is not the same measurement as total working set or private bytes.

Per-process CPU usage is calculated from changes in the process kernel and user execution times between samples, relative to the system CPU-time delta.

Other process information includes:

- Process ID (PID) and parent PID.
- Executable name.
- User account, when it can be resolved.
- Thread count.
- Process category.
- Executable image path in the process details dialog, when Windows allows it to be queried.

Some process information may be unavailable because of access restrictions, process lifetime changes or Windows security boundaries.

### 3. Task Manager-style process organization

The process grid has three top-level categories: **Apps**, **Background processes** and **Windows processes**.

Application grouping is based on visible top-level application windows and their eligible process descendants. A visible application root is used to associate child processes with the application that owns the window. This allows related processes to be displayed together even when their executable names differ.

Category and application rows display aggregate CPU, memory and thread totals. Individual process rows remain available beneath their corresponding group.

The grid is updated in place rather than being cleared and recreated on every refresh. This is intended to preserve the user's current scroll position, selection and expanded/collapsed state while new telemetry arrives.

### 4. Process actions and details

- **Refresh** requests an immediate telemetry collection.
- **Settings** opens the configuration dialog for the telemetry interval and process-list limit.
- **Details** opens a dialog with additional information about the selected process.
- **Terminate** asks for confirmation before attempting to terminate the selected process.

The application refuses to terminate protected low-numbered system processes and its own process. Windows may still deny termination of other processes when the current user does not have sufficient permissions.

### 5. Historical monitoring

The dashboard maintains short histories for the CPU, memory, disk and network metric cards. Each card can display a sparkline and a trend value derived from the latest samples.

The chart stores timestamped samples and supports selectable time windows:

- 1 minute
- 5 minutes
- 10 minutes
- 30 minutes
- 1 hour
- 6 hours

The chart can display CPU, memory, disk activity, disk throughput and network throughput as separate series.

---

## Custom Skia4Delphi VCL controls

A central part of this project is the collection of reusable Skia-based VCL controls developed alongside WinProcessExplorer. They provide a consistent dark appearance and custom drawing without relying on the standard visual appearance of the corresponding VCL controls.

The controls are implemented as separate units and are used directly by the main application.

### `TSkCard` — dashboard metric card

Used for the four headline system metrics.

The card presents a title, current value, trend information and a small history sparkline. It supports the dark dashboard palette and is used to keep the CPU, memory, disk and network summaries visually consistent.

### `TSkChart` — time-series chart

Used for the historical system telemetry.

The chart supports:

- Multiple timestamped data series.
- Configurable line and area-fill colors.
- Optional gradient area fills.
- Smooth curves and straight-line rendering.
- Horizontal and vertical grid lines.
- Configurable Y-axis range, steps, suffix and text styling.
- Legend display and series visibility.
- Selectable time ranges and range-change notification.
- Metric sampling through the `OnQueryMetricValue` event.
- Mouse interaction for time-range selection and legend items.

The application supplies values through the chart's metric-query event, keeping data collection separate from chart rendering.

### `TSkProgressBarStatus` — status progress indicator

Used for the CPU, memory and disk progress indicators.

The control combines a title, a progress track, a current status value and an optional subtitle. It supports configurable minimum and maximum values, solid or gradient fills, colors, rounded corners, border and background settings, and automatic or custom status text.

### `TSkDataGrid` — custom process grid

Used as the main process list.

The grid provides the data presentation and interaction needed by the process browser, including:

- Configurable columns and cell alignment.
- Rows with parent-child relationships.
- Expandable and collapsible groups.
- Row selection and optional check states.
- Cell text and secondary text.
- Per-cell colors, icons and images.
- Badge-style cells and heatmap values.
- Column sorting.
- Per-row action definitions.
- Custom scrollbar rendering.

The process hierarchy and process-specific values are supplied by the main form; the grid is responsible for presenting and interacting with those rows.

### `TSkButton` — Skia button

Used for Refresh, Settings, Details and Terminate actions, as well as in the dialogs.

The button supports custom drawing, configurable colors and borders, rounded corners, text styling, built-in vector icons and custom SVG path data. Its visual state responds to enabled, hover, pressed and focus conditions, with mouse and keyboard interaction handled by the control.

### `TSkPaintBox` — custom Skia drawing surface

The main form uses a Skia paint box to draw the small application branding area. The logo and accompanying text are drawn directly on the Skia canvas using vector shapes, paths and text.

---

## Architecture

The application separates periodic telemetry collection from VCL presentation.

```text
+--------------------------------------------------------------+
|                         VCL Main Form                        |
|                                                              |
|  Metric Cards       Time-Series Chart       Progress Bars    |
|                                                              |
|                 Process Grid + Actions                      |
+------------------------------+-------------------------------+
                               |
                               | UI-thread snapshot application
                               v
+--------------------------------------------------------------+
|                    Telemetry Snapshot                        |
|                                                              |
| CPU | RAM | Disk | Network | Process List | Timestamp        |
+------------------------------+-------------------------------+
                               ^
                               | Collected on worker thread
                               |
+--------------------------------------------------------------+
|                  TTelemetryWorkerThread                      |
|                                                              |
|  CollectSystemTelemetry()                                    |
|  ReadDiskCounters()                                          |
|  Queue snapshot application through TThread.Queue            |
+------------------------------+-------------------------------+
                               |
             +-----------------+-----------------+
             |                 |                 |
             v                 v                 v
       Windows APIs       Windows PDH       IP Helper API
       CPU / RAM /        Disk throughput,  Network interface
       processes          active time and   byte counters
                           latency
```

### Threading and UI updates

`TTelemetryWorkerThread` performs telemetry collection outside the main VCL thread. Once a snapshot has been collected, the worker queues the application of that snapshot through `TThread.Queue`.

The main form applies the snapshot to the cards, progress indicators, chart and process grid. VCL controls are therefore updated from the UI thread rather than directly from the telemetry worker.

A critical section protects shared state used by the worker and the main form. The worker can also be triggered for an immediate collection, for example after a manual refresh or a settings change.

### Main source responsibilities

| Source unit | Responsibility |
|---|---|
| `Forms.MainForm` | Main dashboard, telemetry coordination, process enumeration and classification, process grouping, sorting, details and process actions |
| `Forms.SettingsDialog` | Telemetry interval and process-list settings |
| `Forms.ProcessDetailsDialog` | Displays the selected process information |
| `Forms.ProcessActionDialog` | Informational, warning and confirmation dialogs |
| `mySkiaControls.Types` | Shared types and common base-control infrastructure for the custom controls |
| `mySkiaControls.Icons` | Shared icon definitions used by the custom controls |
| `mySkiaControls.Card` | Dashboard metric card |
| `mySkiaControls.Chart` | Timestamped multi-series chart |
| `mySkiaControls.ProgressBarStatus` | Progress indicator with status text |
| `mySkiaControls.DataGrid` | Custom hierarchical data grid |
| `mySkiaControls.Button` | Custom Skia button |

---

## Technology stack

- **Delphi 12 / Object Pascal**
- **VCL** — native Windows desktop application framework.
- **Skia4Delphi** — Skia-based rendering for the custom controls and drawing surfaces.
- **Windows API** — process enumeration, process information, CPU and memory telemetry, and window-related operations.
- **PDH (Performance Data Helper)** — physical disk performance counters.
- **IP Helper API** — network interface byte counters.
- **System.Threading / VCL thread facilities** — background telemetry collection and UI-thread dispatch.

The project is designed as a native Windows application. It is not a web application and does not require a cloud service for its monitoring functions.

---

## Requirements

- Windows.
- Embarcadero RAD Studio with **Delphi 12** and VCL support.
- **Skia4Delphi** installed and configured for the target platform.
- Access to the Windows APIs used by the application.
- Sufficient process permissions to query the details that Windows exposes to the current user.

Some process details and termination operations depend on the permissions of the account running the application.

---

## Building from source

1. Clone the repository:

   ```bash
   git clone https://github.com/ciprian-prunoiu/WinProcessExplorer.git
   ```

2. Open the WinProcessExplorer Delphi project (`.dproj`) in RAD Studio.

3. Make sure Skia4Delphi is installed and available in the Delphi library/search paths.

4. Verify that the project can locate all `mySkiaControls.*` units.

5. Select the Windows target platform and build the project.

> The repository should include the Delphi project file, the required source units and any runtime assets needed by the application. Do not commit machine-specific `.dproj.local` files or IDE-generated temporary files.

---

## Configuration

The Settings dialog allows the user to configure:

- The telemetry update interval.
- The process-list row limit.

A manual Refresh action requests a new telemetry snapshot without waiting for the next scheduled interval.

---

## Current implementation notes and limitations

- Process information is subject to Windows access permissions. Protected or elevated processes may expose only partial information.
- A process can start or exit while a snapshot is being collected; consequently, some values can be unavailable for an individual sample.
- The per-process memory figure is Private Working Set, not total working set or private bytes.
- Network throughput is calculated from the change in combined inbound and outbound interface byte counters. Loopback traffic is excluded.
- Disk telemetry depends on the availability of the relevant PDH counters.
- CPU and throughput values are sample-based measurements; they are not intended to replace specialized diagnostic or performance-analysis tools.
- Process termination is potentially disruptive. The application asks for confirmation and blocks selected protected cases, but the user remains responsible for choosing the correct process.

---

## License

No license has been specified in the current project materials. Add a `LICENSE` file and update this section before distributing the source under an open-source license.

---

## Acknowledgements

- **Embarcadero** — Delphi and the VCL framework.
- **Skia4Delphi** — Skia graphics integration for Delphi.
- **Microsoft Windows SDK** — Windows APIs used for process and system telemetry.
