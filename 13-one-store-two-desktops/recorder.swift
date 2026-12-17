// Films the run. On a Mac that is not a virtual machine it films one app's
// windows and nothing else: no other window, no menu bar, no notification can
// be in the video, and so neither is a menu pulled down from the menu bar. In
// a virtual machine it films the whole screen.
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
        let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
        guard let app = content.applications.first(where: { $0.bundleIdentifier == args[1] }),
              let display = content.displays.first else {
            FileHandle.standardError.write(Data("recorder: \(args[1]) is not running\n".utf8)); exit(2)
        }
        var vm: Int32 = 0
        var size = MemoryLayout<Int32>.size
        let inVM = sysctlbyname("kern.hv_vmm_present", &vm, &size, nil, 0) == 0 && vm == 1
        let filter = inVM
            ? SCContentFilter(display: display, excludingWindows: [])
            : SCContentFilter(display: display, including: [app], exceptingWindows: [])
        let config = SCStreamConfiguration()
        config.width = display.width * 2
        config.height = display.height * 2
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
