#import <UIKit/UIKit.h>
#import <CoreMotion/CoreMotion.h>
#import <objc/runtime.h>
#import <math.h>

static const void *HTPhysicsKey = &HTPhysicsKey;
static IMP HTOriginalViewDidAppear = NULL;

@interface HTPhysicsController : NSObject
@property (nonatomic, strong) UIDynamicAnimator *animator;
@property (nonatomic, strong) UIGravityBehavior *gravity;
@property (nonatomic, strong) CMMotionManager *motionManager;
- (instancetype)initWithView:(UIView *)view;
@end

static BOOL HTExcluded(UIView *view) {
    if (!view || view.hidden || view.alpha < 0.02) return YES;
    if ([view isKindOfClass:UIWindow.class] ||
        [view isKindOfClass:UIScrollView.class] ||
        [view isKindOfClass:UITextField.class] ||
        [view isKindOfClass:UITextView.class] ||
        [view isKindOfClass:UINavigationBar.class] ||
        [view isKindOfClass:UITabBar.class] ||
        [view isKindOfClass:UIStackView.class]) return YES;

    NSString *name = NSStringFromClass(view.class);
    return [name containsString:@"Keyboard"] ||
           [name containsString:@"TextEffects"] ||
           [name containsString:@"Transition"];
}

static void HTCollect(UIView *parent, NSMutableArray<UIView *> *items, NSUInteger depth) {
    if (depth > 5) return;
    for (UIView *child in parent.subviews) {
        if (HTExcluded(child)) {
            if ([child isKindOfClass:UIStackView.class]) HTCollect(child, items, depth + 1);
            continue;
        }

        CGRect frame = [child convertRect:child.bounds toView:parent];
        BOOL fills = CGRectGetWidth(frame) > parent.bounds.size.width * 0.92 &&
                     CGRectGetHeight(frame) > parent.bounds.size.height * 0.92;
        BOOL tiny = CGRectGetWidth(frame) < 28 || CGRectGetHeight(frame) < 22;
        if (fills || tiny) HTCollect(child, items, depth + 1);
        else [items addObject:child];
    }
}

@implementation HTPhysicsController
- (instancetype)initWithView:(UIView *)view {
    self = [super init];
    if (!self) return nil;

    NSMutableArray<UIView *> *items = [NSMutableArray array];
    HTCollect(view, items, 0);
    if (items.count < 2) return self;

    _animator = [[UIDynamicAnimator alloc] initWithReferenceView:view];
    _gravity = [[UIGravityBehavior alloc] initWithItems:items];
    _gravity.gravityDirection = CGVectorMake(0, 1);
    [_animator addBehavior:_gravity];

    UICollisionBehavior *collision = [[UICollisionBehavior alloc] initWithItems:items];
    collision.translatesReferenceBoundsIntoBoundary = YES;
    [_animator addBehavior:collision];

    UIDynamicItemBehavior *properties = [[UIDynamicItemBehavior alloc] initWithItems:items];
    properties.allowsRotation = YES;
    properties.elasticity = 0.25;
    properties.friction = 0.6;
    properties.resistance = 0.15;
    [_animator addBehavior:properties];

    _motionManager = [CMMotionManager new];
    _motionManager.deviceMotionUpdateInterval = 1.0 / 30.0;
    if (_motionManager.deviceMotionAvailable) {
        __weak typeof(self) weakSelf = self;
        [_motionManager startDeviceMotionUpdatesToQueue:NSOperationQueue.mainQueue
                                            withHandler:^(CMDeviceMotion *motion, NSError *error) {
            if (!motion || error) return;
            HTPhysicsController *strongSelf = weakSelf;
            if (!strongSelf) return;
            CMAcceleration g = motion.gravity;
            CGFloat x = -g.x, y = -g.y;
            CGFloat length = hypot(x, y);
            if (length > 0.05) {
                strongSelf.gravity.gravityDirection = CGVectorMake(x / length, y / length);
            }
        }];
    }
    return self;
}

- (void)dealloc {
    [_motionManager stopDeviceMotionUpdates];
}
@end

@interface UIViewController (HolyTweak)
- (void)ht_viewDidAppear:(BOOL)animated;
@end

@implementation UIViewController (HolyTweak)
- (void)ht_viewDidAppear:(BOOL)animated {
    if (HTOriginalViewDidAppear) {
        ((void (*)(id, SEL, BOOL))HTOriginalViewDidAppear)(self, @selector(viewDidAppear:), animated);
    }

    UIView *root = self.view;
    if (!root || objc_getAssociatedObject(self, HTPhysicsKey)) return;

    __weak UIViewController *weakController = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        UIViewController *controller = weakController;
        if (!controller || !root.window ||
            objc_getAssociatedObject(controller, HTPhysicsKey)) return;
        HTPhysicsController *physics = [[HTPhysicsController alloc] initWithView:root];
        objc_setAssociatedObject(controller, HTPhysicsKey, physics, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    });
}
@end

__attribute__((constructor))
static void HolyTweakInitialize(void) {
    @autoreleasepool {
        dispatch_async(dispatch_get_main_queue(), ^{
            Method original = class_getInstanceMethod(UIViewController.class, @selector(viewDidAppear:));
            Method replacement = class_getInstanceMethod(UIViewController.class, @selector(ht_viewDidAppear:));
            if (!original || !replacement) return;
            HTOriginalViewDidAppear = method_getImplementation(original);
            method_exchangeImplementations(original, replacement);
        });
    }
}
