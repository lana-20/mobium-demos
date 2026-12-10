// The deterministic layer: checks that Morpho Market is in a test's starting
// state, whoever set it up. It reads the store and changes nothing.
//
//   dotnet run Check.cs -- <device> [bug]
//
// PASS needs an empty cart and exactly one bug on: [bug], by default
// tax-before-discount. Every switch on the hidden Bugs screen is read, the
// screen swiped until no new one shows. Exit 0 on PASS, 1 on FAIL.
#:project mobium/clients/dotnet/Mobium/Mobium.csproj
#:property PublishAot=false

using Mobium;

var device = args[0];
var want = args.Length > 1 ? args[1] : "tax-before-discount";
var b = Device.Builder().OnDevice(device).Session("demo5-check");
if (device.Contains('-') && !device.StartsWith("emulator-")) b.Driver("wda");

using var d = b.Connect();
// A new session on iOS restarts WebDriverAgent, which leaves the app for the
// home screen: bring the app back, on its catalog.
d.Launch("dev.mobium.shop");
if (d.Find("testid=catalogList").Count == 0) d.Tap("label=Shop");
d.WaitFor("testid=catalogList");
var cart = d.Find("label=Cart").Select(e => e.Label).FirstOrDefault(l => l.StartsWith("Cart, ")) ?? "no cart button";
var empty = cart == "Cart, 0 items";
Console.WriteLine($"cart: {cart}");

// The Bugs screen is hidden behind a long press on the title.
d.LongPress("text=\"Morpho Market\"");
d.WaitFor("testid=bug_");
var bugs = new SortedDictionary<string, bool>();
for (var seen = -1; seen != bugs.Count;)
{
    seen = bugs.Count;
    foreach (var e in d.Find("testid=bug_"))
    {
        // A switch half off screen has no locator yet; a later swipe reads it.
        if (!e.Locator.StartsWith("testid=\"bug_") || e.Checked is not bool isOn) continue;
        bugs[e.Locator.Split('"')[1].Substring("bug_".Length)] = isOn;
    }
    d.Swipe("up");
}
d.Tap("testid=backBtn");

var on = bugs.Where(kv => kv.Value).Select(kv => kv.Key).ToList();
Console.WriteLine($"bugs read: {bugs.Count}, on: {(on.Count > 0 ? string.Join(", ", on) : "none")}");
var pass = empty && on.Count == 1 && on[0] == want;
Console.WriteLine(pass ? "PASS" : $"FAIL: want an empty cart and only {want} on");
return pass ? 0 : 1;
