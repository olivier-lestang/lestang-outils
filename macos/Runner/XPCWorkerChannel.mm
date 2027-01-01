/* The native macOS worker channel (lot 597). The Dart side of the app
   keeps a thin fail-closed client; this translation unit owns the real
   route: the transient PowerBox bookmark of the document, the production
   runJob call on the documents XPC service, and the bitmap bytes of the
   supervised render job riding the reply. There is no in-process or Dart
   fallback anywhere on the route. */
#import "XPCWorkerChannel.h"
#import <Cocoa/Cocoa.h>

// The remote protocol mirrors the @objc selectors of the
// XPCWorkerServiceProtocol of the documents service: ping, probe and
// runJob with a reply block. NSXPCInterface walks the selectors and the
// reply signatures, so the channel keeps its own declaration and never
// reaches into the Swift declarations of the service target.
@protocol XPCWorkerChannelRemote <NSObject>
- (void)pingWithReply:(void (^)(NSDictionary *))reply;
- (void)probe:(NSDictionary *)request reply:(void (^)(NSDictionary *))reply;
- (void)runJob:(NSDictionary *)request reply:(void (^)(NSDictionary *))reply;
@end

static NSString *const kXPCDocumentsServiceName =
    @"com.example.lestangOutils.DocumentsXPC";
static NSString *const kXPCChannelName = @"macos_worker";
static NSString *const kXPCChannelJobId = @"channel-render";
static NSString *const kXPCChannelReadJobId = @"channel-read";
static const NSInteger kXPCChannelMaxInputBytes = 268435456;
static const NSInteger kXPCChannelMaxOutputBytes = 33554432;
static const NSTimeInterval kXPCChannelTimeout = 40.0;

// The synchronous documents job call of the channel. The connection is
// created per call, invalidated when the answer or the timeout arrives,
// and a missing answer is always an error, never a fallback.
static NSDictionary *XPCChannelCallRunJob(NSDictionary *request,
                                         NSString * _Nullable * _Nullable error) {
  NSXPCConnection *connection =
      [[NSXPCConnection alloc] initWithServiceName:kXPCDocumentsServiceName];
  NSXPCInterface *interface =
      [NSXPCInterface interfaceWithProtocol:@protocol(XPCWorkerChannelRemote)];
  connection.remoteObjectInterface = interface;
  [connection resume];
  dispatch_semaphore_t done = dispatch_semaphore_create(0);
  __block NSDictionary *answer = nil;
  __block NSString *transportError = nil;
  id proxy = [connection
      remoteObjectProxyWithErrorHandler:^(NSError *xpcError) {
        transportError = xpcError.localizedDescription;
        dispatch_semaphore_signal(done);
      }];
  [(id<XPCWorkerChannelRemote>)proxy runJob:request
                                       reply:^(NSDictionary *response) {
                                         answer = response;
                                         dispatch_semaphore_signal(done);
                                       }];
  const long timedOut =
      dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW,
                                                   (int64_t)(kXPCChannelTimeout *
                                                             NSEC_PER_SEC)));
  [connection invalidate];
  if (answer == nil) {
    if (error != NULL) {
      *error = timedOut != 0
          ? @"the documents XPC service did not answer in time"
          : [NSString stringWithFormat:@"the XPC transport failed: %@",
             transportError != nil ? transportError : @"unknown error"];
    }
    return nil;
  }
  return answer;
}

// Lot 609: the crop of the visible area ( ADR 0017 ): the render ask of
// the stage clips the raster to the window. The crop is four
// display-point numbers ( x, y, width, height ), each zero or more and
// finite; anything else answers the invalid request. A NaN or an
// infinity fails the range test on its own ( NaN never passes >= ),
// no isfinite walk needs to ride here.
static BOOL XPCChannelCropIsValid(id crop) {
  if (![crop isKindOfClass:[NSArray class]] ||
      [(NSArray *)crop count] != 4) {
    return NO;
  }
  for (id v in (NSArray *)crop) {
    if (![v isKindOfClass:[NSNumber class]]) {
      return NO;
    }
    const double d = [(NSNumber *)v doubleValue];
    if (!(d >= 0 && d <= 100000)) {
      return NO;
    }
  }
  return YES;
}

