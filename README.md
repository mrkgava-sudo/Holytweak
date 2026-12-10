# HolyTweak

HolyTweak is an experimental Objective-C iOS dynamic library intended to be loaded inside one selected host app on a non-jailbroken device.

## What it does

- Applies a prototype 2D physics effect to eligible leaf views in the host app's UIKit view controllers.
- Uses UIKit Dynamics for gravity, collisions, friction, and rotation.
- Uses Core Motion to steer gravity as the device tilts.
- Leaves common interactive controls, text inputs, scroll views, navigation bars, and tab bars out of the physics simulation.
- Pauses motion updates when a view controller disappears and resumes them when it appears again.
- Does not target SpringBoard and does not depend on CydiaSubstrate, Substitute, or ElleKit.

## Build

GitHub Actions uses Ubuntu 24.04, Theos, and an iOS Clang toolchain to produce an **unsigned ARM64 Mach-O dylib**. The workflow validates the Mach-O header and packages the raw dylib plus an install note into `HolyTweak-LiveContainer.zip` (artifact: `HolyTweak-LiveContainer`).

Debug-symbol generation and stripping are disabled in the Linux build because they are not required for the injector-ready artifact and can fail with Linux-hosted Mach-O toolchains.

## LiveContainer

LiveContainer supports loading `.dylib` tweaks into guest apps through TweakLoader. This project has no dependency on a jailbreak-only substrate path; it uses UIKit and CoreMotion directly. The CI artifact includes both `HolyTweak.dylib` and `HolyTweak-LiveContainer.zip`.

1. Extract `HolyTweak-LiveContainer.zip` in the Files app.
2. In LiveContainer, open the Tweaks tab and import `HolyTweak.dylib`.
3. Create or select a tweak folder for the guest app.
4. Open that guest app's Settings and select the folder under **Tweak Folder**.
5. Ensure tweak loading is enabled, then relaunch the guest app. Use the Tweaks tab's Sign action if LiveContainer reports a signature issue.

Use an app-specific folder first rather than enabling the tweak globally. The library is intended for guest apps launched inside LiveContainer, not for modifying LiveContainer's own interface.

## Loading and signing

The dylib is not a standalone iOS app. It must be added to a compatible guest app through LiveContainer's tweak manager or another authorized injection workflow, and signed by the loader. A successful CI build proves compilation and Mach-O architecture only; it does not prove that a particular app will load the library or that its UI is compatible.

Third-party dylib injection is not a normal supported iOS app-bundle distribution model. Test only with an app you own or are authorized to modify, and keep an unmodified copy available.

## Known limitations

- Auto Layout and app-specific view hierarchies can still reposition or constrain views during animation.
- Custom-rendered interfaces, SwiftUI hosting views, and apps that frequently rebuild their view trees may not behave as expected.
- The effect is intentionally limited to leaf views; complex cards and composite controls are not moved as a single unit.
- Runtime compatibility must be tested separately on the target app and iOS version.

## Project status

The source and CI pipeline are experimental. The current workflow is intended to produce a validated unsigned ARM64 dylib; on-device behavior has not yet been verified.
