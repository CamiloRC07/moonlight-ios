//
//  KeyButtonOverlay.m
//  Moonlight
//
//  On-screen buttons that send keyboard keys to the host.
//

#import "KeyButtonOverlay.h"
#import "DataManager.h"

#include <Limelight.h>

// Windows virtual key codes
#define KB_VK_RETURN  0x0D
#define KB_VK_ESCAPE  0x1B
#define KB_VK_SPACE   0x20
#define KB_VK_LEFT    0x25
#define KB_VK_UP      0x26
#define KB_VK_RIGHT   0x27
#define KB_VK_DOWN    0x28
#define KB_VK_LCONTROL 0xA2

// Sized to fit the black bands a 16:9 game leaves on an iPad screen
static const CGFloat kButtonHeight = 56;
static const CGFloat kButtonSpacing = 8;
static const CGFloat kGroupSpacing = 16;
static const CGFloat kVerticalMargin = 12;
static const CGFloat kHorizontalMargin = 16;

@class KeyButtonView;

@interface KeyButtonOverlay ()
- (void)keyButtonPressed:(KeyButtonView*)button;
- (void)keyButtonReleased:(KeyButtonView*)button;
@end

#pragma mark - KeyButtonView

// One key. It owns every touch that begins on it until that touch ends,
// even if the finger slides off, so key down and key up always pair up.
@interface KeyButtonView : UIView
@property (nonatomic, readonly) short keyCode;
@property (nonatomic, readonly) CGFloat width;
@property (nonatomic, readonly) BOOL isHeld;
- (instancetype)initWithTitle:(NSString*)title
                      keyCode:(short)keyCode
                        width:(CGFloat)width
                      overlay:(KeyButtonOverlay*)overlay;
- (void)forceRelease;
@end

@implementation KeyButtonView {
    __weak KeyButtonOverlay* _overlay;
    NSMutableSet<UITouch*>* _activeTouches;
    UILabel* _label;
}

- (instancetype)initWithTitle:(NSString*)title
                      keyCode:(short)keyCode
                        width:(CGFloat)width
                      overlay:(KeyButtonOverlay*)overlay {
    self = [super initWithFrame:CGRectMake(0, 0, width, kButtonHeight)];
    if (self) {
        _keyCode = keyCode;
        _width = width;
        _overlay = overlay;
        _activeTouches = [[NSMutableSet alloc] init];

        self.multipleTouchEnabled = YES;
        self.layer.cornerRadius = 10;
        self.layer.borderWidth = 1;
        self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.35].CGColor;

        _label = [[UILabel alloc] initWithFrame:self.bounds];
        _label.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _label.text = title;
        _label.textAlignment = NSTextAlignmentCenter;
        _label.textColor = [UIColor whiteColor];
        _label.font = [UIFont boldSystemFontOfSize:18];
        _label.userInteractionEnabled = NO;
        [self addSubview:_label];

        [self updateAppearance];
    }
    return self;
}

- (BOOL)isHeld {
    return _activeTouches.count > 0;
}

- (void)updateAppearance {
    self.backgroundColor = self.isHeld ? [UIColor colorWithWhite:1.0 alpha:0.5]
                                       : [UIColor colorWithWhite:0.1 alpha:0.55];
}

- (void)touchesBegan:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {
    BOOL wasHeld = self.isHeld;
    [_activeTouches unionSet:touches];
    if (!wasHeld) {
        [self updateAppearance];
        [_overlay keyButtonPressed:self];
    }
}

- (void)touchesMoved:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {
    // Sliding the finger keeps the key held
}

- (void)touchesEnded:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {
    [self removeTouches:touches];
}

- (void)touchesCancelled:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {
    [self removeTouches:touches];
}

- (void)removeTouches:(NSSet<UITouch*>*)touches {
    if (!self.isHeld) {
        return;
    }
    [_activeTouches minusSet:touches];
    if (!self.isHeld) {
        [self updateAppearance];
        [_overlay keyButtonReleased:self];
    }
}

- (void)forceRelease {
    if (!self.isHeld) {
        return;
    }
    [_activeTouches removeAllObjects];
    [self updateAppearance];
    [_overlay keyButtonReleased:self];
}

@end

#pragma mark - KeyButtonOverlay

@implementation KeyButtonOverlay {
    NSArray<KeyButtonView*>* _arrowRow;    // bottom left
    NSArray<KeyButtonView*>* _actionRow;   // bottom right
    NSArray<KeyButtonView*>* _topRow;      // top right, left of the toggle
    NSArray<KeyButtonView*>* _allButtons;
    UIButton* _toggleButton;
    BOOL _buttonsVisible;
    BOOL _ctrlHeld;
}

