// MobiumDesk: the small Mac app this demo drives. A login (mobium / hunter2),
// a counter with a context menu, a file to open with a double click and to
// drag into a tray, a tip shown on hover, a box that sorts a message with
// Apple's on-device model, a sheet, a 40-row list and a menu command. Mobium's
// own macOS check drives the same app without the box. build.sh builds it with
// swiftc; it needs no Xcode project.
import FoundationModels
import SwiftUI

@main
struct MobiumDesk: App {
    @State private var count = 0
    init() {
        // MobiumDesk --model says whether this Mac has the model, and opens nothing.
        guard CommandLine.arguments.contains("--model") else { return }
        if case .available = SystemLanguageModel.default.availability { print("ready") } else { print("none") }
        exit(0)
    }
    var body: some Scene {
        WindowGroup("MobiumDesk") {
            Root(count: $count)
                .frame(minWidth: 480, minHeight: 420)
        }
        .commands {
            CommandMenu("Probe") {
                Button("Reset Counter") { count = 0 }.keyboardShortcut("r", modifiers: [.command, .shift])
            }
        }
    }
}

struct Root: View {
    @Binding var count: Int
    @State private var user = ""
    @State private var pass = ""
    @State private var status = "Signed out"
    @State private var showSheet = false
    @State private var opened = 0
    @State private var dropped = 0
    @State private var tip = false
    @State private var message = ""
    @State private var sorted = "Not sorted"
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Username", text: $user).accessibilityIdentifier("username")
            SecureField("Password", text: $pass).accessibilityIdentifier("password")
            Button("Sign In") {
                status = (user == "mobium" && pass == "hunter2") ? "Signed in as \(user)" : "Wrong username or password"
            }.accessibilityIdentifier("signin")
            Text(status).accessibilityIdentifier("status")
            Button("Show Sheet") { showSheet = true }.accessibilityIdentifier("show-sheet")
            HStack {
                Button("Increment") { count += 1 }.accessibilityIdentifier("increment")
                    .contextMenu {
                        Button("Add Ten") { count += 10 }.accessibilityIdentifier("add-ten")
                    }
                Text("Count: \(count)").accessibilityIdentifier("count")
            }
            HStack(spacing: 16) {
                Text("Notes.txt").accessibilityIdentifier("file")
                    .padding(6).background(.blue.opacity(0.15), in: .rect(cornerRadius: 6))
                    .onTapGesture(count: 2) { opened += 1 }
                    .draggable("Notes.txt")
                Text("Tray").accessibilityIdentifier("tray")
                    .padding(6).frame(width: 110).background(.green.opacity(0.15), in: .rect(cornerRadius: 6))
                    .dropDestination(for: String.self) { items, _ in dropped += items.count; return true }
                Text("Opened: \(opened)").accessibilityIdentifier("opened")
                Text("Dropped: \(dropped)").accessibilityIdentifier("dropped")
                Text("Help").accessibilityIdentifier("help").onHover { tip = $0 }
                if tip { Text("Drag the file into the tray").accessibilityIdentifier("tip") }
            }
            HStack {
                TextField("Message", text: $message).accessibilityIdentifier("message").frame(width: 260)
                Button("Sort") {
                    sorted = "Sorting"
                    Task { sorted = await kind(of: message) }
                }.accessibilityIdentifier("sort")
                Text(sorted).accessibilityIdentifier("sorted")
            }
            List(1...40, id: \.self) { i in
                Text("Row \(i)").accessibilityIdentifier("row-\(i)")
            }.accessibilityIdentifier("rows")
        }
        .padding()
        .sheet(isPresented: $showSheet) {
            VStack(spacing: 12) {
                Text("A sheet").accessibilityIdentifier("sheet-title")
                Button("Dismiss") { showSheet = false }.accessibilityIdentifier("dismiss")
            }.padding(40)
        }
    }
}

/// Asks the model on this Mac what a message to a store is about. Nothing
/// leaves the Mac. An answer outside the list is shown as no answer.
func kind(of message: String) async -> String {
    guard case .available = SystemLanguageModel.default.availability else { return "No on-device model" }
    let session = LanguageModelSession(instructions: """
        You sort messages sent to a store's support desk. Answer with one word, the kind of message: \
        Billing for payments, charges and refunds; Shipping for parcels and delivery; \
        Account for passwords and signing in; Other for anything else.
        """)
    guard let answer = try? await session.respond(to: "The message: \(message)",
                                                  options: GenerationOptions(sampling: .greedy)) else { return "No answer" }
    let words = answer.content.lowercased().split { !$0.isLetter }
    for k in ["Billing", "Shipping", "Account", "Other"] where words.contains(Substring(k.lowercased())) {
        return "Sorted as: \(k)"
    }
    return "No answer"
}
