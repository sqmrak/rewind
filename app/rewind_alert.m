#import "rewind_alert.h"
#import <QuartzCore/QuartzCore.h>
#import "rewind_ui.h"
#import "rewind_theme.h"
#import "rewind_animation.h"
#include <stdarg.h>

@implementation RewindAlert
@synthesize delegate = _delegate, cancelButtonIndex = _cancelButtonIndex, firstOtherButtonIndex = _firstOtherButtonIndex;
- (id)initWithTitle:(NSString *)title message:(NSString *)message delegate:(id)delegate
 cancelButtonTitle:(NSString *)cancel otherButtonTitles:(NSString *)first, ... {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;
    _delegate = [delegate retain];
    _titleText = [title copy]; _messageText = [message copy];
    _titles = [[NSMutableArray alloc] init]; _fields = [[NSMutableArray alloc] init];
    _cancelButtonIndex = cancel ? 0 : -1;
    if (cancel) [_titles addObject:cancel];
    _firstOtherButtonIndex = first ? (NSInteger)_titles.count : -1;
    va_list args; va_start(args, first);
    for (NSString *value = first; value; value = va_arg(args, NSString *)) [_titles addObject:value];
    va_end(args);
    return self;
}
- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    for (UITextField *field in _fields) field.delegate = nil;
    [_delegate release]; [_titleText release]; [_messageText release]; [_titles release]; [_fields release];
    [_dim release]; [_card release]; [_body release];
    [super dealloc];
}
- (NSInteger)alertViewStyle { return _style; }
- (void)setAlertViewStyle:(NSInteger)style {
    _style = style;
    NSUInteger count = style == RewindAlertStyleLoginAndPasswordInput ? 2 : style == RewindAlertStylePlainTextInput ? 1 : 0;
    while (_fields.count < count) {
        UITextField *field = [[[UITextField alloc] initWithFrame:CGRectZero] autorelease];
        field.delegate = self; field.font = RewindFont(16, RewindWeightRegular);
        field.textColor = RewindColorText(); field.backgroundColor = RewindColorSurface();
        field.borderStyle = UITextBorderStyleNone;
        field.layer.cornerRadius = RW(6.0f);
        field.leftView = [[[UIView alloc] initWithFrame:CGRectMake(0, 0, RW(12), RW(40))] autorelease];
        field.leftViewMode = UITextFieldViewModeAlways;
        field.returnKeyType = UIReturnKeyDone;
        [_fields addObject:field];
    }
    if (count == 2) ((UITextField *)[_fields objectAtIndex:1]).secureTextEntry = YES;
}
- (UITextField *)textFieldAtIndex:(NSInteger)index {
    return index >= 0 && (NSUInteger)index < _fields.count ? [_fields objectAtIndex:(NSUInteger)index] : nil;
}
- (void)keyboardChanged:(NSNotification *)note {
    CGRect keyboard = [[[note userInfo] objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect local = [self convertRect:keyboard fromView:nil];
    _keyboardHeight = [note.name isEqualToString:UIKeyboardWillHideNotification] ? 0 : MAX(0, self.bounds.size.height - local.origin.y);
    [self setNeedsLayout];
    [self layoutIfNeeded];
    for (UITextField *field in _fields)
        if (field.isFirstResponder) [_body scrollRectToVisible:CGRectInset(field.frame, 0, -RW(8)) animated:YES];
}
- (void)show {
    UIWindow *window = [UIApplication sharedApplication].keyWindow;
    UIView *host = window.rootViewController.view ?: window;
    if (!host) {
        NSLog(@"rewind: cannot present alert without a window");
        return;
    }
    self.frame = host.bounds;
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _dim = [[UIView alloc] initWithFrame:self.bounds]; _dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.6];
    _dim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _dim.alpha = 0;
    [self addSubview:_dim];
    _card = [[UIView alloc] initWithFrame:CGRectZero]; _card.backgroundColor = RewindColorSurfaceHigh();
    _card.layer.cornerRadius = RW(12); _card.clipsToBounds = YES; [self addSubview:_card];
    _body = [[UIScrollView alloc] initWithFrame:CGRectZero]; [_card addSubview:_body];
    CGFloat y = RW(20), width = MIN(RW(320), MAX(0, host.bounds.size.width - RW(32))), inner = width - RW(40);
    for (NSString *text in [NSArray arrayWithObjects:_titleText ?: @"", _messageText ?: @"", nil]) {
        if (!text.length) continue;
        UIFont *font = RewindFont(y == RW(20) ? 18 : 15, y == RW(20) ? RewindWeightMedium : RewindWeightRegular);
        CGFloat h = MAX(RW(22), RewindTextSize(text, font, inner).height);
        UILabel *label = [[[RewindTextLabel alloc] initWithFrame:CGRectMake(RW(20), y, inner, h)] autorelease];
        label.backgroundColor = [UIColor clearColor]; label.font = font; label.textColor = RewindColorText();
        label.numberOfLines = 0; label.text = text; [_body addSubview:label]; y += h + RW(16);
    }
    for (UITextField *field in _fields) { field.frame = CGRectMake(RW(20), y, inner, RW(40)); [_body addSubview:field]; y += RW(48); }
    for (NSUInteger i = 0; i < _titles.count; ++i) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
        button.frame = CGRectMake(RW(16), y, width - RW(32), RW(44)); button.tag = (NSInteger)i;
        [button setTitle:[_titles objectAtIndex:i] forState:UIControlStateNormal];
        [button setTitleColor:RewindColorText() forState:UIControlStateNormal];
        [button addTarget:self action:@selector(picked:) forControlEvents:UIControlEventTouchUpInside];
        [_body addSubview:button]; y += RW(44);
    }
    _body.contentSize = CGSizeMake(width, y + RW(8));
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardChanged:) name:UIKeyboardWillChangeFrameNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardChanged:) name:UIKeyboardWillHideNotification object:nil];
    [host addSubview:self]; [self setNeedsLayout]; [self layoutIfNeeded];
    _card.alpha = 0;
    RewindAnimateView(_dim, CGAffineTransformIdentity, 1, REWIND_MOTION_ENTER, nil);
    RewindAnimateView(_card, CGAffineTransformIdentity, 1, REWIND_MOTION_ENTER, nil);
    if (_fields.count) [[_fields objectAtIndex:0] becomeFirstResponder];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = MIN(RW(320), MAX(0, self.bounds.size.width - RW(32)));
    CGFloat inner = MAX(0, width - RW(40)), y = RW(20);
    for (UIView *view in _body.subviews) {
        if ([view isKindOfClass:[UILabel class]]) {
            UILabel *label = (UILabel *)view;
            CGFloat height = MAX(RW(22), RewindTextSize(label.text, label.font, inner).height);
            label.frame = CGRectMake(RW(20), y, inner, height);
            y += height + RW(16);
        } else if ([view isKindOfClass:[UITextField class]]) {
            view.frame = CGRectMake(RW(20), y, inner, RW(40));
            y += RW(48);
        } else if ([view isKindOfClass:[UIButton class]]) {
            view.frame = CGRectMake(RW(16), y, MAX(0, width - RW(32)), RW(44));
            y += RW(44);
        }
    }
    _body.contentSize = CGSizeMake(width, y + RW(8));
    UIEdgeInsets safe = RewindSafeAreaInsetsForView(self);
    CGFloat top = safe.top + RW(12), bottom = MAX(safe.bottom, _keyboardHeight) + RW(12);
    CGFloat available = MAX(0, self.bounds.size.height - top - bottom);
    CGFloat height = MIN(_body.contentSize.height, available);
    _card.frame = CGRectMake(floorf((self.bounds.size.width - width) / 2), top + floorf((available - height) / 2), width, height);
    _body.frame = _card.bounds;
}
- (void)picked:(UIButton *)button {
    if (_closing) return;
    _closing = YES;
    NSInteger index = button.tag;
    [self retain];
    [self endEditing:YES];
    RewindAnimateView(_dim, CGAffineTransformIdentity, 0, REWIND_MOTION_SHEET_DISMISS, nil);
    RewindAnimateView(_card, CGAffineTransformIdentity, 0, REWIND_MOTION_SHEET_DISMISS, ^(BOOL finished) {
        (void)finished;
        [self removeFromSuperview];
        if ([_delegate respondsToSelector:@selector(alertView:clickedButtonAtIndex:)])
            [_delegate alertView:(id)self clickedButtonAtIndex:index];
        [self release];
    });
}
- (void)textFieldDidBeginEditing:(UITextField *)field {
    [_body scrollRectToVisible:CGRectInset(field.frame, 0, -RW(8)) animated:YES];
}
- (BOOL)textFieldShouldReturn:(UITextField *)field {
    NSUInteger index = [_fields indexOfObjectIdenticalTo:field];
    if (index + 1 < _fields.count) [[_fields objectAtIndex:index + 1] becomeFirstResponder];
    else [field resignFirstResponder];
    return YES;
}
@end
