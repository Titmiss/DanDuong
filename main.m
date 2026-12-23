#import <UIKit/UIKit.h>
#import <FitCloudKit/FitCloudKit.h>

@interface VC : UIViewController
@property UITextView *logView;
@end

@implementation VC
- (void)log:(NSString *)s {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.logView.text = [self.logView.text stringByAppendingFormat:@"%@\n", s];
    });
}
- (FitCloudCompletionHandler)done:(NSString *)name {
    return ^(BOOL ok, NSError *e) {
        [self log:[NSString stringWithFormat:@"%@: %@ %@", name, ok ? @"OK" : @"LOI", e.localizedDescription ?: @""]];
    };
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;
    UIStackView *stack = [UIStackView new];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 12;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:stack];
    NSArray *titles = @[@"1. Kết nối HT39A", @"2. Gửi: 200m rẽ phải", @"3. Kết thúc"];
    NSArray *actions = @[@"connectWatch", @"sendTurn", @"finish"];
    for (int i = 0; i < 3; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        [b setTitle:titles[i] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont boldSystemFontOfSize:20];
        [b addTarget:self action:NSSelectorFromString(actions[i]) forControlEvents:UIControlEventTouchUpInside];
        [stack addArrangedSubview:b];
    }
    self.logView = [UITextView new];
    self.logView.editable = NO;
    self.logView.text = @"";
    [stack addArrangedSubview:self.logView];
    UILayoutGuide *g = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:g.topAnchor constant:16],
        [stack.bottomAnchor constraintEqualToAnchor:g.bottomAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:g.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:g.trailingAnchor constant:-16]]];
    [FitCloudKit initWithOption:[FitCloudOption defaultOption] callback:nil];
    [NSNotificationCenter.defaultCenter addObserverForName:FITCLOUDEVENT_INITIALIZE_RESULT_NOTIFY object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n) {
        BOOL ok = [n.userInfo[@"result"] boolValue];
        [self log:ok ? @"Đồng hồ sẵn sàng" : @"Khởi tạo lỗi"];
        if (ok) [self log:[FitCloudKit isDeviceSupportFeature:FITCLOUDDEVICEFEATURE_TURNBYTURNNAVIGATION]
                   ? @"CÓ hỗ trợ dẫn đường" : @"KHÔNG hỗ trợ dẫn đường"];
    }];
}
- (void)connectWatch {
    [self log:@"Đang tìm (8 giây)..."];
    [FitCloudKit startScan];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 8 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        [FitCloudKit stopScan];
        for (FitCloudPeripheral *p in [FitCloudKit discoveredDevices]) {
            [self log:p.peripheral.name ?: @"?"];
            if ([p.peripheral.name containsString:@"HT39A"]) {
                [FitCloudKit connectAndBind:p.peripheral userId:@"10000" randomCode:nil withClassicBT:NO];
                return;
            }
        }
        [self log:@"Không thấy HT39A"];
    });
}
- (void)sendTurn {
    [FitCloudKit onNaviStartWithMap:FITCLOUDROUTEPLANMAPPROVIDER_AMAP type:FITCLOUDROUTEPLANNAVITYPE_WALK withCompletion:^(BOOL ok, NSError *e) {
        [self done:@"Bắt đầu"](ok, e);
        [FitCloudKit onNaviGuideKind:FITCLOUDROUTEPLANGUIDEKIND_RIGHT withCompletion:[self done:@"Mũi tên"]];
        [FitCloudKit onNaviGuideText:@"200m rẽ phải" withCompletion:[self done:@"Chữ"]];
    }];
}
- (void)finish {
    [FitCloudKit onNaviExitWithCompletion:[self done:@"Thoát"]];
}
@end

@interface App : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end
@implementation App
- (BOOL)application:(UIApplication *)a didFinishLaunchingWithOptions:(NSDictionary *)o {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [VC new];
    [self.window makeKeyAndVisible];
    return YES;
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, @"App"); }
}
