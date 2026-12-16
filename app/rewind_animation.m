#import "rewind_animation.h"

#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#include <dlfcn.h>

#import "rewind_theme.h"

/* a sample every 8 ms or less at the longest motion, so the spring is smooth on a 120 Hz screen too */
#define MOTION_SAMPLES 121

BOOL RewindReduceMotionEnabled(void) {
    BOOL (*enabled)(void) = (BOOL (*)(void))dlsym(RTLD_DEFAULT, "UIAccessibilityIsReduceMotionEnabled");
    return enabled ? enabled() : NO;
}

@interface RewindMotionCompletion : NSObject {
    void (^_completion)(BOOL);
}
- (id)initWithCompletion:(void (^)(BOOL))completion;
@end

@implementation RewindMotionCompletion
- (id)initWithCompletion:(void (^)(BOOL))completion {
    self = [super init];
    if (self) _completion = [completion copy];
    return self;
}
- (void)dealloc {
    [_completion release];
    [super dealloc];
}
- (void)animationDidStop:(CAAnimation *)animation finished:(BOOL)finished {
    (void)animation;
    if (_completion) _completion(finished);
}
@end

void RewindAnimateView(UIView *view, CGAffineTransform transform, CGFloat alpha,
                        rewind_motion_curve curve, void (^completion)(BOOL finished)) {
    RewindAnimateViewAfter(view, transform, alpha, curve, 0, completion);
}

/* the generic curves keep their feel in the skeuomorphic theme; the material theme moves on the youtube music tokens: a spring for things that travel,
   the emphasized easings for entries and exits */
static rewind_motion_curve RewindThemedCurve(rewind_motion_curve curve) {
    if (RewindCurrentTheme() == RewindThemeSkeuomorphic) return curve;
    switch (curve) {
    case REWIND_MOTION_ENTER: return REWIND_MOTION_M3_EMPHASIZED_DECELERATE;
    case REWIND_MOTION_EXIT:
    case REWIND_MOTION_DISMISS:
    case REWIND_MOTION_SHEET_DISMISS: return REWIND_MOTION_M3_EMPHASIZED_ACCELERATE;
    case REWIND_MOTION_NAVIGATION: return REWIND_MOTION_M3_EMPHASIZED;
    case REWIND_MOTION_LIST_MOVE: return REWIND_MOTION_M3_SPATIAL_FAST;
    case REWIND_MOTION_SPRING: return REWIND_MOTION_EXPRESSIVE_SPATIAL;
    default: return curve;
    }
}

