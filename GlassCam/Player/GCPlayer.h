#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Thin Objective-C wrapper around 360's QHVCPlayerKit.
/// Keeps the Swift side free of the framework's nullability quirks.
@interface GCPlayerController : NSObject

- (instancetype)initWithURL:(NSString *)url key:(nullable NSString *)key;

/// Creates the render view; call once, then -play.
- (UIView *)makeViewWithFrame:(CGRect)frame;
- (void)play;
- (void)stop;

/// "loading" / "ready" / "error:<code>"
@property (nonatomic, copy, nullable) void (^onState)(NSString *state);

@end

NS_ASSUME_NONNULL_END