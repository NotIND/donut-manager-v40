# Donut Manager 4.0 validation

Base: supplied 3.9 ZIP. The changes are limited to Bedrock container mapping and mobile menu display, upgrade/release metadata and tests. The Java menu protocol, VPN configuration, authentication and reconnect code are unchanged.

- Node regression suite: 116 passed, 0 failed (112 prior tests and four new tests for five-slot hopper mapping, numeric hopper ID, preserved original slot, unsupported window diagnostics, unexpected lengths and dynamic IDs).
- Chromium smoke test using the actual dashboard menu HTML, CSS and render/click functions with a mocked account/API: widths 360, 390 and 800 px passed. All eleven occupied slots from a synthetic 54-slot menu remained accessible; clicking slot 53 submitted index 53. On the two phone widths the menu and slot grid had no horizontal overflow.
- JavaScript and Bash syntax and Python VPN broker checks passed.
- ZIP integrity checked.

The screenshot's five-slot home submenu is consistent with a hopper. Its actual decoded window type has not been captured. The hopper fallback requires the server's hopper type and exactly five slots, and keeps normal stack ID and cursor checks. Unsupported mappings log type, descriptor and slot count. The mobile layout corrects horizontal clipping of received settings; options the server does not transmit cannot be displayed.

The actual Bedrock packet codecs and native RakNet are not installed here (package registry DNS unavailable); the expanded codec tests run on the VPS during installation/upgrade. No live DonutSMP clicks, teleport outcome, real packet replay, or overnight stability test was performed. No guarantee of server acceptance or complete menu compatibility. The update does not change security checks or server rejection behavior.
