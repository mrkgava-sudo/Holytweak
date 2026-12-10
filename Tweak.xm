#import <UIKit/UIKit.h>
#import <CoreMotion/CoreMotion.h>
#import <objc/runtime.h>
#import <math.h>

@interface HTPhysicsController : NSObject
- (instancetype)initWithView:(UIView *)view;
@end

static const void *HTPhysicsKey = &HTPhysicsKey;

static BOOL HTIsExcludedView(UIView *view) {
    if (!view || view.hidden || view.alpha < 0.02) return YES;
    if ([view isKindOfClass:[UIWindow class]] ||
        [view isKindOfClass:[UIScrollView class]] ||
        [view isKindOfClass:[UITextField class]] ||
        [view isKindOfClass:[UITextView class]] ||
        [view isKindOfClass:[UITableView class]] ||
        [view isKindOfClass:[UICollectionView class]] ||
        [view isKindOfClass:[UINavigationBar class]] ||
        [view isKindOfClass:[UITabBar class]] ||
        [view isKindOfClass:[UIStackView class]]) return YES;

    NSString *name = NSStringFromClass(view.class);
    if ([name containsString:@"Keyboard"] ||
        [name containsString:@"TextEffects"] ||
        [name containsString:@"Transition"]) return YES;
    return NO;
}

static void HTCollectPhysicsViews(UIView *parent, NSMutableArray<UIView *> *items, NSUInteger depth) {
    if (depth > 4) return;

    for (UIView *child in parent.subviews) {
        if (HTIsExcludedView(child)) {
            // Stack views are layout containers; inspect their arranged children.
            if ([child isKindOfClass:[UIStackView class]]) {
                HTCollectPhysicsViews(child, items, depth + 1);
            }
            continue;
        }

        CGRect frame = [child convertRect:child.bounds toView:parent];
        BOOL fillsParent = CGRectGetWidth(frame) > parent.bounds.size.width * 0.92 &&
                           CGRectGetHeight(frame) > parent.bounds.size.height * 0.92;
        BOOL tooSmall = CGRectGetWidth(frame) < 30 || CGRectGetHeight(frame) < 24;

        if (fillsParent || tooSmall) {
            HTCollectPhysicsViews(child, items, depth + 1);
        } else {
            [items addObject:child];
        }
    }
}

@interface HTPhysicsController ()
@property (nonatomic, strong) UIDynamicAnimator *animator;
@property (nonatomic, strong) UIGravityBehavior *gravity;
@property (nonatomic, strong) CMMotionManager *motionManager;
@property (nonatomic, weak) UIView *referenceView;
@end

@implementation HTPhysicsController

- (instancetype)initWithView:(UIView *)view {
    self = [super init];
    if (!self) return nil;

    _referenceView = view;
    NSMutableArray<UIView *> *items = [NSMutableArray array];
    HTCollectPhysicsViews(view, items, 0);
    if (items.count < 2) return self;

    _animator = [[UIDynamicAnimator alloc] initWithReferenceView:view];

    _gravity = [[UIGravityBehavior alloc] initWithItems:items];
    _gravity.gravityDirection = CGVectorMake(0.0, 1.0);
    [_animator addBehavior:_gravity];

    UICollisionBehavior *collision = [[UICollisionBehavior alloc] initWithItems:items];
    collision.translatesReferenceBoundsIntoBoundary = YES;
    [_animator addBehavior:collision];

    UIDynamicItemBehavior *properties = [[UIDynamicItemBehavior alloc] initWithItems:items];
    properties.allowsRotation = YES;
    properties.elasticity = 0.28;
    properties.friction = 0.55;
    properties.resistance = 0.12;
    [_animator addBehavior:properties];

    _motionManager = [[CMMotionManager alloc] init];
    _motionManager.deviceMotionUpdateInterval = 1.0 / 30.0;
    if (_motionManager.isDeviceMotionAvailable) {
        __weak typeof(self) weakSelf = self;
        [_motionManager startDeviceMotionUpdatesToQueue:[NSOperationQueue mainQueue]
                                            withHandler:^(CMDeviceMotion *motion, NSError *error) {
            if (!motion || error) return;
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) return;

            CMAcceleration g = motion.gravity;
            // Core Motion's upright gravity points down the device's Y axis;
            // UIKit's view coordinate system has positive Y pointing down.
            CGVector direction = CGVectorMake(-g.x, -g.y);
            CGFloat length = hypot(direction.dx, direction.dy);
            if (length > 0.01) {
                strongSelf.gravity.gravityDirection = CGVectorMake(direction.dx / length,
                                                                    direction.dy / length);
            }
        }];
    }
    return self;
}

- (void)dealloc {
    [_motionManager stopDeviceMotionUpdates];
}

@end

%hook UIViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;

    UIView *root = self.view;
    if (!root || objc_getAssociatedObject(self, HTPhysicsKey)) return;

    // Let the app finish its first layout pass before collecting interface views.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        if (!root.window || objc_getAssociatedObject(self, HTPhysicsKey)) return;
        HTPhysicsController *controller = [[HTPhysicsController alloc] initWithView:root];
        objc_setAssociatedObject(self, HTPhysicsKey, controller, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    });
}

%end
