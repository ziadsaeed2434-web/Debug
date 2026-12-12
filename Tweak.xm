#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <AdSupport/AdSupport.h>
#import <Security/Security.h>

// أضف أي App Group IDs إضافية هنا يدوياً إذا لم تكن مذكورة في Info.plist
static NSArray<NSString *> *extraAppGroups(void) {
    return @[
        // @"group.com.example.app"
    ];
}

// قائمة ترويسات IP المستخدمة
static NSArray<NSString *> *ipHeaderNames(void) {
    return @[
        @"X-Forwarded-For",
        @"Client-IP",
        @"X-Real-IP",
        @"True-Client-IP",
        @"X-Cluster-Client-IP"
    ];
}

// دالة لتوليد UUID عشوائي جديد في كل استدعاء
static NSUUID *generateRandomUUID(void) {
    return [NSUUID UUID];
}

// توليد UUID بأحرف كبيرة (مطابق لصيغة app-session-id و install-id)
static NSString *generateUpperUUIDString(void) {
    return [[[NSUUID UUID] UUIDString] uppercaseString];
}

// توليد UUID بأحرف صغيرة (مطابق لصيغة x-hubble-entity-id)
static NSString *generateLowerUUIDString(void) {
    return [[[NSUUID UUID] UUIDString] lowercaseString];
}

// توليد معرف جهاز ثابت الصيغة من 32 حرفاً سداسياً عشرياً صغيراً (مطابق لصيغة persistent-device-id)
static NSString *generateRandomPersistentDeviceID(void) {
    NSMutableString *hex = [NSMutableString stringWithCapacity:32];
    for (int i = 0; i < 32; i++) {
        uint32_t nibble = arc4random_uniform(16);
        [hex appendFormat:@"%x", nibble];
    }
    return [hex copy];
}

// توليد funnel-session-id من 32 حرفاً سداسياً عشرياً صغيراً (مطابق لصيغة cfd790a087e2465998da34027dcea468)
static NSString *generateRandomFunnelSessionID(void) {
    NSMutableString *hex = [NSMutableString stringWithCapacity:32];
    for (int i = 0; i < 32; i++) {
        uint32_t nibble = arc4random_uniform(16);
        [hex appendFormat:@"%x", nibble];
    }
    return [hex copy];
}

// دالة لتوليد عنوان IP عشوائي جديد في كل استدعاء
static NSString *generateRandomIP(void) {
    int thirdOctet = (int)arc4random_uniform(256);
    int fourthOctet = (int)arc4random_uniform(256);
    return [NSString stringWithFormat:@"190.87.%d.%d", thirdOctet, fourthOctet];
}

// دالة لتوليد قاموس ترويسات IP عشوائي جديد
static NSDictionary<NSString *, NSString *> *generateRandomIPHeaders(void) {
    NSString *randomIP = generateRandomIP();
    NSMutableDictionary<NSString *, NSString *> *headers = [NSMutableDictionary dictionary];
    for (NSString *header in ipHeaderNames()) {
        headers[header] = randomIP;
    }
    return [headers copy];
}

// دالة لتوليد الترويسات المخصصة العشوائية في كل طلب
static NSDictionary<NSString *, NSString *> *generateRandomCustomHeaders(void) {
    return @{
        @"app-session-id": generateUpperUUIDString(),
        @"install-id": generateUpperUUIDString(),
        @"persistent-device-id": generateRandomPersistentDeviceID(),
        @"funnel-session-id": generateRandomFunnelSessionID(),
        @"x-hubble-entity-id": generateLowerUUIDString()
    };
}

// دالة لتوليد اسم جهاز عشوائي في كل استدعاء
static NSString *generateRandomDeviceName(void) {
    NSArray<NSString *> *prefixes = @[@"iPhone", @"iPad", @"Device", @"Phone"];
    NSString *prefix = prefixes[arc4random_uniform((uint32_t)prefixes.count)];
    return [NSString stringWithFormat:@"%@-%04X", prefix, arc4random_uniform(0xFFFF)];
}

// دالة لتوليد إصدار نظام عشوائي في كل استدعاء
static NSString *generateRandomSystemVersion(void) {
    NSArray<NSString *> *versions = @[@"17.5.1", @"17.6", @"17.6.1", @"18.0", @"18.0.1", @"18.1", @"18.1.1", @"18.2", @"18.3", @"18.4"];
    return versions[arc4random_uniform((uint32_t)versions.count)];
}

