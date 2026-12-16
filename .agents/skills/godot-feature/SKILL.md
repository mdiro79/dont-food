---
name: godot-feature
description: Implement a small Godot 4 GDScript feature from a Dont Food engineering step. برای توسعهٔ سیستم‌های بازی
---

# godot-feature

1. Find the requested S ID in docs/tasks.md and read its inputs in docs/development.md. Check project.godot and toolchain.md before choosing APIs.
2. Write one failing behavior check with a fixed input. Keep shared Resource definitions immutable and runtime state per actor. Route UI and AI through the same command.
3. Attach the smallest scene that demonstrates the change. Verify desktop and touch actions share Input Map names. Run headless import and smoke when available.
4. Report files changed, observed test output and remaining manual checks in qa/Sxx.md. Only tick verified tasks.
