#import "rewind_navigation.h"
#import "rewind_animation.h"

#import <QuartzCore/QuartzCore.h>

#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 70000

/* the modal screens move as in shiro: the arriving screen slides in from the right and fades in,
   the one below steps back and dims, and on dismiss the upper screen slides off to the right while
   the lower one returns */
@interface RewindModalTransition : NSObject <UIViewControllerAnimatedTransitioning,
                                             UIViewControllerTransitioningDelegate> {
    BOOL _presenting;
}
+ (RewindModalTransition *)shared;
@end

@implementation RewindModalTransition

+ (RewindModalTransition *)shared {
    static RewindModalTransition *shared = nil;
    if (!shared) shared = [[RewindModalTransition alloc] init];
    return shared;
}

- (id<UIViewControllerAnimatedTransitioning>)animationControllerForPresentedController:(UIViewController *)presented
                                                                presentingController:(UIViewController *)presenting
                                                                    sourceController:(UIViewController *)source {
    (void)presented; (void)presenting; (void)source;
    RewindModalTransition *animator = [[[RewindModalTransition alloc] init] autorelease];
    animator->_presenting = YES;
    return animator;
}

- (id<UIViewControllerAnimatedTransitioning>)animationControllerForDismissedController:(UIViewController *)dismissed {
    (void)dismissed;
    RewindModalTransition *animator = [[[RewindModalTransition alloc] init] autorelease];
    animator->_presenting = NO;
    return animator;
}

- (NSTimeInterval)transitionDuration:(id<UIViewControllerContextTransitioning>)context {
    (void)context;
    return rewind_motion_duration(_presenting ? REWIND_MOTION_SCREEN_IN : REWIND_MOTION_SCREEN_OUT);
}

- (void)animateTransition:(id<UIViewControllerContextTransitioning>)context {
    UIViewController *to = [context viewControllerForKey:UITransitionContextToViewControllerKey];
    UIViewController *from = [context viewControllerForKey:UITransitionContextFromViewControllerKey];
    UIView *container = [context containerView];
    UIView *toView = to.view;
    UIView *fromView = from.view;
    CGFloat width = container.bounds.size.width;
    toView.frame = container.bounds;
    void (^finish)(BOOL) = ^(BOOL finished) {
        (void)finished;
        /* the view that stays behind must not keep the step back it was animated to */
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        fromView.transform = CGAffineTransformIdentity;
        fromView.alpha = 1.0f;
        [CATransaction commit];
        [context completeTransition:![context transitionWasCancelled]];
    };
    if (_presenting) {
        [container addSubview:toView];
        toView.transform = CGAffineTransformMakeTranslation(width * REWIND_SCREEN_TRAVEL, 0.0f);
        toView.alpha = 0.0f;
        RewindAnimateView(fromView, CGAffineTransformMakeTranslation(-width * REWIND_SCREEN_BACKSTEP, 0.0f),
                          REWIND_SCREEN_DIMMED, REWIND_MOTION_SCREEN_UNDER, nil);
        RewindAnimateView(toView, CGAffineTransformIdentity, 1.0f, REWIND_MOTION_SCREEN_IN, finish);
        return;
    }
    [container insertSubview:toView belowSubview:fromView];
    toView.transform = CGAffineTransformMakeTranslation(-width * REWIND_SCREEN_BACKSTEP, 0.0f);
    toView.alpha = REWIND_SCREEN_DIMMED;
    RewindAnimateView(toView, CGAffineTransformIdentity, 1.0f, REWIND_MOTION_SCREEN_IN, nil);
    RewindAnimateView(fromView, CGAffineTransformMakeTranslation(width * REWIND_SCREEN_TRAVEL, 0.0f), 0.0f,
                      REWIND_MOTION_SCREEN_OUT, finish);
}

@end

void RewindPresentScreen(UIViewController *presenter, UIViewController *screen) {
    if (!presenter || !screen) return;
    screen.modalPresentationStyle = UIModalPresentationFullScreen;
    screen.transitioningDelegate = [RewindModalTransition shared];
    [presenter presentViewController:screen animated:YES completion:nil];
}

void RewindDismissScreen(UIViewController *screen) {
    UIViewController *container = screen.navigationController ?: screen;
    [container dismissViewControllerAnimated:YES completion:nil];
}

#else