void RewindAnimateViewAfter(UIView *view, CGAffineTransform transform, CGFloat alpha,
                             rewind_motion_curve curve, NSTimeInterval delay, void (^completion)(BOOL finished)) {
    curve = RewindThemedCurve(curve);
    CALayer *layer = view.layer;
    CALayer *visible = [layer animationForKey:@"rewind.motion"] ? [layer presentationLayer] : nil;
    CGAffineTransform from = visible ? CATransform3DGetAffineTransform(visible.transform) : view.transform;
    CGFloat fromAlpha = visible ? visible.opacity : view.alpha;
    [layer removeAnimationForKey:@"rewind.motion"];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    view.transform = transform;
    view.alpha = alpha;
    [CATransaction commit];
    BOOL reduced = RewindReduceMotionEnabled();
    if (!view.window || ![UIView areAnimationsEnabled] || (reduced && !(delay > 0 && alpha < fromAlpha))) {
        if (completion) completion(YES);
        return;
    }
    if (reduced) {
        /* keep delayed notices readable when reduce motion disables their fade */
        CABasicAnimation *hold = [CABasicAnimation animationWithKeyPath:@"opacity"];
        hold.fromValue = hold.toValue = [NSNumber numberWithDouble:fromAlpha];
        hold.duration = delay;
        if (completion) hold.delegate = (id)[[[RewindMotionCompletion alloc] initWithCompletion:completion] autorelease];
        [layer addAnimation:hold forKey:@"rewind.motion"];
        return;
    }
    /* a key every 4 ms: core animation interpolates linearly between keys, so a frame of a 120 Hz screen never lands between two far apart ones */
    NSTimeInterval span = rewind_motion_duration(curve);
    NSUInteger samples = MAX((NSUInteger)2, (NSUInteger)ceil(span * 240.0) + 1);
    NSMutableArray *transforms = [NSMutableArray arrayWithCapacity:samples];
    NSMutableArray *opacities = [NSMutableArray arrayWithCapacity:samples];
    for (NSUInteger i = 0; i < samples; ++i) {
        CGFloat progress = (CGFloat)rewind_motion_progress(curve, (double)i / (samples - 1));
        CGAffineTransform value = CGAffineTransformMake(
            from.a + (transform.a - from.a) * progress, from.b + (transform.b - from.b) * progress,
            from.c + (transform.c - from.c) * progress, from.d + (transform.d - from.d) * progress,
            from.tx + (transform.tx - from.tx) * progress, from.ty + (transform.ty - from.ty) * progress);
        [transforms addObject:[NSValue valueWithCATransform3D:CATransform3DMakeAffineTransform(value)]];
        /* opacity never overshoots, even when the position of a spring does */
        CGFloat opacity = fromAlpha + (alpha - fromAlpha) * MIN(1, MAX(0, progress));
        [opacities addObject:[NSNumber numberWithDouble:opacity]];
    }
    /* sampled springs keep the same motion on ios 5, where CASpringAnimation is absent */
    CAKeyframeAnimation *movement = [CAKeyframeAnimation animationWithKeyPath:@"transform"];
    movement.values = transforms;
    CAKeyframeAnimation *fade = [CAKeyframeAnimation animationWithKeyPath:@"opacity"];
    fade.values = opacities;
    CAAnimationGroup *group = [CAAnimationGroup animation];
    group.duration = span;
    movement.duration = fade.duration = group.duration;
    group.animations = [NSArray arrayWithObjects:movement, fade, nil];
    group.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    if (delay > 0) {
        group.beginTime = [layer convertTime:CACurrentMediaTime() fromLayer:nil] + delay;
        group.fillMode = kCAFillModeBackwards;
    }
    if (completion) group.delegate = (id)[[[RewindMotionCompletion alloc] initWithCompletion:completion] autorelease];
    [layer addAnimation:group forKey:@"rewind.motion"];
}

void RewindAnimateEnter(UIView *view, CGAffineTransform from, CGFloat fromAlpha, rewind_motion_curve curve) {
    CALayer *layer = view.layer;
    CGAffineTransform to = view.transform;
    CGFloat toAlpha = view.alpha;
    [layer removeAnimationForKey:@"rewind.enter"];
    if (!(view.window || view.superview) || ![UIView areAnimationsEnabled] || RewindReduceMotionEnabled()) return;
    curve = RewindThemedCurve(curve);
    NSTimeInterval span = rewind_motion_duration(curve);
    NSUInteger samples = MAX((NSUInteger)2, (NSUInteger)ceil(span * 240.0) + 1);
    NSMutableArray *transforms = [NSMutableArray arrayWithCapacity:samples];
    NSMutableArray *opacities = [NSMutableArray arrayWithCapacity:samples];
    for (NSUInteger i = 0; i < samples; ++i) {
        CGFloat progress = (CGFloat)rewind_motion_progress(curve, (double)i / (samples - 1));
        CGAffineTransform value = CGAffineTransformMake(
            from.a + (to.a - from.a) * progress, from.b + (to.b - from.b) * progress,
            from.c + (to.c - from.c) * progress, from.d + (to.d - from.d) * progress,
            from.tx + (to.tx - from.tx) * progress, from.ty + (to.ty - from.ty) * progress);
        [transforms addObject:[NSValue valueWithCATransform3D:CATransform3DMakeAffineTransform(value)]];
        /* a spring overshoots, and an opacity past one is clamped by the layer anyway */
        [opacities addObject:[NSNumber numberWithDouble:fromAlpha + (toAlpha - fromAlpha) * MIN(1, MAX(0, progress))]];
    }
    CAKeyframeAnimation *movement = [CAKeyframeAnimation animationWithKeyPath:@"transform"];
    movement.values = transforms;
    CAKeyframeAnimation *fade = [CAKeyframeAnimation animationWithKeyPath:@"opacity"];
    fade.values = opacities;
    CAAnimationGroup *group = [CAAnimationGroup animation];
    group.duration = span;
    movement.duration = fade.duration = span;
    group.animations = [NSArray arrayWithObjects:movement, fade, nil];
    group.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    [layer addAnimation:group forKey:@"rewind.enter"];
}

