#ifndef REWIND_NAVIGATION_H
#define REWIND_NAVIGATION_H
#import <UIKit/UIKit.h>

void RewindPresentScreen(UIViewController *presenter, UIViewController *screen);
void RewindDismissScreen(UIViewController *screen);

@interface RewindNavigationController : UINavigationController
@end

#endif
