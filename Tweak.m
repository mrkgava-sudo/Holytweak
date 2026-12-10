#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreMotion/CoreMotion.h>
#import <objc/runtime.h>
#import <math.h>

static const void *HTPhysicsKey = &HTPhysicsKey;
static IMP HTOriginalViewDidAppear = NULL;
static IMP HTOriginalViewDidDisappear = NULL;

@interface HTPhysicsController : NSObject
@property (nonatomic, strong) UIDynamicAnimator *animator;
@property (nonatomic, strong) UIGravityBehavior *gravity;
@property (nonatomic, strong) CMMotionManager *motionManager;
@property (nonatomic, strong) UIDynamicItemBehavior *itemBehavior;
@property (nonatomic, copy) NSArray<UIView *> *items;
@property (nonatomic, assign) CFTimeInterval lastShakeTime;
- (instancetype)initWithView:(UIView *)view;
- (void)startMotion;
- (void)stopMotion;
@end

static BOOL HTExcluded(UIView *view) {
    if (!view || view.hidden || view.alpha < 0.02) return YES;

    if ([view isKindOfClass:UIWindow.class] ||
        [view isKindOfClass:UIControl.class] ||
        [view isKindOfClass:UIScrollView.class] ||
        [view isKindOfClass:UITextField.class] ||
        [view isKindOfClass:UITextView.class] ||
        [view isKindOfClass:UINavigationBar.class] ||
        [view isKindOfClass:UITabBar.class] ||
        [view isKindOfClass:UIVisualEffectView.class]) {
        return YES;
    }

    NSString *name = NSStringFromClass(view.class);
    return [name containsString:@"Keyboard"] ||
           [name containsString:@"TextEffects"] ||
           [name containsString:@"Transition"] ||
           [name containsString:@"WebView"];
}

// Only leaf views are moved. Their parent containers and interactive controls
// remain in place, reducing Auto Layout and hit-testing conflicts.
static void HTCollect(UIView *parent,
                      UIView *referenceView,
                      NSMutableArray<UIView *> *items,
                      NSUInteger depth) {
    if (!parent || depth > 8) return;

    for (UIView *child in parent.subviews) {
        if ([child isKindOfClass:UIStackView.class]) {
            HTCollect(child, referenceView, items, depth + 1);
            continue;
        }

        if (HTExcluded(child)) continue;

        if (child.subviews.count > 0) {
            HTCollect(child, referenceView, items, depth + 1);
            continue;
        }

        CGRect frame = [child convertRect:child.bounds toView:referenceView];
        CGFloat width = CGRectGetWidth(frame);
        CGFloat height = CGRectGetHeight(frame);

        if (!isfinite(width) || !isfinite(height) ||
            width < 28.0 || height < 22.0 ||
            width > referenceView.bounds.size.width * 0.92 ||
            height > referenceView.bounds.size.height * 0.92) {
            continue;
        }

        [items addObject:child];
    }
}

@implementation HTPhysicsController

- (instancetype)initWithView:(UIView *)view {
    self = [super init];
    if (!self || !view || CGRectIsEmpty(view.bounds)) return nil;

    NSMutableArray<UIView *> *items = [NSMutableArray array];
    HTCollect(view, view, items, 0);

    // Returning nil allows a later appearance to retry after the UI is populated.
    if (items.count < 2) return nil;

    _items = [items copy];
    _animator = [[UIDynamicAnimator alloc] initWithReferenceView:view];

    _gravity = [[UIGravityBehavior alloc] initWithItems:items];
    _gravity.gravityDirection = CGVectorMake(0.0, 1.0);
    [_animator addBehavior:_gravity];

    UICollisionBehavior *collision = [[UICollisionBehavior alloc] initWithItems:items];
    collision.translatesReferenceBoundsIntoBoundary = YES;
    collision.collisionMode = UICollisionBehaviorModeEverything;
    [_animator addBehavior:collision];

    _itemBehavior = [[UIDynamicItemBehavior alloc] initWithItems:items];
    _itemBehavior.allowsRotation = YES;
    _itemBehavior.elasticity = 0.22;
    _itemBehavior.friction = 0.65;
    _itemBehavior.resistance = 0.18;
    _itemBehavior.angularResistance = 0.35;
    [_animator addBehavior:_itemBehavior];

    _motionManager = [CMMotionManager new];
    _motionManager.deviceMotionUpdateInterval = 1.0 / 30.0;
    [self startMotion];

    return self;
}