void RewindPopView(UIView *view, CGFloat from) {
    if (RewindCurrentTheme() == RewindThemeSkeuomorphic || !view.window) return;
    RewindAnimateEnter(view, CGAffineTransformMakeScale(from, from), 1.0f, REWIND_MOTION_SPRING);
}

void RewindCacheForMotion(UIView *view) {
    if (RewindReduceMotionEnabled()) return;
    view.layer.rasterizationScale = [UIScreen mainScreen].scale;
    view.layer.shouldRasterize = YES;
}

void RewindUncacheAfterMotion(UIView *view) {
    view.layer.shouldRasterize = NO;
}

#define BOUNCE_PRESS_SECONDS 0.06
#define BOUNCE_RELEASE_SECONDS 0.35
#define BOUNCE_OVERSHOOT 5.0
static NSString *const RewindBounceKey = @"rewind.bounce";

@interface RewindBounceTarget : NSObject
+ (RewindBounceTarget *)shared;
- (void)press:(UIControl *)control;
- (void)lift:(UIControl *)control;
@end

/* the scale the layer shows at this moment, which is where a new bounce starts from */
static CGFloat RewindBounceShownScale(CALayer *layer) {
    CALayer *shown = [layer animationForKey:RewindBounceKey] ? [layer presentationLayer] : nil;
    NSNumber *scale = shown ? [shown valueForKeyPath:@"transform.scale"] : nil;
    return scale ? (CGFloat)scale.doubleValue : 1;
}

static BOOL RewindBounceAnimates(UIView *view) {
    return view.window && [UIView areAnimationsEnabled] && !RewindReduceMotionEnabled();
}

