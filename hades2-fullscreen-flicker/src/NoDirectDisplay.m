// NoDirectDisplay.m
// Reconstructed from the shipped arm64 dylib by disassembly.
// Purpose: work around fullscreen flicker on virtualized/Metal GPUs by making
// the game's CAMetalLayer require compositing (no direct-to-display scanout).
#import <Cocoa/Cocoa.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

static IMP g_orig_init = NULL;

static id patched_init(id self, SEL _cmd, CGRect frame, id device, int display, BOOL hdr, BOOL vsync) {
    typedef id (*InitFn)(id, SEL, CGRect, id, int, BOOL, BOOL);
    id view = ((InitFn)g_orig_init)(self, _cmd, frame, device, display, hdr, vsync);
    if (view) {
        CALayer *layer = [view layer];
        if ([layer isKindOfClass:[CAMetalLayer class]]) {
            layer.opaque = YES;
            layer.opacity = 1.0f;
            layer.cornerRadius = 0.5f;
            layer.masksToBounds = YES;
            CALayer *sub = [CALayer layer];
            sub.frame = CGRectMake(0, 0, 1.0, 1.0);
            sub.backgroundColor = CGColorGetConstantColor(kCGColorBlack);
            sub.opacity = 0.01f; // 0x3c23d70a
            [layer addSublayer:sub];
        }
    }
    return view;
}

__attribute__((constructor))
static void install_no_direct_display(void) {
    Class cls = objc_getClass("ForgeMTLView");
    if (!cls) return;
    SEL sel = sel_registerName("initWithFrame:device:display:hdr:vsync:");
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return;
    g_orig_init = method_getImplementation(m);
    method_setImplementation(m, (IMP)patched_init);
}
