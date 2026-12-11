<img src="assets/icon.svg" width="64" height="64" alt="">

# LockDroidHaptics

**English** · [Italiano](README.it.md)

A rootless jailbreak tweak that adds Android-style haptic feedback to [LockDroid](https://github.com/julioverne/LockDroid), the pattern lock screen for iOS. Each time LockDroid accepts a new node of the grid, the Taptic Engine plays one short, light tap.

It is a separate package: it does not modify LockDroid, and you can install or remove it on its own.

## Compatibility

| | Tested with |
| --- | --- |
| Device | iPhone 11 (`iPhone12,1`, A13, arm64e) |
| iOS | 18.5 (`22F76`) |
| Jailbreak | Dopamine 3, rootless, ElleKit |
| LockDroid | `com.julioverne.lockdroid` 0.0~beta8, rootless port from the [Alias20 repo](https://alias20.gitlab.io/apt/) |

Other rootless setups that run the same LockDroid build should work, but haven't been tested. If a future LockDroid version changes the hooked method, the tweak stays inactive instead of crashing (see [How it works](#how-it-works)).

## Install

1. Make sure LockDroid works and that you can unlock with your normal passcode.
2. Download `it.dpakkia.lockdroidhaptics_0.1.0_iphoneos-arm64.deb` from [Releases](https://github.com/dpakkia/lockdroidhaptics/releases).
3. Install it with one of these:
   - **Sileo**: open the `.deb` with Sileo from the Files app, queue it and confirm.
   - **Filza**: open the `.deb` and tap **Install**.
   - **APT**, from a root shell on the device:
     ```sh
     apt install ./it.dpakkia.lockdroidhaptics_0.1.0_iphoneos-arm64.deb
     ```
4. Respring (Sileo's **Restart SpringBoard** button, or a userspace reboot from Dopamine).

The package depends on `com.julioverne.lockdroid` (>= 0.0~beta8) and `mobilesubstrate`, which ElleKit provides on Dopamine.

## Uninstall

Remove **LockDroidHaptics** in Sileo, or run `apt remove it.dpakkia.lockdroidhaptics`, then respring. LockDroid keeps working as before.

## How it works

LockDroid's `LockDroidSwipeLockView` has a method `-(BOOL)addSelectedNode:(id)node`. It returns `YES` when it adds a node to the pattern and `NO` when the node is already part of it. This is true in the [original source](https://github.com/julioverne/LockDroid/blob/master/lockdroidhook/LockDroidSwipeLockView/LockDroidSwipeLockView.m) and was checked in the binary of the rootless port (`0.0~beta8`, both slices): the method has the type encoding `B24@0:8@16` and the duplicate check runs before the insert and decides the return value.

The tweak hooks that one method:

1. It calls the original implementation once and returns its result unchanged.
2. If the result is `YES` and the call is on the main thread, it calls `selectionChanged` on a reused `UISelectionFeedbackGenerator`, then `prepare` so the next tap fires with less latency.

That gives exactly one tap per new node, no tap while the finger rests on a node or crosses a node already selected, and no continuous vibration. Grid size doesn't matter, because LockDroid decides what counts as a new node.

**Load order.** The tweak can load before LockDroid inside SpringBoard. The constructor defers the lookup to the main queue. If the class isn't there yet, it registers `objc_addLoadImageFunc` and retries on the main queue as new images load, until it finds the class. If the class is missing or the method signature differs, no hook is installed and the tweak does nothing.

Injection is limited to SpringBoard (`com.apple.springboard`) by the filter plist.

## Privacy and security

The tweak runs on the lock screen, so it is deliberately narrow:

- It never inspects the node argument. It only reads the boolean result.
- It does not read, store or log the passcode, the pattern, node coordinates or their order.
- It does not change what LockDroid returns or how unlocking works, and it doesn't touch Face ID or the native passcode.
- No network access, no preferences, no files written, no daemons.

The package contains only `LockDroidHaptics.dylib` (arm64 and arm64e) and its filter plist, under `/var/jb/Library/MobileSubstrate/DynamicLibraries/`.

## Build from source

You need macOS with Xcode and an iOS SDK, [Theos](https://theos.dev/docs/installation-macos) (with submodules), `ldid` and `xz`. Theos is expected at `~/theos`; set `THEOS` if it lives elsewhere. On macOS use GNU Make from Homebrew (`gmake`).

```sh
gmake clean
gmake package FINALPACKAGE=1
```

The package is written to `packages/it.dpakkia.lockdroidhaptics_0.1.0_iphoneos-arm64.deb`. Build settings: rootless scheme, `arm64` and `arm64e`, iOS 15.0 deployment target.

If the build complains about missing vendor headers or libraries, update Theos's submodules: `git -C "$THEOS" submodule update --init --recursive`.

## Testing

Before installing, try unlocking with LockDroid, the native passcode and Face ID so you have a reference. After installing and respringing, lock the device and keep your face out of Face ID's view so LockDroid stays on screen.

| Check | Expected | Status |
| --- | --- | --- |
| Install, respring | SpringBoard restarts normally | Verified |
| First node, then following nodes | One short tap per new node | Verified |
| Finger resting on a node, crossing a selected node | No extra tap | |
| Slow and fast patterns | Taps follow accepted nodes, no lag, no continuous vibration | |
| 3×3, 4×4 and 5×5 grids | Same behaviour on each size | |
| Correct and wrong pattern | Unlock and rejection unchanged | |
| Native passcode and Face ID | Unchanged | |
| Userspace reboot with Tweak Injection on | LockDroid and taps come back | |
| Uninstall and respring | Taps gone, LockDroid and unlock unchanged | |

"Verified" means tested on the device listed in [Compatibility](#compatibility). The other rows are the remaining checklist for 0.1.0.

## Troubleshooting and recovery

- **The grid works but there's no tap.** Check the install finished, Tweak Injection is on in Dopamine, and you resprung. Check that other system haptics work (Settings › Sounds & Haptics › System Haptics). Check the LockDroid version in Sileo: if a new version changed the method, the tweak stays inactive.
- **SpringBoard crashes or enters Safe Mode.** Open Sileo, remove `it.dpakkia.lockdroidhaptics` and restart SpringBoard. If crashes prevent that, turn off **Tweak Injection** in Dopamine's settings, do a userspace reboot if asked, remove the package, then turn injection back on.
- **The UI is unreachable.** Force restart the iPhone (Volume Up, Volume Down, then hold the side button until the Apple logo appears). The device boots without the jailbreak. Unlock with the passcode, re-jailbreak with Dopamine with Tweak Injection off, remove LockDroidHaptics in Sileo, then turn injection back on.

## Limitations

- Only tested on one device and iOS version (see [Compatibility](#compatibility)).
- Tied to LockDroid's private method `addSelectedNode:` and its current signature. A LockDroid update that changes it disables the tweak until it is updated.
- Like Android's "vibrate on touch", the taps let someone holding the phone count the nodes and feel the rhythm of your pattern. They don't reveal which nodes.
- After a pause, the first tap may come from a "cold" feedback generator and feel slightly later than the rest.
- No settings yet: different feedback for correct and wrong patterns, per-feedback toggles and intensity are planned.

## Credits and license

- [LockDroid](https://github.com/julioverne/LockDroid) by julioverne. The rootless port is distributed by [Alias20](https://alias20.gitlab.io/apt/).
- LockDroidHaptics is an independent project, not affiliated with either. It contains no LockDroid code: it only hooks LockDroid's method at runtime, and you need to install LockDroid from its own source.
- LockDroidHaptics is released under the [MIT License](LICENSE). The license covers this project's code only.
