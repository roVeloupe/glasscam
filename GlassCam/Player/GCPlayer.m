#import "GCPlayer.h"
#import <QHVCPlayerKit/QHVCPlayerKit.h>
#import <QHVCCommonKit/QHVCCommonKit.h>

@interface GCPlayerController () <QHVCPlayerDelegate>
@property (nonatomic, strong, nullable) QHVCPlayer *player;
@property (nonatomic, copy) NSString *url;
@property (nonatomic, copy, nullable) NSString *key;
@end

@implementation GCPlayerController

- (instancetype)initWithURL:(NSString *)url key:(NSString *)key {
    self = [super init];
    if (self) {
        _url = [url copy];
        _key = [key copy];
    }
    return self;
}

- (UIView *)makeViewWithFrame:(CGRect)frame {
    NSMutableDictionary *options = [@{
        @"streamType": @(QHVCStreamTypeDefault),
        @"hardDecode": @YES,
        @"playMode": @0,
        @"mute": @NO
    } mutableCopy];

    // 360's ffmpeg patch reads these AVOptions for private (encrypted) FLV.
    if (self.key.length > 0) {
        options[@"decrypt_key"] = self.key;
        options[@"decryption_key_360"] = self.key;
    }

    // QHVCCommonKit must know the app before playerPrepare, otherwise
    // relay_manager::get_app() dereferences a null app in the stats path.
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSString *deviceId = [[[UIDevice currentDevice] identifierForVendor] UUIDString] ?: @"glasscam";
        [QHVCCommonCoreEntry coreOnAppStart:@"demo"
                                     appVer:@"0.3.2"
                                   deviceId:deviceId
                                      model:[[UIDevice currentDevice] model]
                             optionalParams:nil];
    });

    self.player = [[QHVCPlayer alloc] initWithURL:self.url
                                       channelId:@"demo_cid"
                                          userId:@"glasscam"
                                        playType:QHVCPlayTypeLive
                                         options:options];
    if (!self.player) {
        [self emit:@"error:init_nil"];
        return [[UIView alloc] initWithFrame:frame];
    }
    self.player.playerDelegate = self;
    [self.player setRenderMode:QHVCPlayerRenderModeOut];
    UIView *surface = [self.player createPlayerViewWithFrame:frame];
    if (!surface) {
        [self emit:@"error:view_nil"];
        return [[UIView alloc] initWithFrame:frame];
    }
    return surface;
}

- (void)play {
    [self.player prepare];
}

- (void)stop {
    self.player.playerDelegate = nil;
    [self.player stop];
    self.player = nil;
}

- (void)emit:(NSString *)state {
    void (^block)(NSString *) = self.onState;
    if (!block) { return; }
    if ([NSThread isMainThread]) {
        block(state);
    } else {
        dispatch_async(dispatch_get_main_queue(), ^{ block(state); });
    }
}

#pragma mark - QHVCPlayerDelegate

- (void)onPlayerPrepared:(QHVCPlayer *)player {
    [self emit:@"prepared"];
    [player play];
}

- (void)onPlayerFirstFrameRender:(NSDictionary *)mediaInfo player:(QHVCPlayer *)player {
    [self emit:@"ready"];
}

- (void)onPlayerFinish:(QHVCPlayer *)player {
    [self emit:@"finished"];
}

- (void)onPlayerError:(QHVCPlayerError)error
                extra:(QHVCPlayerErrorDetailedInfo)extraInfo
               player:(QHVCPlayer *)player {
    [self emit:[NSString stringWithFormat:@"error:%ld/%ld", (long)error, (long)extraInfo]];
}

@end