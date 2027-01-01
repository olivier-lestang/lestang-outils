/* The native macOS worker channel (lot 597).
    */
#import <Foundation/Foundation.h>
#import <FlutterMacOS/FlutterMacOS.h>

NS_ASSUME_NONNULL_BEGIN

/* The fail-closed native route of the macOS app: the Dart side keeps a
   thin client, the channel itself owns the transient PowerBox bookmark,
   the production runJob call on the documents XPC service and the reply.
   There is no Dart or in-process render fallback: a missing channel, a
   refused job or a malformed answer is always an error result. */
@interface XPCWorkerChannel : NSObject

/* Registers the macos_worker method channel on the binary messenger of the
   Flutter engine. The handler answers ping with the backend capabilities,
   render with the rendered page of a document and read with the outline
   or the links of a document (lot 600). */
+ (void)registerWithMessenger:(id<FlutterBinaryMessenger>)messenger;

/* Renders one page of a document through the production XPC route and
   answers the measured response of the supervised job: the bitmap bytes
   ride the response when the job succeeds. The entry is the one the
   method channel handler uses, so the application probe of the CI proves
   the exact route of the Flutter door. Lot 598: the annotations flag
   rides beside the page and the dpi, true draws the baked annotations of
   the page, false keeps the bare page of the earlier lots. Lot 599: the
   opening secret of a password-open document rides the ask, the service
   walks it into the per-job password file of the worker. Lot 609: the
   crop of the visible area rides the ask ( ADR 0017 ): four display
   point numbers ( x, y, width, height ) clip the raster to the window
   of the stage, null keeps the whole page of the earlier lots. */
+ (nullable NSDictionary *)renderDocumentAtPath:(NSString *)path
                                          page:(NSInteger)page
                                           dpi:(NSInteger)dpi
                                         scale:(double)scale
                                 annotations:(BOOL)annotations
                                          crop:(nullable NSArray<NSNumber *> *)crop
                                      password:(nullable NSString *)password
                                         error:(NSString * _Nullable * _Nullable)error;

/* Reads the outline, the links, the page text, the search hits, the
   trust scan or the signatures of a document through the production XPC
   route (lot 600, the page text of lot 601, the search of lot 602, the
   trust scan of lot 603): the answer carries the parsed structure of
   the supervised read job, the outline or links array of the named
   kind, the text string with its character rects for the text kind,
   the hits array of the search kind, the info map of the docinfo kind
   or the verdict list of the signatures kind. The text kind names its
   page, the search kind names its query, the signatures kind names its
   trusted fingerprints, the structure kinds keep refusing them. The
   entry is the one the
   method channel handler uses, so the application probe of the CI
   proves the exact route of the Flutter door. The opening secret of a
   password-open document rides the ask like the render route of lot
   599. Lot 605: the signatures kind walks the raw /Sig dictionaries
   with the trusted fingerprints of the ask. */
+ (nullable NSDictionary *)readDocumentAtPath:(NSString *)path
                                          kind:(NSString *)kind
                                          page:(nullable NSNumber *)page
                                         query:(nullable NSString *)query
                                       trusted:(nullable NSArray<NSString *> *)trusted
                                      password:(nullable NSString *)password
                                         error:(NSString * _Nullable * _Nullable)error;

@end

NS_ASSUME_NONNULL_END
