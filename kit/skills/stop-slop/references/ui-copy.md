# UI copy

Words in an interface exist to help people understand and act. Treat them as design: every element does one job.

## Voice and tone

- Read the app's voice and capitalization from `docs/agents/ui.md`. None recorded: infer them from existing screens and propose adding them there.
- Keep the voice; vary the tone with the moment. Direct and calm for errors and data loss, lighter for a finished goal.
- Use the words people use, not how the system is built: "Notifications", not "Push config".
- Plain language, no jargon or gendered terms. Write for localization: no idioms, puns, or text baked into images.
- Fewer words. Read it aloud.
- Skip possessives that add nothing ("Favorites", not "Your Favorites"). If the app uses them, use them everywhere.
- Name gestures for the device: tap on iPhone, click on Mac. Use "choose" when it could be either.

## Capitalization

Title case reads formal, sentence case casual. Choose one for the app and apply it everywhere, then follow component rules: alert messages always use sentence case with punctuation.

## Buttons and labels

- Start with a verb that says what happens: "Add to Cart", "Save Changes". Not "Submit", "Yes", or "OK".
- An action keeps its name through the flow: a "Publish" button leads to a "Published" confirmation.
- Flows: "Get Started" to begin, "Continue" or "Next" between steps, "Done" to finish.
- Clear beats clever.
- An icon alone only for familiar actions with familiar symbols (share, add, delete). Otherwise use text.

## Alerts

- Use them sparingly: not for information alone, not for common undoable actions, not at launch.
- Title: what happened, specific and short. Add a message only if it adds something. Don't explain the buttons.
- Buttons: one or two words tied to the title ("Delete", "Keep Editing"). "OK" only in purely informational alerts.
- Choices about something the person just did (discard a draft) belong in an action sheet.

## Errors

- Show the error next to the problem. No blame, no apology, no vagueness: say what happened and how to fix it. "Use at least 8 characters" beats "Invalid password".
- Prevent errors first: hint text with the expected format ("name@example.com"), and actions that explain why they're unavailable.

## Empty states, onboarding, settings, notifications

- Empty state: what goes here and the action that fills it.
- Onboarding: let the app show itself. Ask only for the setup and permissions needed now, each at the moment it's needed.
- Settings: practical labels. Describe what the setting does when on; people infer the opposite. Link straight to system Settings instead of describing the path.
- Notifications: specific, useful, never marketing.
- Text fields: a visible label plus placeholder or hint text. A placeholder never replaces the label.

## Accessibility labels

- Say what the element is or does ("Share", "Delete message"), not its type: VoiceOver already announces "button".
- Add a hint only when the result isn't obvious from the label.
- Images that carry meaning get a label; decorative images are hidden from VoiceOver.

## Generated-copy tells

"Unlock", "Elevate", "Seamless", "Effortless", "Supercharge", "Your journey", "Let's get started! 🎉", "Oops! Something went wrong", "Welcome back, John Doe", exclamation marks on routine messages, emoji in labels, a subtitle under every heading, lorem ipsum, invented stats or testimonials in sample data.

Sources: Apple Human Interface Guidelines ([Writing](https://developer.apple.com/design/human-interface-guidelines/writing), [Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons), [Alerts](https://developer.apple.com/design/human-interface-guidelines/alerts)), the [Apple Style Guide](https://help.apple.com/applestyleguide/), and the writing guidance in [anthropics/skills frontend-design](https://github.com/anthropics/skills).
