#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <math.h>

static char CGOverlayKey;
static __weak UIViewController *CGCurrentController;

@interface CGChargingOverlay : UIView
@property(nonatomic, strong) CAShapeLayer *trackLayer;
@property(nonatomic, strong) CAShapeLayer *progressLayer;
@property(nonatomic, strong) UILabel *statusLabel;
- (void)refreshBatteryState;
@end

@implementation CGChargingOverlay

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) {
        return nil;
    }

    self.backgroundColor = UIColor.clearColor;
    self.userInteractionEnabled = NO;
    self.isAccessibilityElement = YES;

    self.trackLayer = [CAShapeLayer layer];
    self.trackLayer.fillColor = UIColor.clearColor.CGColor;
    self.trackLayer.strokeColor = [UIColor colorWithWhite:1.0 alpha:0.22].CGColor;
    self.trackLayer.lineWidth = 4.0;
    [self.layer addSublayer:self.trackLayer];

    self.progressLayer = [CAShapeLayer layer];
    self.progressLayer.fillColor = UIColor.clearColor.CGColor;
    self.progressLayer.strokeColor = [UIColor colorWithRed:0.37
                                                     green:0.79
                                                      blue:1.0
                                                     alpha:1.0].CGColor;
    self.progressLayer.lineWidth = 4.0;
    self.progressLayer.lineCap = kCALineCapRound;
    self.progressLayer.shadowColor = self.progressLayer.strokeColor;
    self.progressLayer.shadowOpacity = 0.8;
    self.progressLayer.shadowRadius = 8.0;
    self.progressLayer.shadowOffset = CGSizeZero;
    [self.layer addSublayer:self.progressLayer];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.statusLabel.textColor = UIColor.whiteColor;
    self.statusLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    self.statusLabel.adjustsFontSizeToFitWidth = YES;
    self.statusLabel.minimumScaleFactor = 0.75;
    [self addSubview:self.statusLabel];

    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat diameter = 68.0;
    CGFloat centerY = MIN(CGRectGetHeight(self.bounds) - 90.0,
                          CGRectGetHeight(self.bounds) * 0.72);
    CGPoint center = CGPointMake(CGRectGetMidX(self.bounds), centerY);
    CGRect ringBounds = CGRectMake(center.x - diameter / 2.0,
                                   center.y - diameter / 2.0,
                                   diameter,
                                   diameter);
    UIBezierPath *path = [UIBezierPath bezierPathWithOvalInRect:ringBounds];
    self.trackLayer.frame = self.bounds;
    self.progressLayer.frame = self.bounds;
    self.trackLayer.path = path.CGPath;
    self.progressLayer.path = path.CGPath;
    self.progressLayer.shadowPath = path.CGPath;
    self.statusLabel.frame = CGRectMake(center.x - 75.0,
                                        center.y + diameter / 2.0 + 7.0,
                                        150.0,
                                        18.0);
}

- (void)refreshBatteryState {
    UIDevice *device = UIDevice.currentDevice;
    UIDeviceBatteryState state = device.batteryState;
    BOOL charging = state == UIDeviceBatteryStateCharging;
    BOOL full = state == UIDeviceBatteryStateFull;
    BOOL visible = charging || full;

    self.hidden = !visible;
    if (!visible) {
        [self.progressLayer removeAnimationForKey:@"charging-pulse"];
        return;
    }

    CGFloat level = device.batteryLevel;
    self.progressLayer.strokeEnd = level >= 0.0 ? MAX(0.02, level) : 0.72;
    self.progressLayer.strokeColor = (full
        ? [UIColor colorWithRed:0.43 green:0.91 blue:0.64 alpha:1.0]
        : [UIColor colorWithRed:0.37 green:0.79 blue:1.0 alpha:1.0]).CGColor;
    if (full) {
        self.statusLabel.text = @"FULLY CHARGED";
        self.accessibilityLabel = @"Battery fully charged";
    } else if (level >= 0.0) {
        NSInteger percentage = (NSInteger)lroundf(level * 100.0);
        self.statusLabel.text = [NSString stringWithFormat:@"CHARGING  %ld%%",
                                                           (long)percentage];
        self.accessibilityLabel = [NSString stringWithFormat:@"Charging, %ld percent",
                                                             (long)percentage];
    } else {
        self.statusLabel.text = @"CHARGING";
        self.accessibilityLabel = @"Charging";
    }

    if (charging && ![self.progressLayer animationForKey:@"charging-pulse"]) {
        CABasicAnimation *pulse = [CABasicAnimation animationWithKeyPath:@"opacity"];
        pulse.fromValue = @0.45;
        pulse.toValue = @1.0;
        pulse.duration = 1.25;
        pulse.autoreverses = YES;
        pulse.repeatCount = HUGE_VALF;
        [self.progressLayer addAnimation:pulse forKey:@"charging-pulse"];
    } else if (full) {
        [self.progressLayer removeAnimationForKey:@"charging-pulse"];
        self.progressLayer.opacity = 1.0;
    }
}

@end

static CGChargingOverlay *CGOverlayForController(UIViewController *controller) {
    CGChargingOverlay *overlay = objc_getAssociatedObject(controller, &CGOverlayKey);
    if (!overlay) {
        overlay = [[CGChargingOverlay alloc] initWithFrame:controller.view.bounds];
        overlay.hidden = YES;
        objc_setAssociatedObject(controller,
                                 &CGOverlayKey,
                                 overlay,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [controller.view addSubview:overlay];
    }
    overlay.frame = controller.view.bounds;
    [controller.view bringSubviewToFront:overlay];
    return overlay;
}

static void CGRefreshCurrentOverlay(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *controller = CGCurrentController;
        if (controller) {
            [CGOverlayForController(controller) refreshBatteryState];
        }
    });
}

%hook SBLockScreenViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    CGCurrentController = self;
    [CGOverlayForController(self) refreshBatteryState];
}

- (void)viewDidLayoutSubviews {
    %orig;
    if (CGCurrentController == self) {
        CGOverlayForController(self);
    }
}

- (void)viewDidDisappear:(BOOL)animated {
    %orig;
    if (CGCurrentController == self) {
        CGChargingOverlay *overlay = objc_getAssociatedObject(self, &CGOverlayKey);
        overlay.hidden = YES;
        CGCurrentController = nil;
    }
}

%end

%ctor {
    UIDevice.currentDevice.batteryMonitoringEnabled = YES;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserverForName:UIDeviceBatteryStateDidChangeNotification
                        object:nil
                         queue:NSOperationQueue.mainQueue
                    usingBlock:^(__unused NSNotification *notification) {
        CGRefreshCurrentOverlay();
    }];
    [center addObserverForName:UIDeviceBatteryLevelDidChangeNotification
                        object:nil
                         queue:NSOperationQueue.mainQueue
                    usingBlock:^(__unused NSNotification *notification) {
        CGRefreshCurrentOverlay();
    }];
}
