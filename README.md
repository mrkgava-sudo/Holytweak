# HolyTweak

A jailbreak-injected iOS tweak that turns an app's UIKit interface into a playful 2D physics scene.

## Concept
- UIKit views fall under gravity and collide with one another.
- Core Motion updates the gravity direction as the device tilts.
- The effect is scoped to the target app, not SpringBoard.

## Build
This is a Theos tweak project. Build on a macOS runner with Theos installed:

```sh
make package
```

Set the target app's bundle identifier in `HolyTweak.plist` before packaging. The initial implementation is a prototype: UIKit layouts and custom app views vary, so compatibility must be tested app by app.

## Safety / compatibility
The tweak only changes the presentation of views inside the selected app. It does not modify app data, network behavior, authentication, or the operating system UI. Disable it for apps where moving controls could interfere with important tasks.

## Current status
Initial source scaffold. No release build has been validated yet.