#pragma mark - إصدار التطبيق و User-Agent (لا نهائي وغير مكرر)

static NSString *generateRandomAppShortVersion(void) {
    uint32_t major = 17;
    uint32_t minor = 30 + arc4random_uniform(18); // 17.30 .. 17.47
    uint32_t patchRoll = arc4random_uniform(10);
    if (patchRoll < 6) {
        return [NSString stringWithFormat:@"%u.%u.0", major, minor];
    } else if (patchRoll < 9) {
        return [NSString stringWithFormat:@"%u.%u.1", major, minor];
    } else {
        return [NSString stringWithFormat:@"%u.%u.2", major, minor];
    }
}

static NSString *generateRandomAppBuildNumber(void) {
    return [NSString stringWithFormat:@"%u", 1000 + arc4random_uniform(9000)];
}

static NSString *buildCandidateUserAgent(void) {
    NSArray<NSString *> *appNames = @[
        @"Tinder"
    ];

    NSArray<NSString *> *deviceTypes = @[
        @"iPhone",
        @"iPad"
    ];

    NSArray<NSString *> *iosVersions = @[
        @"17.5.1", @"17.6", @"17.6.1",
        @"18.0", @"18.0.1", @"18.1", @"18.1.1", @"18.2", @"18.3", @"18.4"
    ];

    NSArray<NSString *> *scales = @[
        @"2.00",
        @"3.00"
    ];

    NSString *appName = appNames[arc4random_uniform((uint32_t)appNames.count)];
    NSString *deviceType = deviceTypes[arc4random_uniform((uint32_t)deviceTypes.count)];
    NSString *osVer = iosVersions[arc4random_uniform((uint32_t)iosVersions.count)];
    NSString *scale = scales[arc4random_uniform((uint32_t)scales.count)];

    NSString *shortVer = generateRandomAppShortVersion();
    NSArray<NSString *> *parts = [shortVer componentsSeparatedByString:@"."];
    NSString *appMajor = parts.count > 0 ? parts[0] : @"17";
    NSString *appMinor = parts.count > 1 ? parts[1] : @"44";
    NSString *buildNum = generateRandomAppBuildNumber();

    return [NSString stringWithFormat:@"%@/%@.%@.%@ (%@; iOS %@; Scale/%@)",
            appName, appMajor, appMinor, buildNum, deviceType, osVer, scale];
}

static NSString *generateUniqueUserAgent(void) {
    static dispatch_queue_t uaQueue = nil;
    static NSMutableSet<NSString *> *seenSet = nil;
    static NSMutableArray<NSString *> *seenOrder = nil;
    static const NSUInteger kMaxHistory = 2048;

    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        uaQueue = dispatch_queue_create("com.tweak.unique.useragent.queue", DISPATCH_QUEUE_SERIAL);
        seenSet = [NSMutableSet setWithCapacity:kMaxHistory];
        seenOrder = [NSMutableArray arrayWithCapacity:kMaxHistory];
    });

    __block NSString *result = nil;
    dispatch_sync(uaQueue, ^{
        for (int attempt = 0; attempt < 64; attempt++) {
            NSString *candidate = buildCandidateUserAgent();
            if (![seenSet containsObject:candidate]) {
                result = candidate;
                break;
            }
        }

        if (!result) {
            [seenSet removeAllObjects];
            [seenOrder removeAllObjects];
            result = buildCandidateUserAgent();
        }

        if (seenOrder.count >= kMaxHistory) {
            NSString *oldest = seenOrder.firstObject;
            [seenOrder removeObjectAtIndex:0];
            if (oldest) {
                [seenSet removeObject:oldest];
            }
        }
        [seenOrder addObject:result];
        [seenSet addObject:result];
    });

    return result;
}

// دالة مركزية لتعديل الطلب بحقن User-Agent فريد + IP عشوائي + الترويسات المخصصة لكل طلب
static NSURLRequest *modifyRequest(NSURLRequest *request) {
    if (!request) return nil;

    NSMutableURLRequest *mutableReq = [request mutableCopy];
    if (!mutableReq) return request;

    [mutableReq setValue:generateUniqueUserAgent() forHTTPHeaderField:@"User-Agent"];

    NSDictionary<NSString *, NSString *> *ipHeaders = generateRandomIPHeaders();
    [ipHeaders enumerateKeysAndObjectsUsingBlock:^(NSString * _Nonnull header, NSString * _Nonnull val, BOOL * _Nonnull stop) {
        [mutableReq setValue:val forHTTPHeaderField:header];
    }];

    NSDictionary<NSString *, NSString *> *customHeaders = generateRandomCustomHeaders();
    [customHeaders enumerateKeysAndObjectsUsingBlock:^(NSString * _Nonnull header, NSString * _Nonnull val, BOOL * _Nonnull stop) {
        [mutableReq setValue:val forHTTPHeaderField:header];
    }];

    return [mutableReq copy];
}

