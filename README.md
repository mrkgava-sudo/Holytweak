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

GitHub Actions uses Ubuntu 24.04, Theos, and an iOS Clang toolchain to produce an **unsigned ARM64 Mach-O dylib**. The build validates the Mach-O file type and architecture before uploading the `HolyTweak-dylib-unsigned` artifact.

Debug-symbol generation and stripping are disabled in the Linux build because they are not required for the injector-ready artifact and can fail with Linux-hosted Mach-O toolchains.

## Loading and signing

The dylib is not a standalone iOS app. It must be added to a compatible host app by an injection/sideloading workflow, and the resulting app bundle must be signed consistently. A successful CI build proves compilation and Mach-O architecture only; it does not prove that a particular app will load the library or that its UI is compatible.

Third-party dylib injection is not a normal supported iOS app-bundle distribution model. Test only with an app you own or are authorized to modify, and keep an unmodified copy available.

## Known limitations

- Auto Layout and app-specific view hierarchies can still reposition or constrain views during animation.
- Custom-rendered interfaces, SwiftUI hosting views, and apps that frequently rebuild their view trees may not behave as expected.
- The effect is intentionally limited to leaf views; complex cards and composite controls are not moved as a single unit.
- Runtime compatibility must be tested separately on the target app and iOS version.

## Project status

The source and CI pipeline are experimental. The current workflow is intended to produce a validated unsigned ARM64 dylib; on-device behavior has not yet been verified.
