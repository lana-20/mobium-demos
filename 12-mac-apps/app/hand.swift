// hand <microseconds>: after a wait, glide the pointer off MobiumDesk's list,
// as somebody reaching for the mouse would.
import CoreGraphics
import Foundation

usleep(UInt32(CommandLine.arguments[1])!)
for i in 0..<40 {
    let p = CGPoint(x: 480 + Double(i) * 10, y: 450 - Double(i) * 9.5)
    CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: p, mouseButton: .left)!.post(tap: .cghidEventTap)
    usleep(20_000)
}
