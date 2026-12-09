// The deterministic layer: checks, by the app's own stopwatch, which Motion
// Demo target honors reduced motion. Whatever claimed it (an agent, a person),
// the claim is tested here the same way every time.
//
//   java -cp mobium.jar MotionCheck.java <device> "<honors>" "<ignores>"
//
// <honors> and <ignores> are target labels as the app shows them, such as
// "Honoring target". With reduce_motion on, the target that honors it MUST
// be tappable within HONORS_MS of Replay, and the one that ignores it MUST
// still take IGNORES_MS or more. Exit 0 when both hold, 1 when either fails.
// The device's reduce_motion is put back when the session ends.

import dev.mobium.Mobium;
import dev.mobium.WaitFor;

import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class MotionCheck {
    static final int HONORS_MS = 1500;
    static final int IGNORES_MS = 1800;
    static final String APP = "dev.mobium.mobiumapp";

    public static void main(String[] a) {
        if (a.length != 3) {
            System.err.println("usage: java -cp mobium.jar MotionCheck.java <device> <honors> <ignores>");
            System.exit(2);
        }
        String device = a[0], honors = a[1], ignores = a[2];
        Mobium.Builder b = Mobium.builder().device(device).app(APP).session("demo4-check");
        if (device.contains("-") && !device.startsWith("emulator-")) b.driver("wda");

        boolean pass;
        try (Mobium d = b.start()) {
            String was = d.accessibility("reduce_motion");
            System.out.println("reduce_motion " + d.setAccessibility("reduce_motion", "on") + " (was " + was + ")");
            d.scrollTo("label=Motion Demo");
            d.tap("label=Motion Demo");
            d.waitFor("testid=reduceMotion");
            int h = tapAfterReplay(d, honors), i = tapAfterReplay(d, ignores);
            boolean hOk = h >= 0 && h < HONORS_MS, iOk = i >= IGNORES_MS;
            System.out.printf("%s (claimed to honor it): %d ms, %s%n", honors, h,
                    hOk ? "under " + HONORS_MS : "NOT under " + HONORS_MS);
            System.out.printf("%s (claimed to ignore it): %d ms, %s%n", ignores, i,
                    iOk ? "at least " + IGNORES_MS : "NOT at least " + IGNORES_MS);
            pass = hOk && iOk;
        }
        System.out.println(pass ? "PASS" : "FAIL");
        System.exit(pass ? 0 : 1);
    }

    // "Honoring target" is replayed by "Replay Honoring" and reports in
    // testid=honoringResult: "Honoring: tapped 617ms after replay".
    static int tapAfterReplay(Mobium d, String target) {
        String word = target.split(" ")[0];
        d.tap("label=Replay " + word);
        d.tap("label=" + target);
        // The app redraws its line after the tap returns: wait for it to say
        // when, rather than read it once.
        String result = "testid=" + word.toLowerCase() + "Result";
        d.waitFor(result, WaitFor.text("ms after replay"));
        Matcher m = Pattern.compile("tapped (\\d+)ms").matcher(d.text(result));
        return m.find() ? Integer.parseInt(m.group(1)) : -1;
    }
}
