# react-native-a11y-state-patch

Fixes delayed `accessibilityState` announcements in iOS VoiceOver for React Native checkboxes, toggles, and radio buttons.

This is a native-only patch for [React Native issue #35774](https://github.com/facebook/react-native/issues/35774). It requires no JavaScript changes and installs automatically at app startup.

---

## The problem

When VoiceOver activates an element, it immediately reads its `accessibilityState`. React Native has not yet updated the native state at that point — it is still on its way from the JavaScript thread. As a result, VoiceOver announces the old, stale value.

A checkbox says "unchecked" right after being checked. For VoiceOver users, this is effectively a broken control.

---

## How it works

The patch intercepts the VoiceOver activation callback at the native level. At that moment, it predicts what the next state will be and stores it directly on the view. When VoiceOver immediately reads the accessibility value, it gets the predicted state. Once React delivers the real props update, the view reverts to the real state automatically.

No imports. No wrappers. No configuration.

---

## Installation

```sh
npm install react-native-a11y-state-patch
```

Then run `pod install` inside your `ios/` directory. 

---

## Usage

None required. Install the package and it works for all `RCTView`-based elements on both Old Architecture and New Architecture.

If you want to verify it is active, enable VoiceOver and activate any checkbox or toggle. It should announce the correct next state immediately on tap.

---

## Predicted state transitions

The patch covers the standard checked/unchecked toggle lifecycle:

| Current state | Predicted state after tap |
|---|---|
| `unchecked` | `checked` |
| `checked` | `unchecked` |
| `mixed` | `checked` |
| radio button (any) | `checked` (radio buttons can only be selected, never deselected) |

This covers the vast majority of checkbox, toggle, and radio button use cases with zero configuration.

---

## Limitations

**Custom `accessibilityValue` text is not supported.** If your element announces something like `"Volume, 60 percent"`, the patch cannot infer what the next value should be. For sliders, adjustable roles, or any element with non-trivial state transitions, use [react-native-a11y-nitro](https://github.com/ArturKalach/react-native-a11y-nitro) instead — it lets you define the transition logic in JavaScript via a synchronous JSI callback.

**Predictions can be wrong.** If a state transition depends on a network response or can fail, the announced value may not match what actually happens. The stale prediction clears when real props arrive, but by then the announcement has already been made.

---

## Contributing

- [Development workflow](CONTRIBUTING.md#development-workflow)
- [Sending a pull request](CONTRIBUTING.md#sending-a-pull-request)
- [Code of conduct](CODE_OF_CONDUCT.md)

## License

MIT