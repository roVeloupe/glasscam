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

- (void)attachToView:(UIView *)view {
    NSMutableDictionary *options = [@{
        @"streamType": @(QHVCStreamTypeDefault),
        @"hardDecode": @YES,
        @"playMode": @1,
        @"mute": @NO
    } mutableCopy];

    // 360's ffmpeg patch reads these AVOptions for private (encrypted) FLV.
    if (self.key.length > 0) {
        options[@"decrypt_key"] = self.key;
        options[@"decryption_key_360"] = self.key;
    }

    static dispatch_once_t logOnce;
    dispatch_once(&logOnce, ^{
        [QHVCPlayer setLogLevel:QHVCPlayerLogLevelDebug];
        [QHVCPlayer setLogOutputBlock:^(int loggerID, QHVCPlayerLogLevel level, const char *data) {
            if (!data) { return; }
            NSString *line = [NSString stringWithUTF8String:data];
            if (line.length == 0) { return; }
            dispatch_async(dispatch_get_main_queue(), ^{
                [[NSNotificationCenter defaultCenter] postNotificationName:@"GCPlayerLog" object:line];
            });
        }];
    });

    // QHVCCommonKit must know the app before playerPrepare, otherwise
    // relay_manager::get_app() dereferences a null app in the stats path.
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSString *deviceId = [[[UIDevice currentDevice] identifierForVendor] UUIDString] ?: @"glasscam";
        [QHVCCommonCoreEntry coreOnAppStart:@"demo"
                                     appVer:@"0.3.4"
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
        return;
    }
    self.player.playerDelegate = self;
    [self.player setRenderMode:QHVCPlayerRenderModeOut];
    [self.player createPlayerView:view];
    [self emit:@"attached"];
}

- (void)resetCanvas {
    [self.player resetCanvas];
}

- (void)play {
    if (!self.player) {
        [self emit:@"error:play_nil"];
        return;
    }
    [self emit:@"prepare_called"];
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

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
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