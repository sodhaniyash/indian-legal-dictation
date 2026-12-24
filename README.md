# Indian Legal Dictation

A small add-on for [Handy](https://github.com/cjpais/Handy), the free offline dictation app. It helps Handy spell Indian legal terms correctly and adds a few spoken editing commands on macOS.

**Status: early, version 0.1.** The text rules have automated tests. The macOS and Windows installers have not yet been confirmed on a real computer, and there are no known users. Please [report what breaks](../../issues).

## What it adds

- **A word list** of 50 Indian legal terms (vakalatnama, res judicata, Bharatiya Nyaya Sanhita, Order VIII Rule 1 and so on), loaded into Handy's Custom Words.
- **Exact fixes for common mishearings** on macOS, such as "race judicata" to "res judicata". You can edit the list in `legal-fixes.txt`.
- **Spoken commands** on macOS: "new paragraph", "new line", "full stop", "comma", "open bracket", "scratch that", and "correct X to Y".
- **A one-step setup** that installs Handy, downloads the speech model (1.6 GB) and applies the settings. Existing settings are backed up first.

Handy does the speech recognition. This project is not affiliated with Handy or its author.

## Install

- **macOS:** download this repository, right-click `mac/Install Dictation.command`, and choose Open. Allow Microphone and Accessibility for Handy when asked. Hold Option+Space and speak.
- **Windows:** download this repository and double-click `windows/Install Dictation.bat`. Hold Ctrl+Space and speak. Windows gets the word list only, because Handy's text hook works on macOS and Linux.

Read the scripts before you run them. They download Handy from its GitHub releases (macOS) or winget (Windows), and the model from Handy's own server. The model is checked against a fixed SHA-256.

## Accuracy so far

Word error rate with Whisper large-v3-turbo. Lower is better.

| Test | Plain | With word list | With word list and fixes |
|---|---|---|---|
| 18 legal sentences, 2 synthetic Indian English voices | 7.8% | 3.2% | 1.8% |
| 60 clips of real Indian English conversation, not legal | 14.7% | not tested | 14.7% (fixes only) |

Do not read 1.8% as real-world accuracy. The voices are synthetic, and the word list and fixes were tuned using the same 18 sentences, which are in `benchmark/`. Nobody has yet measured this with lawyers dictating real work. The conversation clips come from the EdAcc dataset and are not included here.

## Limits

- Punctuation words are always treated as commands. If you say "comma" as an ordinary word, you get a comma.
- Hindi, Urdu and Arabic had a small trial only. Bengali and mixed Hindi-English were weak.
- Always proofread. A legal document can be wrong in ways a spelling list cannot catch.

## Privacy

Speech is transcribed on your computer. Handy keeps its own history, which you can turn off in its settings, and Handy has an optional AI post-processing feature that can use online services if you switch it on. On macOS this add-on also saves your most recent dictation as plain text, readable only by your user account, in `hooks/last_dictation.txt`. "Correct X to Y" needs it.

## Contributing

The most useful contributions are misheard legal terms: what you said, what was typed, and your operating system. **Never post client names, case details or recordings of real matters.** Run `prove tests/` before sending a change to the rules.

## Credits

Parts of this project were written with AI assistance (Claude). Handy is by CJ Pais and is MIT licensed. Whisper is by OpenAI and is MIT licensed. Neither is bundled here.

[MIT licence](LICENSE).
