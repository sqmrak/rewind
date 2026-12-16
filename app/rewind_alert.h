#ifndef REWIND_ALERT_H
#define REWIND_ALERT_H
#import <UIKit/UIKit.h>

typedef enum {
    RewindAlertStyleDefault = 0,
    RewindAlertStylePlainTextInput = 2,
    RewindAlertStyleLoginAndPasswordInput = 3
} RewindAlertStyle;

@interface RewindAlert : UIView <UITextFieldDelegate> {
    id _delegate;
    NSString *_titleText, *_messageText;
    NSMutableArray *_titles, *_fields;
    UIView *_dim, *_card;
    UIScrollView *_body;
    CGFloat _keyboardHeight;
    NSInteger _cancelButtonIndex, _firstOtherButtonIndex, _style;
    BOOL _closing;
}
@property(nonatomic, retain) id delegate;
@property(nonatomic, assign) NSInteger alertViewStyle;
@property(nonatomic, readonly) NSInteger cancelButtonIndex;
@property(nonatomic, readonly) NSInteger firstOtherButtonIndex;
- (id)initWithTitle:(NSString *)title message:(NSString *)message delegate:(id)delegate
 cancelButtonTitle:(NSString *)cancel otherButtonTitles:(NSString *)first, ... NS_REQUIRES_NIL_TERMINATION;
- (UITextField *)textFieldAtIndex:(NSInteger)index;
- (void)show;
@end
#endif
