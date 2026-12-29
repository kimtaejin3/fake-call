#import <Foundation/Foundation.h>

// Runner에 광고 모듈을 직접 연결하지 않고 공개 Objective-C 메서드만 사용한다.
@protocol FCAdsAudio <NSObject>
@property(nonatomic) BOOL audioSessionIsApplicationManaged;
@end

@protocol FCAdsRequestConfiguration <NSObject>
@property(nonatomic) BOOL coarseLocationCollectionEnabled;
@end

@protocol FCAdsSDK <NSObject>
+ (instancetype)sharedInstance;
@property(nonatomic, readonly) id<FCAdsAudio> audioVideoManager;
@property(nonatomic, readonly) id<FCAdsRequestConfiguration> requestConfiguration;
@end

static inline BOOL FCPrepareSettingsAds(void) {
  if (![NSThread isMainThread]) return NO;

  Class<FCAdsSDK> sdk = NSClassFromString(@"GADMobileAds");
  if (![sdk respondsToSelector:@selector(sharedInstance)]) return NO;
  id<FCAdsSDK> ads = [sdk sharedInstance];
  if (![ads respondsToSelector:@selector(audioVideoManager)] ||
      ![ads respondsToSelector:@selector(requestConfiguration)]) return NO;

  id<FCAdsAudio> audio = ads.audioVideoManager;
  id<FCAdsRequestConfiguration> config = ads.requestConfiguration;
  if (![audio respondsToSelector:@selector(setAudioSessionIsApplicationManaged:)] ||
      ![audio respondsToSelector:@selector(audioSessionIsApplicationManaged)] ||
      ![config respondsToSelector:@selector(setCoarseLocationCollectionEnabled:)] ||
      ![config respondsToSelector:@selector(coarseLocationCollectionEnabled)]) return NO;

  // 광고 동영상이 벨소리의 AVAudioSession 설정을 바꾸지 않도록 한다.
  audio.audioSessionIsApplicationManaged = YES;
  config.coarseLocationCollectionEnabled = NO;
  return audio.audioSessionIsApplicationManaged && !config.coarseLocationCollectionEnabled;
}
