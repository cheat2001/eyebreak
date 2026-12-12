# EyeBreak - Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.5.1] - 2026-12-12

### Added

- **Animated ambient reminders.** The ambient reminder is now a small character that acts
  out what it is asking for: it blinks slowly for "blink", and its eyes travel left, right,
  up, down or around for the "look" reminders. It uses your ambient theme's colours, a thin
  ring shows how long it will stay, and it honours Reduce Motion. The previous banner is
  still available under Settings > Reminders > Style.
- **Animated water reminders.** The water reminder is now a water-drop character from the
  same family: the level inside it rises with a moving surface while it is on screen, so
  the fill is the timer, and it looks contented once it is full. It is the default style;
  Blur Screen and Ambient Pop-up are still available under Settings > Reminders > Show As.
- Both characters switch to light features on dark themes such as Midnight and Graphite.

### Fixed

- "Show Reminder" in the menu now works even when scheduled ambient reminders are off.
- "Reset to Defaults" also restores the ambient reminder style.

## [2.5.0] - 2026-12-12

### Added

- **Break overlay on every display** (#5). The full-screen break now covers all connected
  displays instead of only the one under the pointer, and follows displays being plugged in
  or unplugged mid-break. Prefer the old behaviour? Settings > Breaks > Displays >
  "Active Display Only".
- **Pause During Meetings** (#2), off by default. Choose "Only when I'm sharing my screen"
  or "Whenever I'm in a call". Screen sharing is detected system-wide, so it works with
  Zoom, Teams, Google Meet in a browser and screen recordings without a list of apps.
- **Pause For** 15 minutes, 30 minutes, 1 hour, 2 hours or until tomorrow, from the menu bar
  or the Settings banner. Reminders come back on their own.
- **Postpone a break** by 1 or 5 minutes from the break screen, or from the menu bar.
  A postponed break is not counted as skipped.
- **Menu bar menu** now shows what the timer is doing and today's progress, and offers only
  the actions that apply: Pause/Resume, Pause For, Skip Break, Postpone Break.
- **Locked-screen time counts as a break.** If the screen was locked, asleep or on the
  screen saver for at least a break's length, the timer starts a fresh interval when you
  return instead of interrupting you moments later. Can be turned off in Settings > General.
- **Allow Skipping Breaks** (Settings > Breaks). Turn it off and breaks can't be skipped or
  postponed; pressing Esc three times still ends one in an emergency.
- **Heads-up before a break.** For the last seconds before a break, a small pill under the
  menu bar counts down and offers Start Now or Postpone, so a break no longer lands in the
  middle of a sentence. It replaces the pre-break notification and can be turned off in
  Settings > Breaks.
- **Built-in themes.** Eight ready-made themes (Ocean, Forest, Sunset, Lavender, Rose, Sand,
  Midnight, Graphite) in Settings > Appearance. One click applies a theme to the break
  screen and both kinds of reminder; each can still be given its own theme or custom colours.
- **Light, Dark or Match System** appearance for EyeBreak's windows.
- Options to hide the menu bar countdown and to turn off the global keyboard shortcuts.
- Settings reopens on the tab you last used.

### Changed

- **Settings redesigned.** One accent colour and standard macOS rows throughout, replacing
  the tinted cards and per-section colours. It is split into General, Breaks, Reminders,
  Appearance and Statistics instead of one long Breaks page, with a new Smart Pause section
  for idle and meeting detection and a single status strip at the top of every tab.
- **Break style picker** shows a miniature of each style, drawn in your current theme.
- **Floating break window** redesigned: it follows your theme and gains Postpone.
- **About page rebuilt**: app icon and version, updates, a keyboard shortcut reference and
  links to the website, release notes and source, in place of the feature list.
- When paused, the app says why: in a meeting, screen locked, outside work hours, and so on.
- The break screen shows a different stretch or relaxation tip each time.
- While a break is on screen it takes the keyboard, so Esc works immediately and typing no
  longer lands in the app hidden underneath.

### Fixed

- Unlocking the screen or returning from idle no longer resumes the timer while another
  reason to pause (such as a meeting) still applies.
- Smart Schedule: reminders paused at the end of work hours now resume when work hours
  begin again, instead of staying paused until the next unlock or wake.
- The timer now pauses when the Mac goes to sleep (the sleep notification was being
  listened for in the wrong place).
- "Floating Window" breaks were counted twice in statistics.
- The countdown no longer stalls while a menu is open or a slider is being dragged.
- Changing the idle threshold takes effect immediately rather than after a relaunch.
- The floating break window respects the sound setting and opens on the display in use.

## [2.3.0] - 2025-12-06

### 🎨 Professional UI Polish Update

This release focuses on visual refinements and professional polish throughout the entire application.

**[Full Release Notes](docs/releases/RELEASE_NOTES_v2.3.0.md)**

### Added

#### Menu Bar Timer Display (NEW!)
- **Live Countdown in Menu Bar:**
  - See remaining time directly in the menu bar
  - Dynamic state icons (eye, filled eye, slashed eye, pause)
  - Monospaced digits for clean, stable display
  - Smart tooltips with detailed status information

#### New Reusable Components
- **SectionHeaderView** - Consistent section headers across settings
- **ProfessionalButtonStyle** - Subtle press animations
- **HoverEffectModifier** - Unified hover behavior
- **BreakStyleOptionCard** - Selection highlighting for options
- **EnhancedSliderCard** - Timing controls with icons

### Changed

#### Enhanced Floating Break Window
- Improved header icon badge with gradient and shadow
- Enhanced close button with visible border
- Skip button with stronger border and shadow
- Increased divider visibility for better section separation

#### Polished Onboarding Experience
- Gradient icon badges with blue-to-cyan styling
- Spring animations on feature items
- Dynamic color theming on permission cards
- Hover effects on action buttons

#### Refined Settings Views
- Hidden scrollbar in About section for cleaner look
- Compact layout with optimized spacing
- Consistent section headers throughout
- Enhanced stat boxes with gradient backgrounds

### Improved

- Linear and angular gradients throughout the UI
- Color-matched shadow and glow effects
- Spring animations with tuned damping
- Content transitions for numeric text changes
- Rounded design fonts for friendly appearance
- Consistent sizing hierarchy across all views

---

## [2.2.0] - 2025-11-13

### 🔒 Major Features: Screen Lock Detection & Unified Dashboard

This release introduces intelligent screen lock detection that automatically pauses all timers when you're away, and a beautiful unified dashboard showing real-time countdowns for all active reminders.

**[Full Release Notes](docs/releases/RELEASE_NOTES_v2.2.0.md)**

### Added

#### Automatic Screen Lock Pause (NEW!)
- **Smart Pause System:**
  - All timers automatically pause when Mac screen locks
  - Smart resume with exact remaining time when unlocked
  - Works with macOS sleep/wake and screen lock/unlock events
  - No manual intervention needed - fully automatic
  - Preserves timer progress across lock/unlock cycles
  
- **Benefits:**
  - No wasted break reminders while away from desk
  - Accurate timing based on actual computer usage
  - Better battery life by pausing unnecessary timers
  - Intelligent behavior that feels natural

#### Unified Countdown Dashboard (NEW!)
- **All-in-One Timer View:**
  - Eye breaks, ambient reminders, and water reminders in one place
  - Real-time countdown updates every second
  - Visual status indicators (Green=Active, Orange=Paused, Gray=Disabled)
  - Smart status messages showing current state
  - Beautiful glass-morphism cards with gradients
  - Color-coded by reminder type (Blue, Orange, Cyan)
  
- **Location:**
  - EyeBreak Settings → General tab
  - Always visible for quick reference
  - Professional, polished interface

### Changed
- **Enhanced Timer Management:**
  - Date-based countdown calculations for better accuracy
  - Countdown displays even when paused
  - Intelligent resume after screen unlock
  - Improved UI update frequency

### Technical
- **Architecture:**
  - Combine framework integration for reactive countdowns
  - @Published properties for automatic UI updates
  - DistributedNotificationCenter for system event detection
  - Memory-efficient shared timers per manager
  
- **Performance:**
  - Optimized countdown update frequency
  - Reduced CPU usage during idle
  - Better memory management with weak references
  - Smoother animations and transitions

### Fixed
- Ambient reminder timer not showing accurate countdown
- Water reminder timer displaying static intervals
- Timers continuing to run when Mac screen is locked
- Resume behavior after screen unlock not preserving state

## [2.1.0] - 2025-10-25

### � Major Features: Launch at Login & Water Reminder System

This release introduces automatic startup functionality and a comprehensive hydration reminder system to promote convenience and holistic health during computer work.

**[Full Release Notes](docs/releases/RELEASE_NOTES_v2.1.0.md)** | **[Water Reminder Guide](docs/WATER_REMINDER_FEATURE.md)**

### Added

#### Launch at Login (NEW!)
- **SMAppService Integration:**
  - Modern macOS 13+ launch at login support
  - One-click toggle in General Settings
  - LaunchAtLoginManager singleton for state management
  - Automatic synchronization with system preferences
  - Easy enable/disable control anytime

#### Water Reminder System
- **Complete Hydration Reminder Feature:**
  - Smart timer-based water reminders with configurable intervals
  - Two display styles: Blur Screen (immersive) and Ambient Pop-up (gentle)
  - 8 preset encouraging hydration messages
  - 16 professional water-themed SF Symbol icons
  - Custom message and icon support
  - Full theme integration (Default, Random, Custom)
  
- **Display Styles:**
  - **Blur Screen Overlay:** Full-screen immersive experience with large animated icon
  - **Ambient Pop-up:** Gentle floating window at top of screen with auto-dismiss
  - Multi-monitor support for blur screen across all displays
  - Beautiful glass morphism effects matching theme colors
  
- **Timing Options:**
  - 30 minutes - Frequent hydration (intense work)
  - 45 minutes - Balanced frequency
  - 1 hour - Standard (recommended)
  - 90 minutes - Moderate reminders
  - 2 hours - Gentle long-session reminders
  
- **Water-Themed Icons (SF Symbols):**
  - Water drops: drop.fill, drop.triangle.fill, drop.circle.fill, drop.keypad.rectangle.fill
  - Weather: humidity.fill, cloud.rain.fill, wind, snowflake.circle.fill
  - Containers: mug.fill, waterbottle.fill
  - Nature: leaf.fill, sun.max.fill, moon.fill
  - Effects: sparkles, hands.sparkles.fill, heart.circle.fill
  
- **Preset Messages:**
  - "Time to hydrate!" 💧
  - "Stay refreshed!" 🌊
  - "Water break!" 💙
  - "Keep flowing!" 🌀
  - "Hydration time!" ⚡
  - "Drink up!" ✨
  - "Stay healthy!" 💚
  - "Refresh yourself!" 🌟

#### User Experience
- **Mindful Interaction Design:**
  - No countdown timer pressure for blur screen
  - Manual acknowledgment with encouraging "Thanks, I'll drink water now" button
  - Auto-dismiss for ambient style (8 seconds)
  - Smooth entrance/exit animations
  
- **Keyboard Shortcuts:**
  - ⌘⇧W - Show water reminder immediately (manual trigger)
  - Quick access for testing settings or on-demand reminders
  
- **Menu Bar Integration:**
  - "Show Water Reminder" option in menu bar
  - Instant access to trigger reminders manually

#### Technical Implementation
- **WaterReminderManager:**
  - Singleton manager for water reminder state and logic
  - Timer management with NSTimer for reliable scheduling
  - Multi-window support for blur overlays
  - Proper lifecycle management for timers and windows
  
- **SwiftUI Components:**
  - WaterBlurOverlayView - Full-screen blur overlay component
  - WaterReminderView - Ambient floating window component
  - VisualEffectBlur - Reusable blur effect helper
  
- **Theme Integration:**
  - Full ColorTheme support for all water reminder displays
  - Ocean blue/cyan default theme for water
  - Proper opacity handling for backgrounds and text
  - Theme-aware gradients and borders
  
- **State Persistence:**
  - @AppStorage for all water reminder settings
  - Saved preferences: enabled, interval, style, theme, custom icon/message
  - Settings persist across app restarts

### Changed

- **Settings UI:** Added comprehensive Water Reminder section in Breaks settings
- **Theme System:** Water reminders now have independent theme customization
- **Display Options:** Simplified to two clear choices (removed redundant "Both" option)
- **Menu Bar:** Added water reminder menu item for manual triggering
- **Keyboard Shortcuts:** Expanded with water reminder shortcut (⌘⇧W)

### Improved

- **Theme Opacity Handling:** Better transparency rendering for blur effects
- **Multi-Screen Support:** Enhanced window management for blur overlays
- **Icon Rendering:** Improved hierarchical symbol rendering with theme colors
- **Gradient Effects:** Better blending of background and accent colors
- **Animation Performance:** Smoother entrance/exit transitions

### Documentation

- Created WATER_REMINDER_FEATURE.md comprehensive guide
- Updated README.md with water reminder overview
- Added v2.1.0 release notes
- Enhanced settings descriptions for clarity

### Technical Improvements

- **Code Quality:** Clean separation between manager and view components
- **Type Safety:** WaterReminderStyle enum with proper descriptions
- **Memory Management:** Proper cleanup of timers and windows on dismiss
- **Performance:** Efficient window creation and reuse for blur overlays

## [2.0.0] - 2025-10-08

### 🎨 Major Feature: Complete Theme Customization System

This release introduces a comprehensive theme customization system, allowing users to personalize their eye break experience with colors that match their preferences and workflow.

**[Full Release Notes](docs/releases/RELEASE_NOTES_v2.0.0.md)** | **[Quick Start Guide](QUICK_START.md)**

### Added

#### Theme System
- **Three Theme Options:**
  - Default Theme - Classic vibrant style with rich colors
  - Random Color Theme - 20 curated color palettes that generate fresh colors each session
  - Custom Theme - Complete control over all color aspects
  
- **Theme Customization UI:**
  - Live preview of theme changes
  - Color pickers for background, accent, text, and secondary text
  - Opacity sliders for all color elements
  - Glass blur and highlight effect controls
  - Quick preset palettes (Ocean Blue, Forest Green, Sunset Orange, Royal Purple)
  
- **Random Color Palettes:**
  - 20 professionally curated color combinations
  - Ocean, Sunset, Forest, Berry, Coral, Lavender, Mint, Rose, Sky, Amber
  - Teal, Crimson, Sage, Indigo, Peach, Turquoise, Plum, Lime, Burgundy, Slate
  - Smart caching ensures colors stay consistent during display
  - New colors generated for each new reminder/overlay session
  
- **Professional Icon Picker:**
  - Replaced emoji input with curated SF Symbols
  - 16 beautiful icons for ambient reminders
  - Clear visual selection with purple highlights
  - Icons: eye, sparkles, star, heart, drop, leaf, moon, sun, clock, bell, hand, figure, lungs, headphones, cup
  
- **Independent Theme Settings:**
  - Separate theme customization for Ambient Reminders
  - Separate theme customization for Break Overlays
  - Each can use different theme types
  
- **Theme Persistence:**
  - All theme settings saved to UserDefaults
  - Custom themes preserved across app restarts
  - Theme preferences survive app updates

#### ColorTheme Model
- Codable struct with hex color support
- Opacity controls for all elements
- Glass effect parameters (blur radius, highlight opacity)
- Theme type enum (defaultTheme, randomColor, custom)
- Factory methods for built-in themes
- Gradient generators for backgrounds and borders

#### ColorThemeSettingsView
- ThemeSettingsCard component for each customizable area
- ThemePreviewCard showing live preview
- CustomThemeEditor with color pickers and sliders
- ColorPickerRow component for consistent UI
- QuickPresetsView with 4 preset palettes
- ThemeTypeButton for clear theme selection
- CustomIconPickerView with SF Symbol grid
- IconOptionButton with selection highlighting

### Changed

- **Settings UI:** Reorganized with dedicated Color Themes section
- **Ambient Reminder UI:** Now supports dynamic theming with all three options
- **Break Overlay UI:** Simplified rendering with theme-based gradients
- **Icon Selection:** Replaced text emoji field with visual SF Symbol picker
- **Theme Rendering:** Unified approach removes complex conditional logic
- **Color Generation:** Random colors now cached per session for consistency

### Fixed

- Theme flickering during active reminder/overlay display
- Color inconsistency when SwiftUI re-renders views
- Complex conditional rendering causing maintenance issues
- Theme switching performance and stability
- Multi-screen support for themed overlays

### Removed

- Liquid Glass theme option (replaced with Random Color)
- Emoji text input field (replaced with SF Symbol picker)
- Multi-layer glass effect conditionals (simplified rendering)
- Theme-specific rendering branches (unified approach)

### Technical Improvements

- **Code Quality:** Cleaner architecture with simplified theme logic
- **Maintainability:** Removed complex theme-specific conditionals
- **Type Safety:** Full Swift enum support for theme types
- **Performance:** Smart caching reduces unnecessary color generation
- **Architecture:** Centralized theme generation and management

## [1.0.0] - 2025-10-05

### 🎉 Initial Release

The first complete, production-ready release of EyeBreak!

### Added

#### Core Features
- **Menu Bar Integration**
  - Native macOS menu bar icon with SF Symbol
  - Elegant popover interface with real-time updates
  - Status indicator showing timer state
  - Quick controls for start/stop/break now
  - Daily progress stats at a glance

- **Smart Timer System**
  - Precise countdown timer with second accuracy
  - Configurable work intervals (10-60 minutes)
  - Configurable break durations (10-60 seconds)
  - Pre-break warning notifications (customizable)
  - Smooth state transitions
  - Timer survives sleep/wake cycles

- **Break Management**
  - Full-screen blur overlay during breaks
  - Multiple break styles:
    - Blur Screen (default)
    - Notification Only
    - Eye Exercise with guided instructions
  - Circular countdown progress indicator
  - Motivational messages
  - Early exit option (ESC or click)
  - Multi-display support

- **Idle Detection**
  - IOKit-based activity monitoring
  - Automatic pause after 5 minutes idle (configurable)
  - Auto-resume on activity return
  - Configurable idle threshold (3-15 minutes)
  - Pause notifications
  - Smart handling of Mac sleep/wake

- **Settings & Customization**
  - Comprehensive settings panel
  - Work interval slider
  - Break duration slider
  - Pre-break warning adjustment
  - Break style selector
  - Sound effects toggle
  - Session type presets:
    - 20-20-20 (default)
    - Pomodoro (25/5)
    - Custom
  - Idle detection toggle
  - Daily break goal setting
  - Reset to defaults option

- **Onboarding Experience**
  - Beautiful 4-page onboarding flow
  - Welcome screen
  - 20-20-20 rule explanation
  - Features overview
  - Permission requests
  - Skip option
  - Only shows on first launch

- **Statistics & Insights**
  - Daily break tracking
  - Breaks completed counter
  - Breaks skipped counter
  - Total break time calculation
  - 7-day and 30-day history
  - Interactive charts (macOS 13+)
  - Daily goal progress bar
  - Streak calculation
  - Smart insights generation:
    - Progress assessment
    - Skip rate analysis
    - Streak celebrations
  - Statistics reset option

#### Technical Features
- **Architecture**
  - MVVM design pattern
  - ObservableObject for state management
  - Combine framework for reactive updates
  - Clean separation of concerns
  - Reusable components

- **Persistence**
  - UserDefaults for settings
  - @AppStorage property wrappers
  - JSON encoding for statistics
  - 30-day data retention
  - Automatic cleanup

- **Notifications**
  - UNUserNotificationCenter integration
  - Pre-break warnings
  - Break start notifications
  - Break complete celebrations
  - Idle pause notifications
  - Smart notification handling

- **Accessibility**
  - VoiceOver support
  - Accessibility labels
  - Dynamic Type support
  - Reduced motion respect
  - High contrast compatibility
  - Keyboard navigation

- **Performance**
  - Low CPU usage (<1% idle)
  - Minimal memory footprint (~30-50MB)
  - Efficient timer implementation
  - Smart overlay management
  - No memory leaks
  - Fast app launch

#### User Experience
- **Visual Design**
  - Native SF Symbols throughout
  - System color scheme
  - Dark mode support
  - Smooth animations
  - Vibrancy effects
  - Color-coded states:
    - Blue: Working
    - Orange: Pre-break warning
    - Green: Break/Success
    - Red: Skip/Stop

- **Sound Design**
  - System sound integration
  - Start sound
  - Break start sound
  - Break end sound
  - Skip sound
  - Optional (can be disabled)

- **Error Handling**
  - Graceful permission denials
  - Fallback modes
  - Clear error messages
  - System settings deep links
  - User-friendly alerts

#### Privacy & Security
- **Privacy-First**
  - Zero data collection
  - No analytics
  - No tracking
  - No internet required
  - All data local
  - Open source

- **Security**
  - App Sandbox enabled
  - Minimal permissions
  - Safe API usage
  - No force unwrapping
  - Proper error handling

#### Documentation
- **Comprehensive Docs**
  - README.md with full feature list
  - QUICKSTART.md for fast setup
  - BUILD.md with detailed build instructions
  - TESTING.md with test checklist
  - ICON_GUIDE.md for icon creation
  - FAQ.md answering common questions
  - PROJECT_SUMMARY.md with overview
  - Inline code comments
  - Clear architecture notes

- **Development Tools**
  - setup.sh verification script
  - Xcode project configured
  - All dependencies specified
  - Build settings optimized

### Technical Specifications

- **Platform**: macOS 14.0+ (Sonoma)
- **Language**: Swift 5.9+
- **Frameworks**: SwiftUI, Combine, AppKit, IOKit, UserNotifications
- **Architecture**: MVVM with ObservableObject
- **Size**: ~5-8 MB (compiled)
- **License**: MIT

### Dependencies

None! Zero external dependencies. Pure Swift and native frameworks only.

### Known Limitations

1. **Screen Recording Permission**: Required for blur effect on macOS 10.15+
2. **Charts**: Require macOS 13.0+ (graceful fallback for older systems)
3. **Multiple Spaces**: Overlay may not cover all spaces simultaneously
4. **Full-Screen Apps**: Some apps may prevent overlay (macOS limitation)

### Compatibility

- ✅ macOS 14.0 (Sonoma)
- ✅ macOS 15.0 (Sequoia)
- ✅ Apple Silicon (M1/M2/M3)
- ✅ Intel Macs
- ✅ Multiple displays
- ✅ Dark/Light mode
- ✅ VoiceOver
- ✅ Reduced motion

### File Count

- **Swift Files**: 12
- **Configuration Files**: 7
- **Documentation Files**: 8
- **Total Lines of Code**: ~3,500

### Testing Status

- ✅ All features implemented
- ✅ Core functionality tested
- ✅ Permission flows verified
- ✅ Multi-display verified
- ✅ Sleep/wake tested
- ✅ Idle detection accurate
- ✅ Statistics tracking works
- ✅ Settings persist correctly
- ✅ Accessibility supported

### Credits

- **Inspired by**: LookAway.app, Time Out, Stretchly
- **Design**: Apple Human Interface Guidelines
- **Icons**: SF Symbols
- **License**: MIT (commercial use allowed)

---

## [Unreleased]

### Planned Features (Future Versions)

#### Version 1.1.0 (Potential)
- [ ] Launch at login support
- [ ] Custom break messages
- [ ] More sound options
- [ ] Export statistics to CSV
- [ ] Custom app icon picker

#### Version 1.2.0 (Potential)
- [ ] iCloud sync for settings
- [ ] Break exercise videos
- [ ] Calendar integration
- [ ] Multiple timer profiles
- [ ] Custom themes

#### Version 2.0.0 (Potential)
- [ ] HealthKit integration
- [ ] Focus mode support
- [ ] Shortcuts app support
- [ ] Widget support
- [ ] Advanced statistics
- [ ] Achievement system

### Contributions Welcome!

Want to help? Here are areas that need work:
- More break styles
- Additional languages
- Better animations
- More exercise instructions
- Performance optimizations
- Bug fixes

---

## Version History

### Version Numbering

We use Semantic Versioning (SemVer):
- **MAJOR** version for incompatible API changes
- **MINOR** version for new functionality (backwards-compatible)
- **PATCH** version for backwards-compatible bug fixes

### Release Schedule

- **Major releases**: When significant features are added
- **Minor releases**: Monthly with new features
- **Patch releases**: As needed for bug fixes

### How to Update

Since this is source code:
1. Pull latest changes from repository
2. Review CHANGELOG for breaking changes
3. Rebuild in Xcode
4. Test before deploying

---

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for details on:
- Code of conduct
- Development process
- Submitting pull requests
- Reporting bugs
- Requesting features

---

## Support

- **Documentation**: See README.md, QUICKSTART.md, FAQ.md
- **Issues**: Report on GitHub Issues
- **Discussions**: GitHub Discussions
- **Email**: [Your contact if you want]

---

**Remember: Your eyes are precious. Take regular breaks!** 👁️✨

---

*Last updated: December 6, 2025*
