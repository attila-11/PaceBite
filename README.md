# PaceBite

PaceBite is a mindful-eating smartwatch app for HarmonyOS wearables. It uses wrist IMU data to detect hand-to-mouth gestures during a meal and gently nudges the user when bites happen too close together.

The app is designed for Huawei Watch 5-class circular screens and HarmonyOS Stage Model projects written in ArkTS and ArkUI.

## Why it exists

Fast eating can outpace the body's natural satiety signals. PaceBite watches the rhythm of a meal and encourages longer intervals between bites without showing countdowns or turning dinner into a stopwatch.

This is a wellness experiment, not a medical device or clinical nutrition tool.

## Features

- Wrist-based bite detection using accelerometer and gyroscope samples.
- Gyroscope-first gesture recognition with EWMA smoothing for low-jitter rotational motion.
- Bite-cycle state machine that looks for lift, pause-at-mouth, and return phases.
- Separate pacing behavior for solid food and soup/liquids.
- Two-strike forgiveness buffer: one isolated fast action is forgiven, two consecutive fast bites trigger a warning.
- Soft recovery from warnings once the personalized pacing interval has elapsed.
- Short haptic double-tap warning for confirmed rapid eating.
- Rolling meal median blended into stored per-category baselines.
- Circular-watch UI tuned for small wearable screens.

## Pacing Model

PaceBite keeps separate baselines for:

- Solid foods: 12 second default baseline with a 4 second hard minimum.
- Soup/liquids: 2.5 second default baseline with a 1.5 second hard minimum.

At the end of a meal, the app calculates the median interval from that meal and blends it into the long-term baseline. Baselines are stored locally with HarmonyOS Preferences.

## Architecture

- `entry/src/main/ets/service/SensorManager.ets` samples accelerometer and gyroscope data at 25 Hz.
- `entry/src/main/ets/service/DetectionEngine.ets` converts IMU samples into bite events.
- `entry/src/main/ets/service/PaceEngine.ets` classifies bite timing and manages the two-strike rule.
- `entry/src/main/ets/service/PersistenceService.ets` stores learned baselines.
- `entry/src/main/ets/service/HapticService.ets` handles vibration warnings.
- `entry/src/main/ets/controller/SessionController.ets` coordinates meal sessions.
- `entry/src/main/ets/pages/Index.ets` provides the watch UI.

## Requirements

- DevEco Studio with HarmonyOS SDK 6.0.2 or compatible installed.
- HarmonyOS 5.0.0+ compatible wearable target.
- A device or simulator profile with accelerometer, gyroscope, and vibration support.

## Build

Open the project in DevEco Studio and let it sync dependencies, or build from the project root with the DevEco/Hvigor toolchain:

```powershell
hvigor assembleHap --no-daemon
```

The repository intentionally does not include local signing certificates or passwords. Configure your own signing profile in DevEco Studio before installing signed builds on a device.

## Permissions

PaceBite requests:

- `ohos.permission.ACCELEROMETER`
- `ohos.permission.GYROSCOPE`
- `ohos.permission.VIBRATE`
- `ohos.permission.KEEP_BACKGROUND_RUNNING`

Sensor data is processed locally for gesture detection and baseline adaptation.

## License

MIT