- (void)startMotion {
    if (!_motionManager || !_gravity ||
        !_motionManager.deviceMotionAvailable ||
        _motionManager.deviceMotionActive) {
        return;
    }

    __weak typeof(self) weakSelf = self;
    [_motionManager startDeviceMotionUpdatesToQueue:NSOperationQueue.mainQueue
                                        withHandler:^(CMDeviceMotion *motion, NSError *error) {
        if (!motion || error) return;

        HTPhysicsController *strongSelf = weakSelf;
        if (!strongSelf.gravity) return;

        CMAcceleration deviceGravity = motion.gravity;
        CMAcceleration shake = motion.userAcceleration;

        // A deliberate shake adds a visible impulse to the eligible UI elements.
        // The cooldown prevents one physical shake from producing dozens of impulses.
        CGFloat shakeStrength = sqrt(shake.x * shake.x + shake.y * shake.y + shake.z * shake.z);
        CFTimeInterval now = CACurrentMediaTime();
        if (shakeStrength > 1.15 && now - strongSelf.lastShakeTime > 0.28) {
            strongSelf.lastShakeTime = now;
            CGFloat impulseX = -shake.x * 720.0;
            CGFloat impulseY = (shake.y - shake.z * 0.65) * 720.0;
            if (fabs(impulseX) < 80.0 && fabs(impulseY) < 80.0) {
                impulseY = shake.z >= 0.0 ? -520.0 : 520.0;
            }
            for (UIView *item in strongSelf.items) {
                [strongSelf.itemBehavior addLinearVelocity:CGPointMake(impulseX, impulseY)
                                                   forItem:item];
                [strongSelf.itemBehavior addAngularVelocity:(shake.x - shake.y) * 1.8
                                                     forItem:item];
            }
        }

        CGFloat x = -deviceGravity.x;
        CGFloat y = -deviceGravity.y;
        CGFloat length = hypot(x, y);

        // Keep the last valid direction when the phone is nearly edge-on.
        if (length > 0.05) {
            strongSelf.gravity.gravityDirection = CGVectorMake(x / length, y / length);
        }
    }];
}

- (void)stopMotion {
    if (_motionManager.deviceMotionActive) {
        [_motionManager stopDeviceMotionUpdates];
    }
}

- (void)dealloc {
    [self stopMotion];
}

@end

@interface UIViewController (HolyTweak)
- (void)ht_viewDidAppear:(BOOL)animated;
- (void)ht_viewDidDisappear:(BOOL)animated;
@end

@implementation UIViewController (HolyTweak)

- (void)ht_viewDidAppear:(BOOL)animated {
    if (HTOriginalViewDidAppear) {
        ((void (*)(id, SEL, BOOL))HTOriginalViewDidAppear)(
            self, @selector(viewDidAppear:), animated
        );
    }

    HTPhysicsController *existing = objc_getAssociatedObject(self, HTPhysicsKey);
    if (existing) {
        [existing startMotion];
        return;
    }

    UIView *root = self.view;
    if (!root || !root.window || CGRectIsEmpty(root.bounds)) return;

    __weak UIViewController *weakController = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        UIViewController *controller = weakController;
        if (!controller || !root.window ||
            objc_getAssociatedObject(controller, HTPhysicsKey)) {
            return;
        }

        HTPhysicsController *physics = [[HTPhysicsController alloc] initWithView:root];
        if (physics && physics.animator) {
            objc_setAssociatedObject(controller, HTPhysicsKey, physics,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    });
}

- (void)ht_viewDidDisappear:(BOOL)animated {
    if (HTOriginalViewDidDisappear) {
        ((void (*)(id, SEL, BOOL))HTOriginalViewDidDisappear)(
            self, @selector(viewDidDisappear:), animated
        );
    }

    HTPhysicsController *physics = objc_getAssociatedObject(self, HTPhysicsKey);
    [physics stopMotion];
}

@end

__attribute__((constructor))
static void HolyTweakInitialize(void) {
    @autoreleasepool {
        dispatch_async(dispatch_get_main_queue(), ^{
            Method originalAppear =
                class_getInstanceMethod(UIViewController.class, @selector(viewDidAppear:));
            Method replacementAppear =
                class_getInstanceMethod(UIViewController.class, @selector(ht_viewDidAppear:));
            Method originalDisappear =
                class_getInstanceMethod(UIViewController.class, @selector(viewDidDisappear:));
            Method replacementDisappear =
                class_getInstanceMethod(UIViewController.class, @selector(ht_viewDidDisappear:));

            if (!originalAppear || !replacementAppear ||
                !originalDisappear || !replacementDisappear) {
                return;
            }

            HTOriginalViewDidAppear = method_getImplementation(originalAppear);
            HTOriginalViewDidDisappear = method_getImplementation(originalDisappear);
            method_exchangeImplementations(originalAppear, replacementAppear);
            method_exchangeImplementations(originalDisappear, replacementDisappear);
        });
    }
}
