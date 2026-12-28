#import <AppKit/AppKit.h>

static inline void morcego_about(void) {
    NSMutableAttributedString *credits = [[NSMutableAttributedString alloc]
        initWithString:@"A software-defined radio for the Mac.\nWritten in Blood.\n"];
    [credits appendAttributedString:[[NSAttributedString alloc]
        initWithString:@"Morcego on GitHub"
        attributes:@{NSLinkAttributeName: [NSURL URLWithString:@"https://github.com/mineiro/morcego"]}]];
    NSMutableParagraphStyle *style = [[NSMutableParagraphStyle alloc] init];
    style.alignment = NSTextAlignmentCenter;
    [credits addAttribute:NSParagraphStyleAttributeName value:style range:NSMakeRange(0, credits.length)];

    // The menu bar helper may be in the background.
    [NSApp activate];
    [NSApp orderFrontStandardAboutPanelWithOptions:@{
        NSAboutPanelOptionApplicationName: @"Morcego",
        NSAboutPanelOptionVersion: @"", // The build and release numbers are identical.
        NSAboutPanelOptionCredits: credits
    }];
}
