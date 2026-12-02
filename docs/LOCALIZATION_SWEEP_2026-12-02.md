# English / Arabic localization sweep — 2026-12-02

## Scope checked

- Customer iOS app, Admin, Watch app, Watch widgets, Widgets, and App Clip.
- SwiftUI customer-facing literals, localization catalogs, Arabic layout direction, privacy strings, and app-shortcut strings.
- Existing project documentation was treated as context, not as proof that all current UI is localized.

## Changes made

- Watch customer controls that were still English-only now use the existing `watchText` English/Arabic path, including espresso, milk steaming, navigation, steppers, and action labels.
- App Clip chrome and xBloom recipe guidance now switch between English and Arabic and apply right-to-left layout for Arabic.
- App Clip release build passes with signing disabled using the iOS simulator SDK.

## Remaining gaps found

- Main customer app: 221 exact customer-facing string literals were not present in `ar.lproj/Localizable.strings`; some are previews or dynamic strings, but the list includes real Home, Concierge, Brewing, Discovery, Loyalty, Account, and xBloom screens.
- `Talla Admin/Localizable.xcstrings`: 136 keys have no Arabic localization, plus 4 empty Arabic values.
- `Talla Widgets/Localizable.xcstrings`: 6 keys have no Arabic localization, plus 1 empty Arabic value.
- `Talla Watch Widgets/Localizable.xcstrings`: 3 keys have no Arabic localization, plus 1 empty Arabic value.
- `Talla Speciality/AppShortcuts.xcstrings`: 9 shortcuts have no Arabic localization.
- The App Clip still displays product passport data and some xBloom values supplied as English-only content; app chrome is localized.

## Verification

```text
xcodebuild -scheme "Talla Clip" -configuration Release \
  -sdk iphonesimulator -destination "generic/platform=iOS Simulator" \
  -derivedDataPath /private/tmp/TallaDerivedDataRelease3 \
  CODE_SIGNING_ALLOWED=NO build

BUILD SUCCEEDED
```

`git diff --check` is clean. Existing unrelated working-tree changes were preserved.
