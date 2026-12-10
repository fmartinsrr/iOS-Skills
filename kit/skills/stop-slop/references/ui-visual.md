# Native screens without AI defaults

On Apple platforms the distinctive choice is usually the platform's own. Start from system components, semantic colors, text styles, and SF Symbols. Spend the brand in one place (accent color, one signature element, the content itself) and keep everything around it quiet.

## Generated defaults and the platform choice

- **Every section in a rounded card with a shadow.** It flattens hierarchy and fights `List` and `Form`. Use lists and forms with sections; group with spacing or separators; add a container only when it means something.
- **Cards inside cards, one corner radius everywhere.** Let system containers and shapes set radii; nested shapes should look nested.
- **Decorative gradients and tinted backgrounds.** Use system backgrounds. Color communicates status or interactivity, and one color means one thing.
- **Hard-coded colors** (`Color(red:…)`, hex, `.white`, `.black`). They break dark mode and Increase Contrast. Use semantic colors (`.primary`, `.secondary`, `Color(.systemBackground)`) and asset catalog colors with dark and high-contrast variants.
- **Fixed font sizes** (`.font(.system(size: 17))`). No Dynamic Type. Use text styles (`.body`, `.headline`); custom fonts through `.custom(_:size:relativeTo:)`. At most two typefaces; avoid Ultralight, Thin, and Light.
- **Emoji or a symbol before every label and heading.** Use symbols where they aid recognition: tab bars, toolbars, meaningful list rows. Familiar symbols for familiar actions (`square.and.arrow.up` for share). `sparkles` isn't a synonym for "smart".
- **Liquid Glass on content** (`.glassEffect` on cards and rows). Glass is for controls and navigation floating above content, and sparingly; standard components get it automatically.
- **Custom versions of system controls and navigation**: hand-made navigation bars, back buttons, tab bars, toggles, segmented controls, sheets. They lose behavior, accessibility, and system styling. Use `NavigationStack` or `NavigationSplitView`, `.toolbar`, `TabView`, `Toggle`, `Picker`, `.sheet`.
- **Size to signal importance; custom buttons with no press state.** Use button styles and roles: `.borderedProminent` for the primary action, `role: .destructive`, system press feedback.
- **Motion everywhere**: springs and bounces on every tap, entrance animations on each row, `scaleEffect` on press. Keep system animations; add custom motion only to show what changed, keep it brief, and respect Reduce Motion.
- **The dashboard default**: a big number with a small label and a gradient accent. Use it only when that number is the point of the screen.
- **Centered everything, oversized padding.** Order content by importance from the top leading edge, align it for scanning, use system margins and spacing.
- **Layout keyed to device or orientation** (`UIDevice.current.userInterfaceIdiom`, `UIScreen.main.bounds`). Use size classes and adaptive layout (`ViewThatFits`, `Grid`).
- **Onboarding carousels and gradient paywalls.** Show the app; one screen for setup when it's needed.
- **Fake people and filler in previews and screenshots**: "John Doe", lorem ipsum, stock avatars. Use realistic sample data from the app's domain.

## Before calling a screen done

- Light, dark, and Increase Contrast; the largest accessibility text size; the smallest supported iPhone and iPad split view; Reduce Motion; VoiceOver order.
- Remove the last decoration you added and see whether anything is lost.
- Compare with a comparable Apple app screen (Settings, Mail, Notes, Health). Every difference should carry the brand or the content.

Sources: Apple Human Interface Guidelines ([Layout](https://developer.apple.com/design/human-interface-guidelines/layout), [Color](https://developer.apple.com/design/human-interface-guidelines/color), [Typography](https://developer.apple.com/design/human-interface-guidelines/typography), [Materials](https://developer.apple.com/design/human-interface-guidelines/materials), [Motion](https://developer.apple.com/design/human-interface-guidelines/motion), [Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons), [SF Symbols](https://developer.apple.com/design/human-interface-guidelines/sf-symbols)) and the restraint principles in [anthropics/skills frontend-design](https://github.com/anthropics/skills).