void RewindBounceView(UIView *view, BOOL pressed, CGFloat depth) {
    CALayer *layer = view.layer;
    if (pressed) {
        if (!RewindBounceAnimates(view)) return;
        CABasicAnimation *shrink = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
        shrink.fromValue = [NSNumber numberWithDouble:RewindBounceShownScale(layer)];
        shrink.toValue = [NSNumber numberWithDouble:1 - depth];
        shrink.duration = BOUNCE_PRESS_SECONDS;
        shrink.fillMode = kCAFillModeForwards;
        shrink.removedOnCompletion = NO;
        /* ease in out with the control points 0.25, 0.1, 0.25, 1 */
        shrink.timingFunction = [CAMediaTimingFunction functionWithControlPoints:0.25f:0.1f:0.25f:1];
        [layer addAnimation:shrink forKey:RewindBounceKey];
        return;
    }
    if (![layer animationForKey:RewindBounceKey]) return;
    CGFloat from = RewindBounceShownScale(layer);
    if (!RewindBounceAnimates(view)) {
        [layer removeAnimationForKey:RewindBounceKey];
        return;
    }
    NSMutableArray *values = [NSMutableArray arrayWithCapacity:MOTION_SAMPLES];
    for (NSUInteger i = 0; i < MOTION_SAMPLES; ++i) {
        double t = (double)i / (MOTION_SAMPLES - 1) - 1;
        double overshoot = t * t * ((BOUNCE_OVERSHOOT + 1) * t + BOUNCE_OVERSHOOT) + 1;
        [values addObject:[NSNumber numberWithDouble:from + (1 - from) * overshoot]];
    }
    CAKeyframeAnimation *spring = [CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
    spring.values = values;
    spring.duration = BOUNCE_RELEASE_SECONDS;
    spring.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    [layer addAnimation:spring forKey:RewindBounceKey];
}

@implementation RewindBounceTarget

+ (RewindBounceTarget *)shared {
    static RewindBounceTarget *target;
    if (!target) target = [[RewindBounceTarget alloc] init];
    return target;
}

- (void)press:(UIControl *)control {
    RewindBounceView(control, YES, (CGFloat)[objc_getAssociatedObject(control, &RewindBounceKey) doubleValue]);
}

- (void)lift:(UIControl *)control {
    RewindBounceView(control, NO, 0);
}

@end

void RewindAttachBounce(UIControl *control, CGFloat depth) {
    RewindBounceTarget *target = [RewindBounceTarget shared];
    objc_setAssociatedObject(control, &RewindBounceKey, [NSNumber numberWithDouble:depth], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [control addTarget:target action:@selector(press:) forControlEvents:UIControlEventTouchDown | UIControlEventTouchDragEnter];
    [control addTarget:target action:@selector(lift:)
      forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel | UIControlEventTouchDragExit];
}

rewind_motion_curve RewindPopupCurve(BOOL entering) {
    if (RewindCurrentTheme() == RewindThemeSkeuomorphic) return entering ? REWIND_MOTION_POPUP_CLASSIC_ENTER : REWIND_MOTION_POPUP_CLASSIC_EXIT;
    return entering ? REWIND_MOTION_POPUP_MODERN_ENTER : REWIND_MOTION_POPUP_MODERN_EXIT;
}

CGFloat RewindPopupScale(void) {
    return RewindCurrentTheme() == RewindThemeSkeuomorphic ? 0.95f : 0.9f;
}

/* a picture may hold this many pixels, which keeps a full screen tablet picture from asking for 30 MB */
#define SNAPSHOT_PIXELS_MAX 4000000.0

UIImageView *RewindSnapshotOfView(UIView *view) {
    CGSize size = view.bounds.size;
    if (size.width < 1 || size.height < 1) return nil;
    CGFloat scale = [UIScreen mainScreen].scale;
    CGFloat limit = (CGFloat)sqrt(SNAPSHOT_PIXELS_MAX / ((double)size.width * (double)size.height));
    if (scale > limit) scale = limit;
    UIGraphicsBeginImageContextWithOptions(size, NO, scale);
    CGContextRef context = UIGraphicsGetCurrentContext();
    if (!context) {
        UIGraphicsEndImageContext();
        return nil;
    }
    [view.layer renderInContext:context];
    UIImage *picture = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    if (!picture) return nil;
    UIImageView *shot = [[[UIImageView alloc] initWithImage:picture] autorelease];
    shot.frame = view.frame;
    shot.userInteractionEnabled = NO;
    return shot;
}

void RewindSwapViews(UIView *leaving, UIView *entering, int direction) {
    if (!leaving) return;
    if (!entering.window || ![UIView areAnimationsEnabled] || RewindReduceMotionEnabled()) {
        [leaving removeFromSuperview];
        return;
    }
    CGFloat width = entering.bounds.size.width;
    void (^done)(BOOL) = ^(BOOL finished) {
        (void)finished;
        [leaving removeFromSuperview];
    };
    if (direction > 0) {
        /* the new screen slides in from the right and fades in over the old one, which steps back and dims.
           the picture lies under the new screen, so only one layer is ever transparent and the window behind never shows */
        RewindAnimateEnter(entering, CGAffineTransformMakeTranslation(width * REWIND_SCREEN_TRAVEL, 0.0f), 0.0f,
                           REWIND_MOTION_SCREEN_IN);
        RewindAnimateView(leaving, CGAffineTransformMakeTranslation(-width * REWIND_SCREEN_BACKSTEP, 0.0f),
                          REWIND_SCREEN_DIMMED, REWIND_MOTION_SCREEN_UNDER, done);
        return;
    }
    /* going back: the picture of the screen above slides off to the right and fades while the screen below returns from its step back */
    RewindAnimateEnter(entering, CGAffineTransformMakeTranslation(-width * REWIND_SCREEN_BACKSTEP, 0.0f),
                       REWIND_SCREEN_DIMMED, REWIND_MOTION_SCREEN_IN);
    RewindAnimateView(leaving, CGAffineTransformMakeTranslation(width * REWIND_SCREEN_TRAVEL, 0.0f), 0.0f,
                      REWIND_MOTION_SCREEN_OUT, done);
}
