//
//  KeyButtonOverlay.h
//  Moonlight
//
//  On-screen buttons that send keyboard keys to the host.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// A transparent layer of on-screen buttons placed above the stream.
// Each button sends key down when touched and key up when the finger lifts.
// Touches that miss every button fall through to the views below.
@interface KeyButtonOverlay : UIView

// Adds the overlay on top of the given view and returns it, or returns nil
// without adding anything when the touch mode is not Touchscreen.
+ (nullable KeyButtonOverlay*)addToView:(UIView*)view;

// Sends key up for every key still held. Call before the stream stops.
- (void)releaseAllKeys;

@end

NS_ASSUME_NONNULL_END