// The render entry shared by the method channel handler and the CI probe:
// the exact route of the Flutter door answers the measured response of the
// supervised job, with the bitmap bytes when the render succeeds. Lot 598:
// the annotations flag rides beside page and dpi, true draws the baked
// annotations of the page through FPDF_ANNOT, false keeps the bare page.
// Lot 599: the opening secret of a password-open document rides the ask,
// the service carries it to the per-job password file of the worker.
// Lot 609: the crop of the visible area rides the ask ( ADR 0017 ),
// null keeps the whole page of the earlier lots.
static NSDictionary *XPCChannelRenderDocument(NSString *path,
                                              NSInteger page,
                                              NSInteger dpi,
                                              double scale,
                                              BOOL annotations,
                                              NSArray * _Nullable crop,
                                              NSString * _Nullable password,
                                              NSString * _Nullable * _Nullable error) {
  if (error != NULL) *error = nil;
  if (path == nil || path.length == 0) {
    if (error != NULL) *error = @"the document path is empty";
    return nil;
  }
  if (page < 1 || page > 10000 || dpi < 10 || dpi > 1200) {
    if (error != NULL) {
      *error = @"the render params are outside the accepted ranges";
    }
    return nil;
  }
  // Zero keeps the integer dpi road. A raw crop carries its exact
  // double scale instead; NaN and infinity fail the range test.
  if (scale != 0.0 && !(scale >= 0.01 && scale <= 100.0)) {
    if (error != NULL) *error = @"the exact scale is outside the accepted range";
    return nil;
  }
  if (scale != 0.0 && crop == nil) {
    if (error != NULL) *error = @"the exact scale requires a crop";
    return nil;
  }
  if (password != nil && password.length > 1024) {
    if (error != NULL) {
      *error = @"the password exceeds the accepted size";
    }
    return nil;
  }
  if (crop != nil && !XPCChannelCropIsValid(crop)) {
    if (error != NULL) {
      *error = @"crop must be four numbers";
    }
    return nil;
  }
  NSURL *documentURL = [NSURL fileURLWithPath:path];
  // The document claim of the app: the sandboxed process holds the scope
  // of the user grant, the transient bookmark hands it to the service.
  if (![documentURL startAccessingSecurityScopedResource]) {
    if (error != NULL) *error = @"the document security scope was denied";
    return nil;
  }
  NSError *bookmarkError = nil;
  NSData *bookmark = [documentURL
      bookmarkDataWithOptions:0
      includingResourceValuesForKeys:nil
      relativeToURL:nil
               error:&bookmarkError];
  [documentURL stopAccessingSecurityScopedResource];
  if (bookmark == nil) {
    if (error != NULL) {
      *error = [NSString stringWithFormat:@"the bookmark could not be created: %@",
               bookmarkError.localizedDescription];
    }
    return nil;
  }
  // Lot 609: the crop of the visible area rides the params of the job
  // when the ask carries one ( ADR 0017 ), the worker clips the raster
  // to the window of the stage.
  NSMutableDictionary *renderParams = [NSMutableDictionary
      dictionaryWithDictionary:@{
        @"page" : @(page),
        @"dpi" : @(dpi),
        @"annotations" : @(annotations)
      }];
  if (scale != 0.0) {
    renderParams[@"scale"] = @(scale);
  }
  if (crop != nil) {
    renderParams[@"crop"] = crop;
  }
  NSDictionary *request = @{
    @"jobId" : kXPCChannelJobId,
    @"role" : @"render",
    @"bookmark" : bookmark,
    @"params" : renderParams,
    @"limits" : @{
      @"maxInputBytes" : @(kXPCChannelMaxInputBytes),
      @"maxOutputBytes" : @(kXPCChannelMaxOutputBytes)
    },
    @"includeOutput" : @YES
  };
  // Lot 599: the opening secret rides the request only when the ask
  // carries one, the service walks it into the per-job password file.
  NSMutableDictionary *mutableRequest = [request mutableCopy];
  if (password != nil && password.length > 0) {
    mutableRequest[@"password"] = password;
  }
  NSString * _Nullable callError = nil;
  NSDictionary *response = XPCChannelCallRunJob(mutableRequest, &callError);
  if (response == nil) {
    if (error != NULL) *error = callError;
    return nil;
  }
  NSMutableDictionary *answer = [NSMutableDictionary dictionary];
  answer[@"ok"] = [response objectForKey:@"ok"] != nil
      ? [response objectForKey:@"ok"]
      : @NO;
  for (NSString *key in @[
    @"backend", @"errorCode", @"message", @"outputBytes", @"outputWidthPx",
    @"outputHeightPx", @"outputBitmapHeader", @"outputPixelFormat",
    @"outputOrientation", @"outputStrideBytes"
  ]) {
    id value = [response objectForKey:key];
    if (value != nil) {
      [answer setObject:value forKey:key];
    }
  }
  NSData *bitmap = [response objectForKey:@"outputData"];
  if ([answer[@"ok"] boolValue] && bitmap != nil) {
    answer[@"bitmapBytes"] = bitmap;
  }
  return answer;
}