// حقن ترويسات IP والترويسات المخصصة و User-Agent في NSURLSessionConfiguration
static void injectIPHeadersIntoConfiguration(NSURLSessionConfiguration *config) {
    if (!config) return;

    // تعطيل الكاش على مستوى الإعدادات قدر الإمكان
    config.URLCache = nil;
    config.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;

    NSMutableDictionary *merged = [NSMutableDictionary dictionary];
    if ([config.HTTPAdditionalHeaders isKindOfClass:[NSDictionary class]]) {
        [merged addEntriesFromDictionary:config.HTTPAdditionalHeaders];
    }
    merged[@"User-Agent"] = generateUniqueUserAgent();
    [merged addEntriesFromDictionary:generateRandomIPHeaders()];
    [merged addEntriesFromDictionary:generateRandomCustomHeaders()];
    config.HTTPAdditionalHeaders = merged;
}

#pragma mark - تنظيف Keychain / Files / NSUserDefaults / App Groups / Network Cache

static void wipeKeychain(void) {
    NSArray<id> *secClasses = @[
        (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecClassInternetPassword,
        (__bridge id)kSecClassCertificate,
        (__bridge id)kSecClassKey,
        (__bridge id)kSecClassIdentity
    ];

    for (id secClass in secClasses) {
        NSDictionary *query = @{ (__bridge id)kSecClass: secClass };
        SecItemDelete((__bridge CFDictionaryRef)query);
    }
}

static void wipeDirectoryContents(NSURL *dirURL) {
    if (!dirURL) return;
    NSFileManager *fm = [NSFileManager defaultManager];
    BOOL isDir = NO;
    if (![fm fileExistsAtPath:dirURL.path isDirectory:&isDir] || !isDir) return;

    NSError *err = nil;
    NSArray<NSString *> *items = [fm contentsOfDirectoryAtPath:dirURL.path error:&err];
    if (err || !items) return;

    for (NSString *item in items) {
        NSURL *itemURL = [dirURL URLByAppendingPathComponent:item];
        [fm removeItemAtURL:itemURL error:nil];
    }
}

static void wipeAppFiles(void) {
    NSFileManager *fm = [NSFileManager defaultManager];

    NSArray<NSURL *> *docURLs = [fm URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask];
    if (docURLs.firstObject) wipeDirectoryContents(docURLs.firstObject);

    NSArray<NSURL *> *libURLs = [fm URLsForDirectory:NSLibraryDirectory inDomains:NSUserDomainMask];
    if (libURLs.firstObject) wipeDirectoryContents(libURLs.firstObject);

    NSString *tmpPath = NSTemporaryDirectory();
    if (tmpPath.length > 0) {
        wipeDirectoryContents([NSURL fileURLWithPath:tmpPath isDirectory:YES]);
    }
}

static NSSet<NSString *> *collectAppGroupIDs(void) {
    NSMutableSet<NSString *> *groups = [NSMutableSet setWithArray:extraAppGroups()];

    NSDictionary *info = [[NSBundle mainBundle] infoDictionary];
    for (id key in info) {
        if ([key isKindOfClass:[NSString class]]) {
            NSString *k = (NSString *)key;
            if ([k hasPrefix:@"group."]) {
                [groups addObject:k];
            }
        }
        id val = info[key];
        if ([val isKindOfClass:[NSString class]] && [(NSString *)val hasPrefix:@"group."]) {
            [groups addObject:(NSString *)val];
        } else if ([val isKindOfClass:[NSArray class]]) {
            for (id item in (NSArray *)val) {
                if ([item isKindOfClass:[NSString class]] && [(NSString *)item hasPrefix:@"group."]) {
                    [groups addObject:(NSString *)item];
                }
            }
        }
    }
    return groups;
}

static void wipeUserDefaultsAndAppGroups(void) {
    NSString *bundleID = [[NSBundle mainBundle] bundleIdentifier];
    if (bundleID.length > 0) {
        [[NSUserDefaults standardUserDefaults] removePersistentDomainForName:bundleID];
    }

    NSDictionary *dict = [[NSUserDefaults standardUserDefaults] dictionaryRepresentation];
    for (NSString *key in dict) {
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:key];
    }
    [[NSUserDefaults standardUserDefaults] synchronize];

    NSFileManager *fm = [NSFileManager defaultManager];
    NSSet<NSString *> *groupIDs = collectAppGroupIDs();

    for (NSString *groupID in groupIDs) {
        [[NSUserDefaults standardUserDefaults] removePersistentDomainForName:groupID];
        NSUserDefaults *groupDefaults = [[NSUserDefaults alloc] initWithSuiteName:groupID];
        if (groupDefaults) {
            NSDictionary *gDict = [groupDefaults dictionaryRepresentation];
            for (NSString *gKey in gDict) {
                [groupDefaults removeObjectForKey:gKey];
            }
            [groupDefaults synchronize];
        }

        NSURL *containerURL = [fm containerURLForSecurityApplicationGroupIdentifier:groupID];
        if (containerURL) {
            wipeDirectoryContents(containerURL);
        }
    }
}