+ (KeyButtonOverlay*)addToView:(UIView*)view {
    TemporarySettings* settings = [[[DataManager alloc] init] getSettings];
    if (!settings.absoluteTouchMode) {
        return nil;
    }

    KeyButtonOverlay* overlay = [[KeyButtonOverlay alloc] initWithFrame:view.bounds];
    overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [view addSubview:overlay];
    return overlay;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.multipleTouchEnabled = YES;

        _arrowRow = @[
            [self buttonWithTitle:@"←" keyCode:KB_VK_LEFT width:kButtonHeight],
            [self buttonWithTitle:@"↑" keyCode:KB_VK_UP width:kButtonHeight],
            [self buttonWithTitle:@"↓" keyCode:KB_VK_DOWN width:kButtonHeight],
            [self buttonWithTitle:@"→" keyCode:KB_VK_RIGHT width:kButtonHeight],
        ];
        _actionRow = @[
            [self buttonWithTitle:@"Ctrl" keyCode:KB_VK_LCONTROL width:72],
            [self buttonWithTitle:@"Space" keyCode:KB_VK_SPACE width:120],
            [self buttonWithTitle:@"Enter" keyCode:KB_VK_RETURN width:88],
        ];
        _topRow = @[
            [self buttonWithTitle:@"Esc" keyCode:KB_VK_ESCAPE width:64],
        ];
        _allButtons = [[_arrowRow arrayByAddingObjectsFromArray:_actionRow] arrayByAddingObjectsFromArray:_topRow];
        for (KeyButtonView* button in _allButtons) {
            [self addSubview:button];
        }

        _toggleButton = [UIButton buttonWithType:UIButtonTypeSystem];
        _toggleButton.frame = CGRectMake(0, 0, kButtonHeight, kButtonHeight);
        [_toggleButton setImage:[UIImage systemImageNamed:@"keyboard"] forState:UIControlStateNormal];
        _toggleButton.tintColor = [UIColor whiteColor];
        _toggleButton.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.55];
        _toggleButton.layer.cornerRadius = 10;
        _toggleButton.layer.borderWidth = 1;
        _toggleButton.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.35].CGColor;
        [_toggleButton addTarget:self action:@selector(toggleButtons) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_toggleButton];

        _buttonsVisible = YES;

        // Lifting the finger is not guaranteed once the app loses focus,
        // so release everything when that happens.
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(applicationWillResignActive:)
                                                     name:UIApplicationWillResignActiveNotification
                                                   object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (KeyButtonView*)buttonWithTitle:(NSString*)title keyCode:(short)keyCode width:(CGFloat)width {
    return [[KeyButtonView alloc] initWithTitle:title keyCode:keyCode width:width overlay:self];
}

#pragma mark Touch routing

- (UIView*)hitTest:(CGPoint)point withEvent:(UIEvent*)event {
    // Only the buttons take touches; the rest of the overlay is see-through
    UIView* hit = [super hitTest:point withEvent:event];
    return hit == self ? nil : hit;
}

#pragma mark Layout

- (void)safeAreaInsetsDidChange {
    [super safeAreaInsetsDidChange];
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];

    UIEdgeInsets insets = self.safeAreaInsets;
    CGFloat left = MAX(insets.left, kHorizontalMargin);
    CGFloat right = self.bounds.size.width - MAX(insets.right, kHorizontalMargin);
    CGFloat top = MAX(insets.top, kVerticalMargin);
    CGFloat bottomRowY = self.bounds.size.height - MAX(insets.bottom, kVerticalMargin) - kButtonHeight;

    _toggleButton.frame = CGRectMake(right - kButtonHeight, top, kButtonHeight, kButtonHeight);

    [self layoutRow:_arrowRow fromX:left y:bottomRowY];
    [self layoutRow:_actionRow fromX:right - [self widthOfRow:_actionRow] y:bottomRowY];
    [self layoutRow:_topRow fromX:CGRectGetMinX(_toggleButton.frame) - kGroupSpacing - [self widthOfRow:_topRow] y:top];
}

- (CGFloat)widthOfRow:(NSArray<KeyButtonView*>*)row {
    CGFloat width = 0;
    for (KeyButtonView* button in row) {
        width += button.width;
    }
    return width + kButtonSpacing * (row.count - 1);
}

- (void)layoutRow:(NSArray<KeyButtonView*>*)row fromX:(CGFloat)x y:(CGFloat)y {
    for (KeyButtonView* button in row) {
        button.frame = CGRectMake(x, y, button.width, kButtonHeight);
        x += button.width + kButtonSpacing;
    }
}

#pragma mark Keys

- (char)currentModifiers {
    return _ctrlHeld ? MODIFIER_CTRL : 0;
}

- (void)keyButtonPressed:(KeyButtonView*)button {
    if (button.keyCode == KB_VK_LCONTROL) {
        _ctrlHeld = YES;
    }
    // Same encoding KeyboardSupport uses for a physical keyboard
    LiSendKeyboardEvent(0x8000 | button.keyCode, KEY_ACTION_DOWN, [self currentModifiers]);
}

- (void)keyButtonReleased:(KeyButtonView*)button {
    if (button.keyCode == KB_VK_LCONTROL) {
        _ctrlHeld = NO;
    }
    LiSendKeyboardEvent(0x8000 | button.keyCode, KEY_ACTION_UP, [self currentModifiers]);
}

- (void)releaseAllKeys {
    for (KeyButtonView* button in _allButtons) {
        [button forceRelease];
    }
}

- (void)applicationWillResignActive:(NSNotification*)notification {
    [self releaseAllKeys];
}

- (void)willMoveToWindow:(UIWindow*)newWindow {
    [super willMoveToWindow:newWindow];
    if (newWindow == nil) {
        [self releaseAllKeys];
    }
}

#pragma mark Show and hide

- (void)toggleButtons {
    _buttonsVisible = !_buttonsVisible;
    if (!_buttonsVisible) {
        [self releaseAllKeys];
    }
    for (KeyButtonView* button in _allButtons) {
        button.hidden = !_buttonsVisible;
    }
    _toggleButton.alpha = _buttonsVisible ? 1.0 : 0.4;
}

@end
