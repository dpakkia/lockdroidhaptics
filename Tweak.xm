#import <UIKit/UIKit.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>

#include <atomic>
#include <cstring>

static std::atomic<bool> hookCheckComplete{false};
static std::atomic<bool> hookCheckScheduled{false};

%group LockDroidHooks
%hook LockDroidSwipeLockView

- (BOOL)addSelectedNode:(id)node {
    BOOL added = %orig(node);
    if (added && [NSThread isMainThread]) {
        static UISelectionFeedbackGenerator *feedback;
        if (feedback == nil) {
            feedback = [[UISelectionFeedbackGenerator alloc] init];
        }

        [feedback selectionChanged];
        [feedback prepare];
    }
    return added;
}

%end
%end

// Run on the main queue, outside the Objective-C runtime lock.
static void TryInstallHook(void) {
    if (hookCheckComplete.load()) {
        return;
    }

    Class lockView = objc_lookUpClass("LockDroidSwipeLockView");
    if (lockView == Nil) {
        return;
    }

    hookCheckComplete.store(true);
    Method method = class_getInstanceMethod(lockView, @selector(addSelectedNode:));
    const char *encoding = method == nullptr ? nullptr : method_getTypeEncoding(method);
    // Both slices of the Alias20 port encode BOOL (id, SEL, id) this way.
    if (encoding != nullptr && std::strcmp(encoding, "B24@0:8@16") == 0) {
        %init(LockDroidHooks, LockDroidSwipeLockView = lockView);
    }
}

static void ImageRegistered(const struct mach_header *) {
    if (hookCheckComplete.load() || hookCheckScheduled.exchange(true)) {
        return;
    }

    // The runtime reports existing images too. Coalesce each batch into one lookup.
    dispatch_async(dispatch_get_main_queue(), ^{
        hookCheckScheduled.store(false);
        TryInstallHook();
    });
}

%ctor {
    dispatch_async(dispatch_get_main_queue(), ^{
        TryInstallHook();
        if (!hookCheckComplete.load()) {
            objc_addLoadImageFunc(ImageRegistered);
        }
    });
}
