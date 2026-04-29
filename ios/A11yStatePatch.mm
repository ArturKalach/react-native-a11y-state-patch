#import "A11yStatePatch.h"

@implementation A11yStatePatch
- (NSNumber *)multiply:(double)a b:(double)b {
    NSNumber *result = @(a * b);

    return result;
}

- (std::shared_ptr<facebook::react::TurboModule>)getTurboModule:
    (const facebook::react::ObjCTurboModule::InitParams &)params
{
    return std::make_shared<facebook::react::NativeA11yStatePatchSpecJSI>(params);
}

+ (NSString *)moduleName
{
  return @"A11yStatePatch";
}

@end
