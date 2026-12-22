#import "XPadJITLauncher.h"
#import <dlfcn.h>
#import <time.h>

static NSString *const kXPadJITLauncherErrorDomain = @"com.xpad.app.JITLauncher";
static NSMutableArray *gXPadLiveExtensions = nil;

typedef NS_ENUM(NSInteger, XPadJITLauncherError) {
    XPadJITLauncherErrorUnavailable = 1,
    XPadJITLauncherErrorNotFound = 2,
    XPadJITLauncherErrorTimedOut = 3,
    XPadJITLauncherErrorInterrupted = 4
};

@protocol XPadNSExtensionClass <NSObject>
- (id _Nullable)extensionWithIdentifier:(NSString *)identifier
                                  error:(NSError *_Nullable *_Nullable)error;
@end

@protocol XPadNSExtensionInstance <NSObject>
- (void)beginExtensionRequestWithInputItems:(NSArray *_Nullable)items
                                 completion:(void (^)(NSUUID *requestIdentifier))completion;
- (int)pidForRequestIdentifier:(NSUUID *)requestIdentifier;
- (void)setRequestCompletionBlock:(void (^)(NSUUID *requestIdentifier,
                                            NSArray *extensionItems))block;
- (void)setRequestInterruptionBlock:(void (^)(NSUUID *requestIdentifier))block;
@optional
- (void)setRequestCancellationBlock:(void (^)(NSUUID *requestIdentifier, NSError *_Nullable error))block;
@end

@implementation XPadJITLauncher

+ (NSString *)helperBundleIdentifier {
    NSURL *helperURL = [NSBundle.mainBundle.builtInPlugInsURL URLByAppendingPathComponent:@"XPadJITHelper.appex"];
    NSString *bundleID = [NSBundle bundleWithURL:helperURL].bundleIdentifier;
    if (bundleID.length > 0) {
        return bundleID;
    }
    NSString *hostID = NSBundle.mainBundle.bundleIdentifier ?: @"com.xpad.app";
    return [hostID stringByAppendingString:@".JITHelper"];
}

+ (void)launchWithPayload:(NSDictionary *_Nullable)payload
                  timeout:(NSTimeInterval)timeout
               completion:(void (^)(pid_t, NSArray *_Nullable, NSError *_Nullable))completion {
    __block BOOL finished = NO;
    NSLock *lock = [[NSLock alloc] init];
    __block id<XPadNSExtensionInstance> liveExtension = nil;
    __block dispatch_source_t timer = nil;

    void (^finish)(pid_t, NSArray *, NSError *) = ^(pid_t pid, NSArray *items, NSError *error) {
        [lock lock];
        BOOL alreadyDone = finished;
        finished = YES;
        id<XPadNSExtensionInstance> extToRelease = liveExtension;
        liveExtension = nil;
        [lock unlock];

        if (!alreadyDone) {
            if (extToRelease) {
                @synchronized ([XPadJITLauncher class]) {
                    [gXPadLiveExtensions removeObject:extToRelease];
                }
            }
            if (timer != nil) {
                dispatch_source_cancel(timer);
                timer = nil;
            }
            completion(pid, items, error);
        }
    };

    Class extClass = NSClassFromString(@"NSExtension");
    if (extClass == nil) {
        dlopen("/System/Library/Frameworks/ExtensionFoundation.framework/ExtensionFoundation", RTLD_NOW);
        extClass = NSClassFromString(@"NSExtension");
    }
    if (extClass == nil) {
        finish(0, nil, [NSError errorWithDomain:kXPadJITLauncherErrorDomain
                                           code:XPadJITLauncherErrorUnavailable
                                       userInfo:@{ NSLocalizedDescriptionKey: @"NSExtension is unavailable on this iPadOS build." }]);
        return;
    }

    NSError *resolveError = nil;
    NSString *identifier = [self helperBundleIdentifier];
    id<XPadNSExtensionInstance> extension = [(id<XPadNSExtensionClass>)extClass extensionWithIdentifier:identifier
                                                                                                      error:&resolveError];
    if (extension == nil) {
        NSError *error = resolveError ?: [NSError errorWithDomain:kXPadJITLauncherErrorDomain
                                                             code:XPadJITLauncherErrorNotFound
                                                         userInfo:@{ NSLocalizedDescriptionKey: [NSString stringWithFormat:@"Could not locate XPadJITHelper (%@).", identifier] }];
        finish(0, nil, error);
        return;
    }

    @synchronized ([XPadJITLauncher class]) {
        if (!gXPadLiveExtensions) {
            gXPadLiveExtensions = [NSMutableArray array];
        }
        [gXPadLiveExtensions addObject:extension];
    }
    liveExtension = extension;
    __block pid_t helperPid = 0;

    [extension setRequestCompletionBlock:^(NSUUID *requestIdentifier, NSArray *extensionItems) {
        finish(helperPid, extensionItems, nil);
    }];

    if ([extension respondsToSelector:@selector(setRequestCancellationBlock:)]) {
        [extension setRequestCancellationBlock:^(NSUUID *requestIdentifier, NSError *cancelError) {
            NSString *reason = cancelError.localizedDescription ?: @"XPadJITHelper request was cancelled.";
            finish(helperPid, nil, [NSError errorWithDomain:kXPadJITLauncherErrorDomain
                                                       code:XPadJITLauncherErrorInterrupted
                                                   userInfo:@{ NSLocalizedDescriptionKey: reason }]);
        }];
    }

    [extension setRequestInterruptionBlock:^(NSUUID *requestIdentifier) {
        finish(helperPid, nil, [NSError errorWithDomain:kXPadJITLauncherErrorDomain
                                                   code:XPadJITLauncherErrorInterrupted
                                               userInfo:@{ NSLocalizedDescriptionKey: @"XPadJITHelper terminated unexpectedly." }]);
    }];

    NSArray *inputItems = @[];
    if (payload != nil) {
        NSExtensionItem *item = [[NSExtensionItem alloc] init];
        item.userInfo = payload;
        inputItems = @[item];
    }

    dispatch_queue_t queue = dispatch_get_global_queue(QOS_CLASS_UTILITY, 0);
    timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, queue);
    const uint64_t tick = NSEC_PER_SEC;
    __block uint64_t lastTick = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
    __block uint64_t activeElapsed = 0;
    const uint64_t limit = (uint64_t)(timeout * NSEC_PER_SEC);

    dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, (int64_t)tick), tick, tick / 10);
    dispatch_source_set_event_handler(timer, ^{
        uint64_t now = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
        uint64_t delta = now - lastTick;
        lastTick = now;
        if (delta > 2 * tick) {
            return;
        }
        activeElapsed += delta;
        if (activeElapsed >= limit) {
            finish(helperPid, nil, [NSError errorWithDomain:kXPadJITLauncherErrorDomain
                                                       code:XPadJITLauncherErrorTimedOut
                                                   userInfo:@{ NSLocalizedDescriptionKey: @"Timed out waiting for XPadJITHelper." }]);
        }
    });
    dispatch_resume(timer);

    [extension beginExtensionRequestWithInputItems:inputItems completion:^(NSUUID *requestIdentifier) {
        helperPid = [extension pidForRequestIdentifier:requestIdentifier];
    }];
}

@end
