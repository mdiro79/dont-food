---
name: world-state-qa
description: Test versioned saves, crafting transactions and co-op handoffs. آزمون ذخیره و شبکه
---

# world-state-qa

1. Use a temporary user data path and disposable save fixtures. Record seed, version, actor IDs and event cursor. Never corrupt an actual player save.
2. Start with ten wood. Submit two competing ten-wood recipes then replay the accepted request. Expect one object, zero wood and the original response on retry.
3. Compare canonical state sorted by persistent ID after save, reload, disconnect and reconnect. Verify death penalty once and exactly one controller per role.
4. Inject truncation into a fixture copy and check backup recovery. Report first divergent event, reproduction commands and expected versus actual counts.
