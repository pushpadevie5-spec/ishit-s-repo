# ChargingGlow

ChargingGlow adds a subtle, animated battery ring and charge percentage to the
iOS 12 lock screen. The ring appears while charging and changes to a steady
green indicator when the battery is full. It is implemented as a SpringBoard
MobileSubstrate tweak and does not add a preference pane.

## Compatibility

- Target: iOS 12, arm64, rootful jailbreaks
- Hook: `SBLockScreenViewController` in SpringBoard
- The iOS lock-screen controller is private and can vary between jailbreaks.
  This source has not yet been built against an iOS 12 SDK or tested on-device.

## Build

With Theos configured, run `make package` from this directory. The resulting
package is a legacy rootful package and is intentionally not part of the
repository's published iOS 15+ rootless package index.
