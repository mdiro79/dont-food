---
name: storybook-render
description: Review 2.5D toon rendering, third-person camera and mobile readability in Godot. نور و دوربین
---

# storybook-render

1. Read docs/art.md. Capture a baseline from the same camera pose in the yard. Identify walkable geometry, near silhouettes and distant painted planes.
2. Use collision on walkable forms, constrained billboard foliage and separate sky layers. Test camera extremes near walls and under the bridge for clipping or exposed edges.
3. Compare two-tone lighting with and without outlines at phone resolution. Check that interaction states remain distinguishable in grayscale.
4. Record median and p95 frame time over the same 60 second route with shadows and outlines toggled individually. Recommend the smallest measurable change.
