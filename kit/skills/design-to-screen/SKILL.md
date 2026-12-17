---
name: design-to-screen
description: Build a screen or view from a design sketch, screenshot, or Figma frame, using the app's components and checked visually against the design.
disable-model-invocation: true
argument-hint: "<image path, Figma link, or description>"
hooks:
  Stop:
    - hooks:
        - type: command
          command: 'bash "$CLAUDE_PROJECT_DIR/.agents/skills/implement/scripts/gate.sh" --hook'
          timeout: 120
metadata:
  source: "Variant step adapted from mattpocock/skills prototype (MIT, see LICENSE.md)"
---

# /design-to-screen

## 1. Read the design

- Image: open it. Figma link: use Figma MCP tools if connected; otherwise ask for an exported image.
- Read `docs/agents/ui.md` (tokens, components, screen pattern), `docs/agents/app-map.md` if it exists (where the screen sits in the flow), and one similar existing screen.

## 2. Map it, then confirm

Reply with:

- Component tree: each region of the design → an existing component and tokens, or "new" with the reason.
- Data each region shows and where it comes from (existing model or service, or new).
- Interactions and navigation.
- What the design doesn't show: loading, empty, and error states; long text; largest Dynamic Type; dark mode; iPad and landscape. Settle what you can from the Capabilities in AGENTS.md; for the rest, give a recommended answer worded so "yes" accepts.

Wait for confirmation. If the design is only a direction ("something like this"), offer variants first.

## 3. Variants (only when the layout is undecided)

- Build 2–3 variants that differ in structure (layout, hierarchy, primary action), not color or copy.
- Put them in one clearly named file (`<Screen>Prototype.swift`) with one `#Preview` each and shared sample data, so they sit side by side in the canvas.
- The user picks one or combines parts. Then delete the prototype file, or commit it to a `prototype/<name>` branch if the user wants it kept.

## 4. Build

- Follow the app's screen pattern from ui.md: view, state or view model, navigation API, SwiftUI or UIKit.
- Use tokens and components. Hard-code colors, fonts, or spacing only when ui.md has none, and say so.
- Avoid the generated defaults in `.agents/skills/stop-slop/references/ui-visual.md` (cards everywhere, gradients, fixed font sizes, glass on content, custom system controls).
- Strings go in the String Catalog, written per `.agents/skills/stop-slop/references/ui-copy.md`.
- Sample data plus `#Preview`s for default, empty, loading, and error, and for each variant AGENTS.md Capabilities require (dark mode, largest accessibility text size, iPad, right-to-left).
- Compile with the xcode-build skill.

## 5. Compare with the design

- Capture the result: an Xcode preview tool if available; otherwise run on a simulator, navigate there (launch argument or deep link), and `xcrun simctl io booted screenshot <path>`.
- Compare side by side. List differences: spacing, alignment, font, weight, color, icons, corner radius.
- Run the "Before calling a screen done" checks in ui-visual.md.
- Fix and recapture, up to 3 rounds. Report what still differs and needs a decision.

## 6. Finish

- Check VoiceOver labels and order, Dynamic Type at the largest size without clipping, and contrast. Use the accessibility skills if installed.
- New reusable component or token: add it to `docs/agents/ui.md`.
- Gate: same as `/implement`. Claude runs it automatically; elsewhere run `bash .agents/skills/implement/scripts/gate.sh` and fix what it reports.
- Logic beyond presentation (networking, persistence, business rules): test it the way `/implement` does.
