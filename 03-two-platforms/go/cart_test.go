// The same steps as cart.py, from Go: Android and iOS at once, one
// parallel subtest each. Nothing in the steps names the platform: only
// Start does.
//
//	MOBIUM_ANDROID_DEVICE=emulator-5554 MOBIUM_IOS_DEVICE=<udid> go test -v
package cart

import (
	"context"
	"os"
	"testing"
	"time"

	mobium "github.com/mobiumdev/mobium/clients/go"
)

func TestCart(t *testing.T) {
	for _, p := range []struct{ platform, env string }{
		{"android", "MOBIUM_ANDROID_DEVICE"},
		{"ios", "MOBIUM_IOS_DEVICE"},
	} {
		t.Run(p.platform, func(t *testing.T) {
			device := os.Getenv(p.env)
			if device == "" {
				t.Skipf("set %s to run on %s", p.env, p.platform)
			}
			t.Parallel()
			ctx, cancel := context.WithTimeout(context.Background(), 3*time.Minute)
			defer cancel()

			// A daemon per device: one daemon serves one call at a time.
			d, err := mobium.Start(ctx, mobium.WithPlatform(p.platform), mobium.WithDevice(device),
				mobium.WithApp("dev.mobium.shop"), mobium.WithSession("demo3-go-"+p.platform))
			if err != nil {
				t.Fatal(err)
			}
			defer d.Quit(context.Background())
			must := func(err error) {
				t.Helper()
				if err != nil {
					t.Fatal(err)
				}
			}
			wait := func(target, text string) {
				t.Helper()
				_, err := d.WaitFor(ctx, target, &mobium.WaitOptions{Condition: mobium.HasText, Text: text, Exact: true})
				must(err)
			}

			// iOS asks before a link opens the app, until Open is pressed once.
			must(d.AddDialogRule(ctx, "Morpho Market", "Open"))
			_, err = d.OpenURL(ctx, "mobiumshop://reset")
			must(err)
			_, err = d.WaitFor(ctx, "testid=catalogList", nil)
			must(err)
			for _, target := range []string{"testid=product_tee", "testid=size_M", "testid=addToCart",
				"testid=backBtn", "testid=product_mug", "testid=addToCart", "testid=viewCart"} {
				must(d.Tap(ctx, target))
			}
			must(d.Tap(ctx, `text="+" within text="Wait For It Mug"`))
			wait("testid=lineQty_mug", "2")
			must(d.Tap(ctx, `text="+",nth=1`))
			wait("testid=sumMerch", "$80.00")
			merch, err := d.Text(ctx, "testid=sumMerch")
			must(err)
			t.Logf("%s: merchandise %s", p.platform, merch)
		})
	}
}
