# Changelog

All notable changes to RF2-dashboard will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.2.24] - 2026-12

### Added
- dashboards in full-screen: TX battery voltage in the top bar, with orange/red warning colors based on transmitter battery settings
- Sensor Diagnostics: added to the full-screen dashboard top bar for quick access, with a back button to return to the dashboard

### Changed
- Full-screen top bar height increased for additional controls

## [2.2.23] - 2026-12

### Added
- Nitro dashboard: RX battery now uses the `RxBt` telemetry sensor, with low-battery red fill and status-bar alerts

### Fixed
- Arm disable reason panel not shown on newer Rotorflight firmware (arm switch flag moved from bit 25 to bit 26)
- Capacity audio: announcements (90%, 80%, ...) are re-armed when a new battery is connected without restarting the transmitter
- Sensor Diagnostics: "Run Tests" no longer hits the CPU limit (model sensors are scanned once per run instead of once per sensor)
- Unsaved widget text-color option now defaults to orange instead of zero

## [2.2.22] - 2026-12

### Fixed
- Status bar: elements are now stretched before the UI is built, so items are positioned correctly
- Status bar: elements now initialize `dx=0`, so the x offset is never nil before the first stretch

## [2.2.21] - 2026-09

### Added
- Fancy dashboard: new sensor cards status area on mk3 & tx15 (cards that turn orange/red on warning/alert)
- ESC temp and min cell voltage in the Fancy status bar/area

### Changed
- Fancy & Modern dashboards: layout and gauge refresh
- Thicker gauges on mk3 screens
- RF2 Server widget: new look

### Fixed
- Post-flight minimums no longer drop to 0 on momentary zero readings


## [2.2.20] - 2026-06

### Added
- **Sensor Diagnostics View**: New app-mode screen that validates each telemetry sensor — shows whether it is defined in Rotorflight, discovered in the TX sensor list, and unique (no duplicates). Includes a "Run Tests" button and per-sensor "Info" popup with remediation hints
- **Battery Profile MSP**: New `mspBatteryProfile` API (MSP 12.9+) for reading/writing the active battery profile
- **ROTORFL Rate Profile**: Added RotorFlight native rate type with its default values and column layout

### Changed
- **Sound files**: Moved from `RF2/SOUNDS/` to the shorter `RF2/S/` directory, this caused some teller audion to be ignored (full path exceed EdgeTX's 45-character limit)
`max_font_size` correctly at all sizes
- **statusbar**: Slide animation disabled

## [2.2.18] - 2026-03

### Added
- Support for official EdgeTX version 2.12.0

### Changed
- **Improved Warning Detection**: Status bar now more accurately highlights issues based on actual sensor thresholds
- **Better Visual Feedback**:
  - Status bar warnings and alerts now respond to your configured settings (e.g., maximum current)
  - Arc gauges on post-flight dashboard now have rounded corners for a cleaner look
- **Post-Flight Dashboard Polish**:
  - Headspeed display now correctly shows 100% when at maximum RPM
  - Text shadows automatically adjust to content width for better readability
  - Simplified status bar display for cleaner post-flight summary

---

## [2.2.17] - 2026-03

### Added

### Changed
- Capacity audio alerts are now automatically disabled when using the Nitro dashboard


## [2.2.16] - 2026-03

### Added
- **TX16mk3 Big Screen Support**: All dashboards updated to support the stunning 800px-wide display of the TX16mk3 - every element, label, gauge and bar now scales dynamically with the screen resolution
- New "Nitro" dashboard - focused on RX battery voltage display

### Changed
- Enhanced post-flight dashboard rendering for better readability on 800px screens

---

## [2.2.15] - 2026-02

### Added
- new second type of post-flight dashboard with bar-based layout
- rx/bec voltage drop detection (warn at 0.5v drop, alert at 0.9v drop)
- dynamic color calculation for post-flight arc gauges based on sensor thresholds
- link quality (rqly) metric display on post-flight dashboard
- do not prompt capacity warning when disconnected

### Changed
- updated rx voltage thresholds (warn: 15%/3.710v, alert: 7%/3.601v)
- post-flight dashboard layout improvements:
    - show max headspeed
    - show used capacity

### Fixed
- link quality error condition now checks connection state
- arm disable reason message display



## [2.2.14] - 2026-01
- Add top-bar when widget layout doesn't include one
- Improve dashboard selection logic
- Enable transition from post-flight dashboard to regular dashboard on arm/disarm
- Reset telemetry min/max values 4 seconds after connection (in addition to flight start)
- Show warning message for EdgeTX versions below 2.11.3 (the widget used to disappear)
- unified color for warning on post-flight dashboard

---

## [2.2.13] - 2026-01

### Added
- **Capacity Audio Alerts**: Play audio notifications when:
    - Capacity drops by 10%
    - Capacity below 20% (every 10 seconds)
    - Capacity below 30% (every 20 seconds)
- **Dynamic Status Bar**: Enhanced scrolling status bar with automatic alerts
- **Post-Flight Dashboard**: Added dashboard_post_1 for post-flight analysis

### Changed
- Enhanced flight stage detection logic
- Improved min/max telemetry value handling
- Reset min/max values automatically when flight starts

### Fixed
- Fixed issue where model image (not craft image) was not displayed

---

## [2.2.12]

### Added
- **Post-Flight Summary Dashboard**: Added comprehensive flight statistics display
- **Auto-Switch to Summary**: Automatically switches to summary view (post-flight dashboard) after landing
- **Reserve Capacity Setting**: Configurable reserve capacity (0-40%) for those who prefer to fly to 0%
- **Enhanced Flight Stage Detection**: Added new ON_AIR_PENDING state for improved flight phase tracking
- **Min/Max Telemetry Tracking**: Track min/max values for telemetry sensors to display on post-flight dashboard (replaces problematic telemetry sensor reset)

### Fixed
- Fixed unnecessary warning when connecting to MSP

### Known Issues
- Model images based on EdgeTX name are not displayed (images based on flight controller name work correctly)

---

## [2.2.11]

**Tested on**: TX16S, X10S, and TX15

### Added
- Continued separation of MSP vs Telemetry code
- Capacity announcements - voice alerts every 10% of capacity used
- Flight phase detection (pre-flight/in-flight/post-flight) in preparation for end-of-flight summary
- Display flight count (requires version 2.3.x snapshot)
- Display total model airtime (requires version 2.3.x snapshot)

### Known Issues
- Model images based on EdgeTX name are not displayed (images based on flight controller name work correctly)
- Unnecessary warning appears when connecting to MSP, even when arming is not requested

---

**Download**: https://github.com/offer-shmuely/RF2-dashboards