static void wipeNetworkCacheAndState(void) {
    [[NSURLCache sharedURLCache] removeAllCachedResponses];
    [NSURLCache setSharedURLCache:[[NSURLCache alloc] initWithMemoryCapacity:0 diskCapacity:0 diskPath:nil]];

    NSHTTPCookieStorage *cookieStorage = [NSHTTPCookieStorage sharedHTTPCookieStorage];
    NSArray<NSHTTPCookie *> *cookies = [cookieStorage.cookies copy];
    for (NSHTTPCookie *cookie in cookies) {
        [cookieStorage deleteCookie:cookie];
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray<NSString *> *networkSubpaths = @[
        @"Caches",
        @"Cookies",
        @"HTTPStorages",
        @"WebKit",
        @"com.apple.nsurlsessiond",
        @"NSURLSession"
    ];

    NSMutableArray<NSURL *> *baseDirs = [NSMutableArray array];
    NSArray<NSURL *> *libURLs = [fm URLsForDirectory:NSLibraryDirectory inDomains:NSUserDomainMask];
    if (libURLs.firstObject) {
        [baseDirs addObject:libURLs.firstObject];
    }

    NSString *tmpPath = NSTemporaryDirectory();
    if (tmpPath.length > 0) {
        [baseDirs addObject:[NSURL fileURLWithPath:tmpPath isDirectory:YES]];
    }

    for (NSString *groupID in collectAppGroupIDs()) {
        NSURL *containerURL = [fm containerURLForSecurityApplicationGroupIdentifier:groupID];
        if (containerURL) {
            [baseDirs addObject:containerURL];
            [baseDirs addObject:[containerURL URLByAppendingPathComponent:@"Library" isDirectory:YES]];
        }
    }

    for (NSURL *baseDir in baseDirs) {
        for (NSString *sub in networkSubpaths) {
            NSURL *targetDir = [baseDir URLByAppendingPathComponent:sub isDirectory:YES];
            wipeDirectoryContents(targetDir);
        }
    }
}

static void wipeAllAppData(void) {
    @autoreleasepool {
        NSString *bundleID = [[NSBundle mainBundle] bundleIdentifier];
        if (!bundleID || [bundleID isEqualToString:@"com.apple.springboard"]) {
            return;
        }
        wipeNetworkCacheAndState();
        wipeKeychain();
        wipeAppFiles();
        wipeUserDefaultsAndAppGroups();
        wipeNetworkCacheAndState();
    }
}

%ctor {
    wipeAllAppData();

    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                      object:nil
                                                       queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification *note) {
        wipeAllAppData();
    }];
}

#pragma mark - IDFA Hook (يتغير في كل استدعاء)

%hook ASIdentifierManager

- (NSUUID *)advertisingIdentifier {
    return generateRandomUUID();
}

- (BOOL)isAdvertisingTrackingEnabled {
    return arc4random_uniform(2) == 1;
}

%end

#pragma mark - IDFV & Device Hook (يتغير في كل استدعاء)

%hook UIDevice

- (NSUUID *)identifierForVendor {
    return generateRandomUUID();
}

- (NSString *)name {
    return generateRandomDeviceName();
}

- (NSString *)systemVersion {
    return generateRandomSystemVersion();
}

%end

#pragma mark - NSBundle Hook (تغيير إصدار التطبيق ورقم البناء)

%hook NSBundle

