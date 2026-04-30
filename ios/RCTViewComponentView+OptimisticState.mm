//
//  RCTViewComponentView+OptimisticState.mm  ← rename .m to .mm (C++ headers require it)
//

#ifdef RCT_NEW_ARCH_ENABLED
#import <Foundation/Foundation.h>
#import "React/RCTViewComponentView.h"
#import <objc/runtime.h>
#import "A11ySPSwizzleInstanceMethod.h"
#import <react/renderer/components/view/ViewProps.h>
#import <React/RCTConversions.h>
#import <React/RCTLocalizedString.h>
#import <react/renderer/components/view/accessibilityPropsConversions.h>

using namespace facebook::react;

// MARK: - Category

@interface RCTViewComponentView (A11ySPOptimisticState)
@property (nonatomic, assign) BOOL a11ySP_optimisticEnabled;
@end

@implementation RCTViewComponentView (A11ySPOptimisticState)

static char kA11ySPOptimisticEnabledKey;

- (void)setA11ySP_optimisticEnabled:(BOOL)value {
    objc_setAssociatedObject(self, &kA11ySPOptimisticEnabledKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)a11ySP_optimisticEnabled {
    NSNumber *value = objc_getAssociatedObject(self, &kA11ySPOptimisticEnabledKey);
    return value ? [value boolValue] : NO;
}

// MARK: - Swizzle install

#ifdef RCT_DYNAMIC_FRAMEWORKS

__attribute__((constructor))
static void InstallA11ySPSwizzles(void) {
    Class cls = objc_getClass("RCTViewComponentView");
    if (!cls) return;

    A11ySPSwizzleInstanceMethod(cls, @selector(accessibilityValue),    @selector(a11ySP_accessibilityValue));
    A11ySPSwizzleInstanceMethod(cls, @selector(accessibilityActivate), @selector(a11ySP_accessibilityActivate));
    A11ySPSwizzleInstanceMethod(cls, @selector(updateProps:oldProps:), @selector(a11ySP_updateProps:oldProps:));
}

#else 

+ (void)load {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Class cls = [self class];
        A11ySPSwizzleInstanceMethod(cls, @selector(accessibilityValue),    @selector(a11ySP_accessibilityValue));
        A11ySPSwizzleInstanceMethod(cls, @selector(accessibilityActivate), @selector(a11ySP_accessibilityActivate));
        A11ySPSwizzleInstanceMethod(cls, @selector(updateProps:oldProps:), @selector(a11ySP_updateProps:oldProps:));
    });
}

#endif

// MARK: - Swizzled methods

- (void)a11ySP_updateProps:(const Props::Shared &)props oldProps:(const Props::Shared &)oldProps {
    [self a11ySP_updateProps:props oldProps:oldProps]; // calls original
    // React delivered new props — real state has arrived, end optimistic period.
    [self setA11ySP_optimisticEnabled:NO];
}

- (BOOL)a11ySP_accessibilityActivate {
    // User tapped — begin optimistic period before React processes the event.
    [self setA11ySP_optimisticEnabled:YES];
    return [self a11ySP_accessibilityActivate]; // calls original
}

// Builds the accessibility value that reflects what the state WILL be
// after the user's action resolves (i.e. the flipped/next state).
- (NSString *)a11ySP_flippedAccessibilityValue {
    const auto &props = static_cast<const ViewProps &>(*_props);
    auto state = props.accessibilityState.value_or(AccessibilityState{});

    NSString *roleString = (props.role != Role::None)
        ? [NSString stringWithUTF8String:toString(props.role).c_str()]
        : [NSString stringWithUTF8String:props.accessibilityRole.c_str()];

    BOOL isRadio = [roleString isEqualToString:@"radio"];

    // Predict the post-tap checked state.
    // Radio buttons can only be selected, never deselected — leave Checked unchanged.
    // Mixed resolves to Checked on tap (standard checkbox behavior).
    if (state.checked == AccessibilityState::Checked && !isRadio) {
        state.checked = AccessibilityState::Unchecked;
    } else if (state.checked == AccessibilityState::Unchecked) {
        state.checked = AccessibilityState::Checked;
    } else if (state.checked == AccessibilityState::Mixed) {
        state.checked = AccessibilityState::Checked;
    }

    // Switch uses a numeric string convention ("0"/"1") rather than text labels.
    if ((self.accessibilityTraits & AccessibilityTraitSwitch) == AccessibilityTraitSwitch) {
        if (state.checked == AccessibilityState::Checked)   return @"1";
        if (state.checked == AccessibilityState::Unchecked) return @"0";
    }

    NSMutableArray *valueComponents = [NSMutableArray new];

    if ([roleString isEqualToString:@"checkbox"]) {
        [valueComponents addObject:RCTLocalizedString("checkbox", "checkable interactive control")];
    }
    if (isRadio) {
        [valueComponents addObject:RCTLocalizedString(
            "radio button",
            "a checkable input that when associated with other radio buttons, only one of which can be checked at a time")];
    }

    if (state.checked == AccessibilityState::Checked) {
        [valueComponents addObject:RCTLocalizedString("checked", "a checkbox, radio button, or other widget which is checked")];
    } else if (state.checked == AccessibilityState::Unchecked) {
        [valueComponents addObject:RCTLocalizedString("unchecked", "a checkbox, radio button, or other widget which is unchecked")];
    } else if (state.checked == AccessibilityState::Mixed) {
        [valueComponents addObject:RCTLocalizedString("mixed", "a checkbox, radio button, or other widget which is both checked and unchecked")];
    }

    if (state.expanded.value_or(false)) {
        [valueComponents addObject:RCTLocalizedString("expanded", "a menu, dialog, accordian panel, or other widget which is expanded")];
    }

    if (state.busy) {
        [valueComponents addObject:RCTLocalizedString("busy", "an element currently being updated or modified")];
    }

    // Intentionally calls UIView's implementation (not RCTViewComponentView's computed value)
    // to pick up any accessibilityValue set directly on the view outside of React props.
    if (super.accessibilityValue) {
        [valueComponents addObject:super.accessibilityValue];
    }

    return valueComponents.count > 0 ? [valueComponents componentsJoinedByString:@", "] : nil;
}

- (NSString *)a11ySP_accessibilityValue {
    if (self.a11ySP_optimisticEnabled) {
        // Tap happened, React hasn't updated props yet — return predicted next state.
        return [self a11ySP_flippedAccessibilityValue];
    }
    // No pending optimistic update — call through to the original implementation.
    return [self a11ySP_accessibilityValue]; // calls original (swizzled)
}

@end
#endif