// The read entry of the channel (lot 600, the page text of lot 601, the
// search of lot 602, the trust scan of lot 603): the document reads
// answer the same supervised documents job, the outline, the links, the
// page text, the search hits or the trust scan of the named kind. Lot
// 605: the signatures kind joins them, it walks the raw signature
// dictionaries with its trusted fingerprints. Lot 611: the pages kind
// joins them, it answers the open ask of the facade with the page
// count, the page sizes and the crypt report of the document. The JSON of the worker output rides the reply
// as a parsed dictionary, a refusal of the transport or of the job is
// always an error, never a fallback to any in-process read.
static NSDictionary *XPCChannelReadDocument(NSString *path,
                                            NSString *kind,
                                            NSNumber * _Nullable page,
                                            NSString * _Nullable query,
                                            NSArray<NSString *> * _Nullable trusted,
                                            NSString * _Nullable password,
                                            NSString * _Nullable * _Nullable error) {
  if (error != NULL) *error = nil;
  if (path == nil || path.length == 0) {
    if (error != NULL) *error = @"the document path is empty";
    return nil;
  }
  if (kind == nil || (![kind isEqualToString:@"outline"] &&
                      ![kind isEqualToString:@"links"] &&
                      ![kind isEqualToString:@"text"] &&
                      ![kind isEqualToString:@"search"] &&
                      ![kind isEqualToString:@"docinfo"] &&
                      ![kind isEqualToString:@"signatures"] &&
                      ![kind isEqualToString:@"pages"])) {
    if (error != NULL) *error = @"the read kind must be outline, links, text, search, docinfo, signatures or pages";
    return nil;
  }
  // Lot 601: the text kind names its page, the strict integer of the
  // render parser; the structure kinds keep refusing it. Lot 602: the
  // search kind names its query, one strict string of the password
  // bound without a quote, a backslash or a control character; the
  // the page kinds keep refusing it. Lot 603: the docinfo kind names the
  // trust scan, no page and no query rides it, the structure kinds
  // answer it the same refusal. Lot 605: the signatures kind names the
  // signature read, the trusted fingerprints ride it alone, a strict
  // list of at most 64 lowercase hex strings of 64 characters.
  // Lot 611: the pages kind names the open ask alone, the page, the
  // query and the trusted list keep refusing it below, so the kinds of
  // the read stay isolated.
  if ([kind isEqualToString:@"text"]) {
    if (page == nil || page.integerValue < 1 || page.integerValue > 10000 ||
        ![page isKindOfClass:[NSNumber class]]) {
      if (error != NULL) {
        *error = @"the text kind requires a page between 1 and 10000";
      }
      return nil;
    }
    if (query != nil) {
      if (error != NULL) *error = @"the text kind refuses a query";
      return nil;
    }
  } else if ([kind isEqualToString:@"search"]) {
    if (query == nil || query.length < 1 || query.length > 1024) {
      if (error != NULL) {
        *error = @"the search kind requires a query between 1 and 1024";
      }
      return nil;
    }
    unichar queryUnit = 0;
    for (NSUInteger qi = 0; qi < query.length; ++qi) {
      queryUnit = [query characterAtIndex:qi];
      if (queryUnit == 0x22 || queryUnit == 0x5C || queryUnit < 0x20) {
        if (error != NULL) {
          *error = @"the search kind refuses a quote, a backslash or a control character";
        }
        return nil;
      }
    }
    if (page != nil) {
      if (error != NULL) *error = @"the search kind refuses a page";
      return nil;
    }
  } else if ([kind isEqualToString:@"signatures"]) {
    // Lot 605: the signatures kind refuses the keys of the other
    // reads, the trusted list stays the strict hex of the signatures
    // kind alone.
    if (page != nil) {
      if (error != NULL) *error = @"the signatures kind refuses a page";
      return nil;
    }
    if (query != nil) {
      if (error != NULL) *error = @"the signatures kind refuses a query";
      return nil;
    }
    if (trusted != nil) {
      if (trusted.count > 64) {
        if (error != NULL) {
          *error = @"the trusted list stays inside 64 fingerprints";
        }
        return nil;
      }
      for (NSString *fp in trusted) {
        if (fp.length != 64) {
          if (error != NULL) {
            *error = @"the trusted fingerprints walk a list of lowercase hex strings of 64 characters";
          }
          return nil;
        }
        for (NSUInteger fi = 0; fi < fp.length; ++fi) {
          const unichar unit = [fp characterAtIndex:fi];
          if (!((unit >= '0' && unit <= '9') ||
                (unit >= 'a' && unit <= 'f'))) {
            if (error != NULL) {
              *error = @"the trusted fingerprints walk a list of lowercase hex strings of 64 characters";
            }
            return nil;
          }
        }
      }
    }
  } else if (page != nil) {
    if (error != NULL) *error = @"the structure kinds refuse a page";
    return nil;
  } else if (query != nil) {
    if (error != NULL) *error = @"the structure kinds refuse a query";
    return nil;
  } else if (trusted != nil) {
    if (error != NULL) *error = @"the structure kinds refuse a trusted list";
    return nil;
  }
  if (password != nil && password.length > 1024) {
    if (error != NULL) {
      *error = @"the password exceeds the accepted size";
    }
    return nil;
  }
  NSURL *documentURL = [NSURL fileURLWithPath:path];
  // The document claim of the app: the sandboxed process holds the scope
  // of the user grant, the transient bookmark hands it to the service.
  if (![documentURL startAccessingSecurityScopedResource]) {
    if (error != NULL) *error = @"the document security scope was denied";
    return nil;
  }
  NSError *bookmarkError = nil;
  NSData *bookmark = [documentURL
      bookmarkDataWithOptions:0
      includingResourceValuesForKeys:nil
      relativeToURL:nil
               error:&bookmarkError];
  [documentURL stopAccessingSecurityScopedResource];
  if (bookmark == nil) {
    if (error != NULL) {
      *error = [NSString stringWithFormat:@"the bookmark could not be created: %@",
               bookmarkError.localizedDescription];
    }
    return nil;
  }
  NSMutableDictionary *params = [@{@"kind" : kind} mutableCopy];
  if (page != nil) {
    params[@"page"] = page;
  }
  if (query != nil) {
    params[@"query"] = query;
  }
  if (trusted != nil) {
    params[@"trusted"] = trusted;
  }
  NSDictionary *request = @{
    @"jobId" : kXPCChannelReadJobId,
    @"role" : @"read",
    @"bookmark" : bookmark,
    @"params" : params,
    @"limits" : @{
      @"maxInputBytes" : @(kXPCChannelMaxInputBytes),
      @"maxOutputBytes" : @(kXPCChannelMaxOutputBytes)
    },
    @"includeOutput" : @YES
  };
  // Lot 599: the opening secret rides the request only when the ask
  // carries one, the service walks it into the per-job password file.
  NSMutableDictionary *mutableRequest = [request mutableCopy];
  if (password != nil && password.length > 0) {
    mutableRequest[@"password"] = password;
  }
  NSString * _Nullable callError = nil;
  NSDictionary *response = XPCChannelCallRunJob(mutableRequest, &callError);
  if (response == nil) {
    if (error != NULL) *error = callError;
    return nil;
  }
  NSMutableDictionary *answer = [NSMutableDictionary dictionary];
  answer[@"ok"] = [response objectForKey:@"ok"] != nil
      ? [response objectForKey:@"ok"]
      : @NO;
  for (NSString *key in @[
    @"backend", @"errorCode", @"message", @"outputBytes"
  ]) {
    id value = [response objectForKey:key];
    if (value != nil) {
      [answer setObject:value forKey:key];
    }
  }
  if (![answer[@"ok"] boolValue]) {
    return answer;
  }
  // The worker wrote the structure JSON into the plain output file, the
  // service carries the bytes back: the answer walks the native parse
  // and the shape check names the kind of the structure it read.
  NSData *structureData = [response objectForKey:@"outputData"];
  if (structureData == nil) {
    if (error != NULL) *error = @"the read job answered no structure";
    return nil;
  }
  id structure = [NSJSONSerialization JSONObjectWithData:structureData
                                                  options:0
                                                    error:nil];
  if (structure == nil || ![structure isKindOfClass:[NSDictionary class]]) {
    if (error != NULL) *error = @"the read job answered a malformed structure";
    return nil;
  }
  NSDictionary *structureMap = (NSDictionary *)structure;
  answer[@"kind"] = [structureMap objectForKey:@"kind"];
  answer[@"outline"] = [structureMap objectForKey:@"outline"];
  answer[@"links"] = [structureMap objectForKey:@"links"];
  // Lot 601: the page text answers its string and its character rects,
  // the facade shape check reads them beside the kind. Lot 602: the
  // search answers its hits the same way. Lot 603: the trust scan
  // answers its info map the same way. Lot 605: the signatures answer
  // their verdict list the same way.
  answer[@"text"] = [structureMap objectForKey:@"text"];
  answer[@"rects"] = [structureMap objectForKey:@"rects"];
  answer[@"hits"] = [structureMap objectForKey:@"hits"];
  answer[@"info"] = [structureMap objectForKey:@"info"];
  // Lot 605: the signatures answer their verdict list the same way.
  answer[@"signatures"] = [structureMap objectForKey:@"signatures"];
  // Lot 611: the pages kind answers the open ask of the facade, the
  // page count, the page sizes and the crypt report ride the same
  // shape check of the Dart door.
  answer[@"pages"] = [structureMap objectForKey:@"pages"];
  answer[@"sizes"] = [structureMap objectForKey:@"sizes"];
  answer[@"crypt"] = [structureMap objectForKey:@"crypt"];
  return answer;
}