- (id)objectForInfoDictionaryKey:(NSString *)key {
    if (self == [NSBundle mainBundle]) {
        if ([key isEqualToString:@"CFBundleShortVersionString"]) {
            return generateRandomAppShortVersion();
        }
        if ([key isEqualToString:@"CFBundleVersion"]) {
            return generateRandomAppBuildNumber();
        }
    }
    return %orig;
}

- (NSDictionary<NSString *, id> *)infoDictionary {
    NSDictionary<NSString *, id> *origDict = %orig;
    if (self == [NSBundle mainBundle] && [origDict isKindOfClass:[NSDictionary class]]) {
        NSMutableDictionary<NSString *, id> *dict = [origDict mutableCopy];
        dict[@"CFBundleShortVersionString"] = generateRandomAppShortVersion();
        dict[@"CFBundleVersion"] = generateRandomAppBuildNumber();
        return dict;
    }
    return origDict;
}

%end

#pragma mark - NSURLSessionConfiguration Hook

%hook NSURLSessionConfiguration

+ (NSURLSessionConfiguration *)defaultSessionConfiguration {
    NSURLSessionConfiguration *config = %orig;
    injectIPHeadersIntoConfiguration(config);
    return config;
}

+ (NSURLSessionConfiguration *)ephemeralSessionConfiguration {
    NSURLSessionConfiguration *config = %orig;
    injectIPHeadersIntoConfiguration(config);
    return config;
}

+ (NSURLSessionConfiguration *)backgroundSessionConfigurationWithIdentifier:(NSString *)identifier {
    NSURLSessionConfiguration *config = %orig;
    injectIPHeadersIntoConfiguration(config);
    return config;
}

%end

#pragma mark - NSURLSession Hook (قيم عشوائية لكل طلب)

%hook NSURLSession

+ (NSURLSession *)sessionWithConfiguration:(NSURLSessionConfiguration *)configuration {
    injectIPHeadersIntoConfiguration(configuration);
    return %orig(configuration);
}

+ (NSURLSession *)sessionWithConfiguration:(NSURLSessionConfiguration *)configuration
                                  delegate:(id<NSURLSessionDelegate>)delegate
                             delegateQueue:(NSOperationQueue *)queue {
    injectIPHeadersIntoConfiguration(configuration);
    return %orig(configuration, delegate, queue);
}

- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request {
    return %orig(modifyRequest(request));
}

- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request
                             completionHandler:(void (^)(NSData * _Nullable data,
                                                         NSURLResponse * _Nullable response,
                                                         NSError * _Nullable error))completionHandler {
    return %orig(modifyRequest(request), completionHandler);
}

- (NSURLSessionDataTask *)dataTaskWithURL:(NSURL *)url {
    if (!url) return %orig(url);
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    return [self dataTaskWithRequest:modifyRequest(req)];
}

- (NSURLSessionUploadTask *)uploadTaskWithRequest:(NSURLRequest *)request fromData:(NSData *)bodyData {
    return %orig(modifyRequest(request), bodyData);
}

- (NSURLSessionUploadTask *)uploadTaskWithRequest:(NSURLRequest *)request
                                         fromData:(NSData *)bodyData
                                completionHandler:(void (^)(NSData * _Nullable data,
                                                            NSURLResponse * _Nullable response,
                                                            NSError * _Nullable error))completionHandler {
    return %orig(modifyRequest(request), bodyData, completionHandler);
}

- (NSURLSessionUploadTask *)uploadTaskWithRequest:(NSURLRequest *)request fromFile:(NSURL *)fileURL {
    return %orig(modifyRequest(request), fileURL);
}

- (NSURLSessionUploadTask *)uploadTaskWithRequest:(NSURLRequest *)request
                                         fromFile:(NSURL *)fileURL
                                completionHandler:(void (^)(NSData * _Nullable data,
                                                            NSURLResponse * _Nullable response,
                                                            NSError * _Nullable error))completionHandler {
    return %orig(modifyRequest(request), fileURL, completionHandler);
}

- (NSURLSessionDownloadTask *)downloadTaskWithRequest:(NSURLRequest *)request {
    return %orig(modifyRequest(request));
}

- (NSURLSessionDownloadTask *)downloadTaskWithRequest:(NSURLRequest *)request
                                           completionHandler:(void (^)(NSURL * _Nullable location,
                                                                       NSURLResponse * _Nullable response,
                                                                       NSError * _Nullable error))completionHandler {
    return %orig(modifyRequest(request), completionHandler);
}

%end
