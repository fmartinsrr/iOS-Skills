# Writing pass

For prose people read. Code, commands, paths, data, and quotes are never edited.

Patterns 1–9 justify an edit on one sighting. Patterns marked *weak* need other tells nearby.

## Staging instead of stating

1. **Not X but Y.** "It's not just a cache, it's a strategy." "This doesn't mean X. It means Y." The negative half names something nobody claimed. State Y. Keep a contrast only when it corrects a real belief.
2. **One-line closers and dramatic fragments.** "That's the real win." "No guessing." "Simple." A short sentence that repeats the point instead of adding a fact. Cut it, or merge the fact into the sentence before.
3. **Sayings that sound deep.** "At its core", "the real question is", "what really matters", "X is the language of Y". Replace with the specific claim.
4. **Run-ups.** "Let's dive in", "Here's the thing", "Here's what you need to know", "Quick note:", "It's worth noting that". Start with the point.
5. **Arguing with no one.** "To be clear", "This isn't about", "A tempting approach would be", "You might think". Remove the defense; keep any real claim inside it.

## Leftovers from the chat and the draft

6. **Chatbot residue.** "I hope this helps", "Great question", "Certainly!", "Let me know if you'd like", "Here is a summary of". Remove the wrapper, keep the content.
7. **Writing about the document.** "This section covers", "Below you'll find", "was added to replace", "generated from". Describe the subject. History belongs only in changelogs and migration notes.
8. **Guesses dressed as knowledge.** "not widely documented", "likely", "appears to", filling a gap with a plausible detail. Say what isn't known, or cut the sentence.
9. **Heading repeated in the first sentence.** `## Performance` followed by "Performance matters." Start with the content.

## Inflation

10. **Inflated significance.** "plays a key role", "pivotal", "ensures a seamless experience", "comprehensive", "robust", "a testament to". Keep the fact, drop the weight.
11. **AI vocabulary in clusters.** delve, leverage, utilize, crucial, key (as an adjective), enhance, streamline, seamless, robust, comprehensive, holistic, intricate, landscape, realm, testament, underscore, showcase, foster, bolster, notably, additionally, furthermore, moreover. One is fine; three in a paragraph is a rewrite. Prefer the plain word: use, important, improve, also.
12. **Shallow -ing tails.** "…, ensuring a smooth experience", "…, highlighting the importance of". Cut the tail or state the consequence as a fact.
13. **Sales language.** "powerful", "effortless", "blazing fast", "stunning", "game-changer", "unlock". Say what it does and, if known, by how much.
14. **Avoiding is and has.** "serves as", "stands as", "boasts", "features", "offers". Use is, are, has.
15. **Vague association.** "related to", "associated with", "in connection with" when you know the relation. Name it.

## Rhythm by rule (*weak* alone)

16. **Forced triads.** Three items, three examples, three short sentences because three sounds complete. Use the real number.
17. **Dashes as the universal connector.** An em dash in most paragraphs. Pick the real relation: period, comma, colon, or parentheses. Keep dashes if the repo's existing docs use them.
18. **Stacked qualifiers.** "could potentially", "might arguably", "in some cases it may". Keep one qualifier, only if the uncertainty is real.
19. **Repeated openings.** Several sentences in a row starting the same way. Merge or vary.
20. **Hidden actor.** Passive voice that hides who does what ("The token is refreshed"). Name the actor when it matters to the reader.

## Formatting by rule

21. **Bold as decoration.** Bold scattered through prose; lists where every item starts with a bold label and a colon. Remove the bold; turn label lists into a sentence when the labels add nothing.
22. **Decorative headings and lists.** Title Case Headings in docs, emoji or arrows (→) in headings and list items, a heading or list for what fits in two sentences, a rule between every section.

## Writing for the wrong reader

23. **Re-explaining what the reader knows.** In replies, PR comments, and handoffs, lead with the decision. Keep only the reasoning that could change whether the reader agrees.

## Developer text

- **Commit messages:** imperative subject up to 72 characters saying what changed; the body says why. No "This commit", no file-by-file list.
- **PR descriptions:** what changed and why, how it was verified, what could break. No "This PR aims to enhance".
- **Code comments:** say why, never what the next line does. Delete comments that restate code, narrate history ("Added to fix…", "Updated to use…"), or talk to the reader. Doc comments on public API say what callers need, nothing else.
- **Docs and AGENTS.md:** facts and pointers. No intro paragraph that restates the title, no closing summary.
- **Release notes and App Store text:** what people can now do, in their words. No "we're excited", no adjectives about the release.
- **Errors and log messages:** what failed and what to do next.

## When not to act

Leave a pattern alone inside quotes, names, titles, and text that discusses the phrase. Established terms stay ("key path", "robust regression"). A dash, triad, or short sentence that carries meaning stays. Informal text with one weak tell stays.

## Check before finishing

- Every fact, number, name, path, and qualifier from the original is still there and unchanged.
- No new claims appeared.
- Patterns 1, 2, 16, 17, and 21 survive rewrites most often: look again.
- It still sounds like the rest of the repo.

Patterns adapted from [blader/humanizer](https://github.com/blader/humanizer), which is based on Wikipedia's [Signs of AI writing](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing). Preservation rules from [ehmo/slopkit](https://github.com/ehmo/slopkit); phrase signals from [hardikpandya/stop-slop](https://github.com/hardikpandya/stop-slop).