// The registered channel of the engine. The static keeps the channel
// alive beside the messenger of the Flutter view controller.
static FlutterMethodChannel *gXPCWorkerChannel = nil;

@implementation XPCWorkerChannel

+ (void)registerWithMessenger:(id<FlutterBinaryMessenger>)messenger {
  if (messenger == nil) {
    return;
  }
  FlutterMethodChannel *channel =
      [FlutterMethodChannel methodChannelWithName:kXPCChannelName
                                    binaryMessenger:messenger];
  [channel
      setMethodCallHandler:^(FlutterMethodCall *call, FlutterResult result) {
        if ([call.method isEqualToString:@"ping"]) {
          result(@{
            @"ok" : @YES,
            @"backend" : @"macos_app_sandbox",
            @"channel" : kXPCChannelName
          });
          return;
        }
        if ([call.method isEqualToString:@"render"]) {
          NSDictionary *args = [call arguments];
          if (![args isKindOfClass:[NSDictionary class]]) {
            result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                       message:@"render expects a map of arguments"
                                       details:nil]);
            return;
          }
          NSString *path = args[@"path"];
          if (![path isKindOfClass:[NSString class]] || path.length == 0) {
            result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                       message:@"path is a required document string"
                                       details:nil]);
            return;
          }
          NSInteger page = 1;
          NSInteger dpi = 150;
          double scale = 0.0;
          BOOL annotations = NO;
          for (NSArray *spec in
               @[ @[ @"page", @1, @10000 ], @[ @"dpi", @10, @1200 ] ]) {
            NSString *key = spec[0];
            id value = args[key];
            if (value == nil) {
              continue;
            }
            if (![value isKindOfClass:[NSNumber class]]) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"the render params must be integers"
                                         details:nil]);
              return;
            }
            const NSInteger parsed = [(NSNumber *)value integerValue];
            const NSInteger lower = [spec[1] integerValue];
            const NSInteger upper = [spec[2] integerValue];
            if (parsed < lower || parsed > upper) {
              result([FlutterError
                  errorWithCode:@"macos_worker_invalid_request"
                         message:@"a render param is outside the accepted range"
                         details:nil]);
              return;
            }
            if ([key isEqualToString:@"page"]) {
              page = parsed;
            } else {
              dpi = parsed;
            }
          }
          // A raw crop carries the exact physical scale as a double.
          // Booleans are NSNumber too and never pass as a scale.
          id scaleValue = args[@"scale"];
          if (scaleValue != nil) {
            if (![scaleValue isKindOfClass:[NSNumber class]] ||
                CFGetTypeID((CFTypeRef)scaleValue) == CFBooleanGetTypeID()) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"scale must be a number"
                                         details:nil]);
              return;
            }
            scale = [(NSNumber *)scaleValue doubleValue];
            if (!(scale >= 0.01 && scale <= 100.0)) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"scale is outside the accepted range"
                                         details:nil]);
              return;
            }
          }
          // Lot 598: the annotations flag of the tile ask, a strict boolean
          // alone passes, anything else answers the invalid request.
          id annotValue = args[@"annotations"];
          if (annotValue != nil) {
            if (![annotValue isKindOfClass:[NSNumber class]] ||
                CFGetTypeID((CFTypeRef)annotValue) != CFBooleanGetTypeID()) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"annotations must be a boolean"
                                         details:nil]);
              return;
            }
            annotations = [(NSNumber *)annotValue boolValue];
          }
          // Lot 599: the opening secret of a password-open document rides
          // the ask when the document asked for one, a strict string
          // alone passes, anything else answers the invalid request.
          NSString *password = nil;
          id passwordValue = args[@"password"];
          if (passwordValue != nil) {
            if (![passwordValue isKindOfClass:[NSString class]]) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"password must be a string"
                                         details:nil]);
              return;
            }
            if ([passwordValue length] > 1024) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"the password exceeds the accepted size"
                                         details:nil]);
              return;
            }
            password = (NSString *)passwordValue;
          }
          // Lot 609: the crop of the visible area rides the ask of the
          // stage ( ADR 0017 ): four display-point numbers or nothing,
          // anything else answers the invalid request.
          NSArray *crop = nil;
          id cropValue = args[@"crop"];
          if (cropValue != nil) {
            if (!XPCChannelCropIsValid(cropValue)) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"crop must be four numbers"
                                         details:nil]);
              return;
            }
            crop = (NSArray *)cropValue;
          }
          if (scale != 0.0 && crop == nil) {
            result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                       message:@"scale requires a crop"
                                       details:nil]);
            return;
          }
          dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
            NSString * _Nullable callError = nil;
            NSDictionary *answer =
                XPCChannelRenderDocument(path, page, dpi, scale, annotations,
                                         crop, password, &callError);
            dispatch_async(dispatch_get_main_queue(), ^{
              if (answer == nil) {
                result([FlutterError
                    errorWithCode:@"macos_worker_failed"
                           message:callError != nil
                                      ? callError
                                      : @"the render channel refused the job"
                           details:nil]);
                return;
              }
              result(answer);
            });
          });
          return;
        }
        if ([call.method isEqualToString:@"read"]) {
          NSDictionary *args = [call arguments];
          if (![args isKindOfClass:[NSDictionary class]]) {
            result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                       message:@"read expects a map of arguments"
                                       details:nil]);
            return;
          }
          NSString *path = args[@"path"];
          if (![path isKindOfClass:[NSString class]] || path.length == 0) {
            result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                       message:@"path is a required document string"
                                       details:nil]);
            return;
          }
          // Lot 600: the kind names the structure the read asks for, the
          // strict outline, links and text strings alone pass. Lot 602:
          // the search kind joins the strict strings. Lot 603: the
          // docinfo kind joins them too, it carries the trust scan.
          // Lot 605: the signatures kind joins them too, it carries the
          // trusted fingerprints of the ask. Lot 611: the pages kind
          // joins them too, it carries the open ask of the facade.
          NSString *kind = args[@"kind"];
          if (![kind isKindOfClass:[NSString class]] ||
              (![kind isEqualToString:@"outline"] &&
               ![kind isEqualToString:@"links"] &&
               ![kind isEqualToString:@"text"] &&
               ![kind isEqualToString:@"search"] &&
               ![kind isEqualToString:@"docinfo"] &&
               ![kind isEqualToString:@"signatures"] &&
               ![kind isEqualToString:@"pages"])) {
            result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                       message:@"kind must be outline, links, text, search, docinfo, signatures or pages"
                                       details:nil]);
            return;
          }
          // Lot 601: the text kind names its page, the strict integer
          // of the render parser; the structure kinds keep refusing it.
          // Lot 602: the search kind names its query, one strict string
          // of the password bound; the page kinds keep refusing it.
          NSNumber *page = nil;
          id pageValue = args[@"page"];
          if (pageValue != nil) {
            if (![pageValue isKindOfClass:[NSNumber class]]) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"page must be an integer"
                                         details:nil]);
              return;
            }
            page = (NSNumber *)pageValue;
          }
          NSString *query = nil;
          id queryValue = args[@"query"];
          if (queryValue != nil) {
            if (![queryValue isKindOfClass:[NSString class]]) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"query must be a string"
                                         details:nil]);
              return;
            }
            query = (NSString *)queryValue;
          }
          // Lot 605: the trusted fingerprints ride the signatures kind
          // alone, a strict list of strings; the hex and the bound walk
          // their check below with the kind.
          NSArray<NSString *> *trusted = nil;
          id trustedValue = args[@"trusted"];
          if (trustedValue != nil) {
            if (![trustedValue isKindOfClass:[NSArray class]]) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"trusted must be a list of strings"
                                         details:nil]);
              return;
            }
            for (id entry in (NSArray *)trustedValue) {
              if (![entry isKindOfClass:[NSString class]]) {
                result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                           message:@"trusted must be a list of strings"
                                           details:nil]);
                return;
              }
            }
            trusted = (NSArray<NSString *> *)trustedValue;
          }
          if ([kind isEqualToString:@"text"]) {
            if (page == nil || page.integerValue < 1 ||
                page.integerValue > 10000) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"the text kind requires a page between 1 and 10000"
                                         details:nil]);
              return;
            }
            if (query != nil) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"the text kind refuses a query"
                                         details:nil]);
              return;
            }
          } else if ([kind isEqualToString:@"search"]) {
            if (query == nil || query.length < 1 || query.length > 1024) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"the search kind requires a query between 1 and 1024"
                                         details:nil]);
              return;
            }
            if (page != nil) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"the search kind refuses a page"
                                         details:nil]);
              return;
            }
          } else if ([kind isEqualToString:@"signatures"]) {
            if (page != nil) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"the signatures kind refuses a page"
                                         details:nil]);
              return;
            }
            if (query != nil) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"the signatures kind refuses a query"
                                         details:nil]);
              return;
            }
          } else if (page != nil) {
            result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                       message:@"the structure kinds refuse a page"
                                       details:nil]);
            return;
          } else if (query != nil) {
            result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                       message:@"the structure kinds refuse a query"
                                       details:nil]);
            return;
          } else if (trusted != nil) {
            result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                       message:@"the structure kinds refuse a trusted list"
                                       details:nil]);
            return;
          }
          // Lot 599: the opening secret of a password-open document rides
          // the ask when the document asked for one, a strict string
          // alone passes, anything else answers the invalid request.
          NSString *password = nil;
          id passwordValue = args[@"password"];
          if (passwordValue != nil) {
            if (![passwordValue isKindOfClass:[NSString class]]) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"password must be a string"
                                         details:nil]);
              return;
            }
            if ([passwordValue length] > 1024) {
              result([FlutterError errorWithCode:@"macos_worker_invalid_request"
                                         message:@"the password exceeds the accepted size"
                                         details:nil]);
              return;
            }
            password = (NSString *)passwordValue;
          }
          dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
            NSString * _Nullable callError = nil;
            NSDictionary *answer =
                XPCChannelReadDocument(path, kind, page, query, trusted, password, &callError);
            dispatch_async(dispatch_get_main_queue(), ^{
              if (answer == nil) {
                result([FlutterError
                    errorWithCode:@"macos_worker_failed"
                           message:callError != nil
                                      ? callError
                                      : @"the read channel refused the job"
                           details:nil]);
                return;
              }
              result(answer);
            });
          });
          return;
        }
        // An unknown method answers null: the thin Dart client reads the
        // missing answer as a channel failure, never as a success.
        result(nil);
      }];
  gXPCWorkerChannel = channel;
}

+ (nullable NSDictionary *)renderDocumentAtPath:(NSString *)path
                                          page:(NSInteger)page
                                           dpi:(NSInteger)dpi
                                         scale:(double)scale
                                 annotations:(BOOL)annotations
                                          crop:(NSArray<NSNumber *> * _Nullable)crop
                                      password:(NSString * _Nullable)password
                                         error:(NSString * _Nullable * _Nullable)error {
  return XPCChannelRenderDocument(path, page, dpi, scale, annotations, crop,
                                   password, error);
}

+ (nullable NSDictionary *)readDocumentAtPath:(NSString *)path
                                          kind:(NSString *)kind
                                          page:(NSNumber * _Nullable)page
                                         query:(NSString * _Nullable)query
                                       trusted:(NSArray<NSString *> * _Nullable)trusted
                                      password:(NSString * _Nullable)password
                                         error:(NSString * _Nullable * _Nullable)error {
  return XPCChannelReadDocument(path, kind, page, query, trusted, password, error);
}

@end
