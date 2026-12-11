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

// دالة لتوليد عنوان IP عشوائي جديد في كل استدعاء
static NSString *generateRandomIP(void) {
    int thirdOctet = (int)arc4random_uniform(256);
    int fourthOctet = (int)arc4random_uniform(256);
    return [NSString stringWithFormat:@"172.59.%d.%d", thirdOctet, fourthOctet];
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
    NSArray<NSString *> *versions = @[@"17.5.1", @"17.6", @"17.6.1", @"18.0", @"18.1"];
    return versions[arc4random_uniform((uint32_t)versions.count)];
}

// دالة مركزية لتعديل الطلب بحقن IP عشوائي والترويسات الأربعة العشوائية لكل طلب
static NSURLRequest *modifyRequest(NSURLRequest *request) {
    if (!request) return nil;

    NSMutableURLRequest *mutableReq = [request mutableCopy];
    if (!mutableReq) return request;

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

// حقن ترويسات IP في NSURLSessionConfiguration لضمان شمول الطلبات المبنية على هذا الإعداد
static void injectIPHeadersIntoConfiguration(NSURLSessionConfiguration *config) {
    if (!config) return;

    NSMutableDictionary *merged = [NSMutableDictionary dictionary];
    if ([config.HTTPAdditionalHeaders isKindOfClass:[NSDictionary class]]) {
        [merged addEntriesFromDictionary:config.HTTPAdditionalHeaders];
    }
    [merged addEntriesFromDictionary:generateRandomIPHeaders()];
    [merged addEntriesFromDictionary:generateRandomCustomHeaders()];
    config.HTTPAdditionalHeaders = merged;
}

#pragma mark - تنظيف Keychain / Files / NSUserDefaults / App Groups

// 1. حذف جميع عناصر Keychain المتاحة للتطبيق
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

// 2. حذف محتويات مجلد محدد مع الإبقاء على المجلد نفسه لتجنب أخطاء النظام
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

// 3. حذف جميع ملفات التطبيق الرئيسية (Documents, Library, tmp)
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

// 4. جمع معرفات App Groups المحتملة من Info.plist والقائمة اليدوية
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

// 5. حذف NSUserDefaults الخاص بالتطبيق وخاص بـ App Groups + ملفات App Groups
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

// الدالة المجمعة للتنظيف الكامل
static void wipeAllAppData(void) {
    @autoreleasepool {
        NSString *bundleID = [[NSBundle mainBundle] bundleIdentifier];
        if (!bundleID || [bundleID isEqualToString:@"com.apple.springboard"]) {
            return;
        }
        wipeKeychain();
        wipeAppFiles();
        wipeUserDefaultsAndAppGroups();
    }
}

%ctor {
    // 1. مسح فوري قبل لحظة الإطلاق
    wipeAllAppData();

    // 2. مسح أيضاً في كل مرة يعود فيها التطبيق للنشاط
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
    return %orig(url);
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
