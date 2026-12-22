#ifndef XPAD_JIT_LAUNCHER_H
#define XPAD_JIT_LAUNCHER_H

#import <Foundation/Foundation.h>
#include <sys/types.h>

NS_ASSUME_NONNULL_BEGIN

@interface XPadJITLauncher : NSObject

+ (NSString *)helperBundleIdentifier;

+ (void)launchWithPayload:(NSDictionary *_Nullable)payload
                  timeout:(NSTimeInterval)timeout
               completion:(void (^)(pid_t helperPID,
                                    NSArray *_Nullable returnedItems,
                                    NSError *_Nullable error))completion;

@end

NS_ASSUME_NONNULL_END

#endif