/* the 6.1 sdk of the armv7 slice has no custom transitions, so the system slide runs there */
void RewindPresentScreen(UIViewController *presenter, UIViewController *screen) {
    if (!presenter || !screen) return;
    [presenter presentViewController:screen animated:YES completion:nil];
}

void RewindDismissScreen(UIViewController *screen) {
    UIViewController *container = screen.navigationController ?: screen;
    [container dismissViewControllerAnimated:YES completion:nil];
}

#endif

@implementation RewindNavigationController

/* ios 5 asks the navigation controller before rotating its visible screen */
- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)orientation {
    return [self.topViewController shouldAutorotateToInterfaceOrientation:orientation];
}

- (BOOL)shouldAutorotate {
    return [self.topViewController shouldAutorotate];
}

- (NSUInteger)supportedInterfaceOrientations {
    return [self.topViewController supportedInterfaceOrientations];
}

/* the swap needs the screen on show and a stack that already has something under the new top.
   the picture is taken before the stack changes and laid over or under the new screen */
- (BOOL)swapsScreens:(BOOL)animated {
    return animated && self.view.window && [self.viewControllers count] > 0 &&
           [UIView areAnimationsEnabled] && !RewindReduceMotionEnabled();
}

- (void)runSwap:(int)direction change:(void (^)(void))change {
    UIImageView *shot = RewindSnapshotOfView(self.view);
    change();
    if (!shot) return;
    UIView *content = self.topViewController.view;
    /* the picture of the old screen goes under a new screen and over a screen that returns */
    if (direction > 0 && content.superview) [content.superview insertSubview:shot belowSubview:content];
    else [self.view addSubview:shot];
    RewindSwapViews(shot, content, direction);
}

- (void)setNavigationBarHidden:(BOOL)hidden animated:(BOOL)animated {
    BOOL changed = self.navigationBarHidden != hidden;
    BOOL animate = changed && animated && self.isViewLoaded && self.view.window &&
                   [UIView areAnimationsEnabled] && !RewindReduceMotionEnabled();
    UIImageView *snapshot = animate && hidden ? RewindSnapshotOfView(self.navigationBar) : nil;
    CGRect frame = snapshot ? [self.view convertRect:self.navigationBar.frame fromView:self.navigationBar.superview] : CGRectZero;
    [super setNavigationBarHidden:hidden animated:NO];
    if (!animate) return;
    if (snapshot) {
        snapshot.frame = frame;
        [self.view addSubview:snapshot];
        RewindAnimateView(snapshot, CGAffineTransformMakeTranslation(0, -frame.size.height), 0,
                          REWIND_MOTION_EXIT, ^(BOOL finished) {
            (void)finished;
            [snapshot removeFromSuperview];
        });
    } else if (!hidden) {
        RewindAnimateEnter(self.navigationBar, CGAffineTransformMakeTranslation(0, -self.navigationBar.bounds.size.height),
                           0, REWIND_MOTION_ENTER);
    }
}

- (void)pushViewController:(UIViewController *)controller animated:(BOOL)animated {
    if (![self swapsScreens:animated]) {
        [super pushViewController:controller animated:animated];
        return;
    }
    [self runSwap:1 change:^{ [super pushViewController:controller animated:NO]; }];
}

- (UIViewController *)popViewControllerAnimated:(BOOL)animated {
    if (![self swapsScreens:animated] || [self.viewControllers count] < 2)
        return [super popViewControllerAnimated:animated];
    __block UIViewController *popped = nil;
    [self runSwap:-1 change:^{ popped = [super popViewControllerAnimated:NO]; }];
    return popped;
}

- (NSArray *)popToViewController:(UIViewController *)controller animated:(BOOL)animated {
    if (![self swapsScreens:animated] || self.topViewController == controller)
        return [super popToViewController:controller animated:animated];
    __block NSArray *popped = nil;
    [self runSwap:-1 change:^{ popped = [super popToViewController:controller animated:NO]; }];
    return popped;
}

- (NSArray *)popToRootViewControllerAnimated:(BOOL)animated {
    if (![self swapsScreens:animated] || [self.viewControllers count] < 2)
        return [super popToRootViewControllerAnimated:animated];
    __block NSArray *popped = nil;
    [self runSwap:-1 change:^{ popped = [super popToRootViewControllerAnimated:NO]; }];
    return popped;
}
@end
