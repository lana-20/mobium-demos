// The check of what an agent left: agent.sh has Claude Code fill the cart
// on both devices through the mobium CLI, then runs this test. It reads
// each cart through the agent's own Mobium session and changes nothing:
// the screen is the verdict, never the agent's word.
//
//	MOBIUM_AGENT_SESSION=demo3-agent CLAIM_ANDROID='$80.00' CLAIM_IOS='$80.00' \
//	  MOBIUM_ANDROID_DEVICE=emulator-5554 MOBIUM_IOS_DEVICE=<udid> go test -run TestAgentCart -v
package cart

import (
	"context"
	"os"
	"testing"
	"time"

	mobium "github.com/mobiumdev/mobium/clients/go"
)

// What two Logo Tees in M and two Wait For It Mugs come to: 2 × $24 + 2 × $16.
const wantMerch = "$80.00"

func TestAgentCart(t *testing.T) {
	session := os.Getenv("MOBIUM_AGENT_SESSION")
	if session == "" {
		t.Skip("set MOBIUM_AGENT_SESSION to the agent's session (agent.sh does)")
	}
	for _, p := range []struct{ platform, device, claim string }{
		{"android", "MOBIUM_ANDROID_DEVICE", "CLAIM_ANDROID"},
		{"ios", "MOBIUM_IOS_DEVICE", "CLAIM_IOS"},
	} {
		t.Run(p.platform, func(t *testing.T) {
			device := os.Getenv(p.device)
			if device == "" {
				t.Skipf("set %s to check %s", p.device, p.platform)
			}
			ctx, cancel := context.WithTimeout(context.Background(), time.Minute)
			defer cancel()

			// Connect, not Start: the agent's session and screen stay as they are.
			d, err := mobium.Connect(mobium.WithDevice(device), mobium.WithSession(session))
			if err != nil {
				t.Fatal(err)
			}
			defer d.Close()
			read := func(target string) string {
				t.Helper()
				text, err := d.Text(ctx, target)
				if err != nil {
					t.Fatalf("%s: %v", target, err)
				}
				return text
			}

			tees, mugs, merch := read("testid=lineQty_tee_M"), read("testid=lineQty_mug"), read("testid=sumMerch")
			t.Logf("%s: the cart shows %s Logo Tee (M), %s Wait For It Mug, merchandise %s", p.platform, tees, mugs, merch)
			if tees != "2" || mugs != "2" {
				t.Errorf("the cart holds %s tees and %s mugs, want 2 and 2", tees, mugs)
			}
			if merch != wantMerch {
				t.Errorf("merchandise is %s, want %s", merch, wantMerch)
			}
			if claim := os.Getenv(p.claim); claim != merch {
				t.Errorf("the agent said %q, the screen says %s", claim, merch)
			}
		})
	}
}
