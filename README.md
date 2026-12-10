# HolyTweak

A plain iOS dynamic library intended for injection into one selected app on a **non-jailbroken** device.

## What it does
- Applies a prototype 2D physics effect to eligible UIKit views inside the host app.
- Uses UIKit Dynamics for falling and collisions.
- Uses Core Motion to steer gravity as the phone tilts.
- Does not target SpringBoard and does not depend on CydiaSubstrate, Substitute, or ElleKit.

## Build
GitHub Actions builds `HolyTweak.dylib` with Theos on a macOS runner. Download it from the successful workflow run's Artifacts section.

The dylib must be injected into the target app's IPA and the resulting app bundle must be signed together by the sideloading/injection tool. iOS validates code signatures for bundled native code; an unsigned or mismatched library will not load. Apple documents iOS app frameworks under the app's `Frameworks` directory, while third-party standalone dylibs are not a normal supported app-bundle format.

## Important limitations
This is an experimental UIKit-wide visual effect. Some apps use custom rendering or complex Auto Layout constraints, so view movement can be incomplete or interfere with controls. Test only in a non-critical app. A successful compile does not prove runtime compatibility.

## Status
Plain-dylib conversion in progress; the first successful CI build and on-device test are still required.
