import AppKit

#if LOCAL_THEMES
registerLocalThemes()
#endif

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
_ = NSApplicationMain(CommandLine.argc, CommandLine.unsafeArgv)
