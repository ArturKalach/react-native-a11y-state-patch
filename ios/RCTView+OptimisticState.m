//
//  RCTView+OptimisticState.m
//  A11yStatePatch
//
//  Created by Artur Kalach on 30/04/2026.
//

#import <Foundation/Foundation.h>
#import <objc/runtime.h>

#import <React/RCTView.h>

#import "A11ySPSwizzleInstanceMethod.h"

#ifndef RCT_NEW_ARCH_ENABLED

// MARK: - Category

@interface RCTView (A11ySPOptimisticState)
@property (nonatomic, copy) NSString *role;
@property (nonatomic, copy) NSString *accessibilityRole;
- (NSDictionary<NSString *, id> *)accessibilityState;
- (void)setAccessibilityState:(NSDictionary<NSString *, id> *)accessibilityState;
@end

@implementation RCTView (A11ySPOptimisticState)

// MARK: - Swizzle install

+ (void)load {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Class cls = [self class];
        A11ySPSwizzleInstanceMethod(cls, @selector(accessibilityActivate), @selector(a11ySP_accessibilityActivate));
    });
}

// MARK: - Swizzled methods

- (BOOL)a11ySP_accessibilityActivate {
     NSDictionary<NSString *, id> *state = self.accessibilityState;
     NSString *role = self.role ?: self.accessibilityRole;
     BOOL isRadio = [role isEqualToString:@"radio"];

     id checked = state[@"checked"];
     id flippedChecked = checked;

     // Predict the post-tap checked state.
     // Radio buttons can only be selected, never deselected — leave Checked unchanged.
     // Mixed resolves to Checked on tap (standard checkbox behavior).
     if ([checked isKindOfClass:[NSNumber class]]) {
         if ([checked boolValue] && !isRadio) {
             flippedChecked = @NO;
         } else if (![checked boolValue]) {
             flippedChecked = @YES;
         }
     } else if ([checked isKindOfClass:[NSString class]] && [checked isEqualToString:@"mixed"]) {
         flippedChecked = @YES;
     }

     if (flippedChecked != checked) {
         NSMutableDictionary *predicted = [state mutableCopy];
         predicted[@"checked"] = flippedChecked;
         [self setAccessibilityState:[predicted copy]];
     }

    return [self a11ySP_accessibilityActivate]; // calls original
}

@end
#endif
