//
//  A11ySPSwizzleInstanceMethod.m
//  A11yStatePatch
//
//  Created by Artur Kalach on 30/04/2026.
//

#import <Foundation/Foundation.h>
#import <objc/runtime.h>

void A11ySPSwizzleInstanceMethod(Class cls, SEL original, SEL replacement) {
    Method originalMethod   = class_getInstanceMethod(cls, original);
    Method replacementMethod = class_getInstanceMethod(cls, replacement);

    if (!originalMethod || !replacementMethod) {
        return;
    }
    
    BOOL didAdd = class_addMethod(cls, original,
                                  method_getImplementation(replacementMethod),
                                  method_getTypeEncoding(replacementMethod));
    if (didAdd) {
        class_replaceMethod(cls, replacement,
                            method_getImplementation(originalMethod),
                            method_getTypeEncoding(originalMethod));
    } else {
        method_exchangeImplementations(originalMethod, replacementMethod);
    }
}
