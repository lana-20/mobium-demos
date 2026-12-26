// Films the run: the screen's top left corner, with the app and its menus. A
// plain window covers the rest of the screen first, under the app, so no other
// app's window and no desktop can be in the video. The menu bar's right end,
// with the clock and other apps' icons, is outside the corner.
//
//   recorder <bundle-id> <out.mov>     # stops on SIGINT or SIGTERM
import AppKit
import ScreenCaptureKit

@main
struct Recorder {
    static func main() async {
        do { try await run() } catch {
            FileHandle.standardError.write(Data("recorder: \(error)\n".utf8))
            exit(1)
        }
    }

    static func run() async throws {
        let args = CommandLine.arguments
        guard args.count == 3 else { print("usage: recorder <bundle-id> <out.mov>"); exit(2) }
        guard CGPreflightScreenCaptureAccess() else {
            FileHandle.standardError.write(Data("recorder: no Screen Recording permission\n".utf8)); exit(2)
        }
        await backdrop()
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        guard let app = content.applications.first(where: { $0.bundleIdentifier == args[1] }),
              let display = content.displays.first else {
            FileHandle.standardError.write(Data("recorder: \(args[1]) is not running\n".utf8)); exit(2)
        }
        try place(app.processID)
        let filter = SCContentFilter(display: display, excludingWindows: [])
        let config = SCStreamConfiguration()
        config.sourceRect = corner
        config.width = Int(corner.width) * 2
        config.height = Int(corner.height) * 2
        config.minimumFrameInterval = CMTime(value: 1, timescale: 30)
        config.showsCursor = true
        config.backgroundColor = background // not retained by config
        let stream = SCStream(filter: filter, configuration: config, delegate: nil)
        let out = SCRecordingOutputConfiguration()
        out.outputURL = URL(fileURLWithPath: args[2])
        out.outputFileType = .mov
        let done = Done()
        try stream.addRecordingOutput(SCRecordingOutput(configuration: out, delegate: done))
        try await stream.startCapture()
        print("recording"); fflush(stdout)
        signal(SIGINT, SIG_IGN); signal(SIGTERM, SIG_IGN)
        let stops = AsyncStream<Void> { c in
            for s in [SIGINT, SIGTERM] {
                let src = DispatchSource.makeSignalSource(signal: s, queue: .main)
                src.setEventHandler { c.yield() }
                src.resume()
                sources.append(src)
            }
        }
        for await _ in stops { break }
        try await stream.stopCapture()
        await done.wait()
    }

    static let corner = CGRect(x: 0, y: 0, width: 960, height: 596)

    /// A plain window over everything, which place() then raises the app above.
    @MainActor static func backdrop() {
        NSApplication.shared.setActivationPolicy(.accessory)
        let w = NSWindow(contentRect: NSScreen.screens[0].frame, styleMask: .borderless, backing: .buffered, defer: false)
        w.ignoresMouseEvents = true
        w.backgroundColor = NSColor(srgbRed: 0.42, green: 0.52, blue: 0.86, alpha: 1)
        w.orderFrontRegardless()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
        shade = w
    }
    @MainActor static var shade: NSWindow?

    /// Centers the app's window across the corner, under the menu bar.
    static func place(_ pid: pid_t) throws {
        var windows: CFTypeRef?, size: CFTypeRef?
        AXUIElementCopyAttributeValue(AXUIElementCreateApplication(pid), kAXWindowsAttribute as CFString, &windows)
        guard let window = (windows as? [AXUIElement])?.first else {
            throw NSError(domain: "recorder", code: 1, userInfo: [NSLocalizedDescriptionKey: "no window to film"])
        }
        AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &size)
        var s = CGSize.zero
        if let size { AXValueGetValue(size as! AXValue, .cgSize, &s) }
        var at = CGPoint(x: max(0, (corner.width - s.width) / 2), y: 70)
        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &at)!)
        AXUIElementPerformAction(window, kAXRaiseAction as CFString)
        usleep(500_000)
        print("window \(Int(s.width))x\(Int(s.height)) at \(Int(at.x)),\(Int(at.y))")
    }

    static let background = CGColor(red: 0.10, green: 0.11, blue: 0.15, alpha: 1)
    nonisolated(unsafe) static var sources: [DispatchSourceSignal] = []
}

final class Done: NSObject, SCRecordingOutputDelegate, @unchecked Sendable {
    private let sem = DispatchSemaphore(value: 0)
    func recordingOutputDidFinishRecording(_ r: SCRecordingOutput) { sem.signal() }
    func recordingOutput(_ r: SCRecordingOutput, didFailWithError error: Error) {
        FileHandle.standardError.write(Data("recorder: \(error)\n".utf8)); sem.signal()
    }
    func wait() async {
        await withCheckedContinuation { c in
            DispatchQueue.global().async { _ = self.sem.wait(timeout: .now() + 10); c.resume() }
        }
    }
}
