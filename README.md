# Indian Legal Dictation

Offline dictation for people who write Indian legal documents. It sets up [Handy](https://github.com/cjpais/Handy), a free dictation app, with a suitable speech model, a legal word list, and rules that write citations the way Indian courts do.

> You say: "the learned counsel relies on section one thirty eight and order seven rule eleven"
>
> It types: The learned counsel relies on Section 138 and Order VII Rule 11

**Status: early, version 0.2.** There are no known users yet. Please [report what breaks](../../issues).

## What you get

- **A speech model chosen by testing.** Qwen3-ASR 1.7B for English, Hindi and Arabic, and a specialist Whisper model for Bengali.
- **38 Indian legal terms** given to the model as hints: vakalatnama, res judicata, Bharatiya Nyaya Sanhita and so on. They were chosen because speech models get them wrong.
- **Citations and common mishearings fixed (macOS only).** "Order eight, Rule one" becomes "Order VIII Rule 1", and "race judicata" becomes "res judicata". You can edit the list in `legal-fixes.txt`.
- **Spoken commands (macOS only).** "New paragraph", "full stop", "open bracket", "scratch that", "correct X to Y".
- **A language switcher** for English, Hindi, Bengali and Arabic.

Windows gets the models, the word list and the language switcher. It does not get the fixes or the spoken commands, because Handy has no text hook on Windows.

This project is not affiliated with Handy or its author.

## Install

You need about 3 GB of free disk space, or 4 GB with Bengali. 8 GB of memory is the least we would try.

- **macOS:** download this repository, right-click `mac/Install Dictation.command`, and choose Open. Allow Microphone and Accessibility for Handy when asked. Hold Option+Space and speak.
- **Windows:** download this repository and double-click `windows/Install Dictation.bat`. Hold Ctrl+Space and speak.

To change language, open `Choose Language` in the same folder. To undo everything this project added, open `Uninstall Dictation`.

Read the scripts before you run them. They download Handy from its GitHub releases (macOS) or winget (Windows), and the models from Hugging Face. Each model is checked against a fixed SHA-256. Your existing Handy settings are backed up first.

## What has been tested

- **macOS:** the installer and one transcription ran without errors on an M2 MacBook Air with 8 GB of memory, where Handy was already installed.
- **Speed is a concern on 8 GB Macs.** In that one test a 7-second clip took 36 seconds. The Mac was already short of memory and the test ran at the lowest priority, so normal use may be faster. We have not measured that yet.
- **Not tested by hand:** the microphone, the shortcut, typing into another app, and Windows.

## How accurate is it?

**Always proofread, and check every section number, article number, name and date.** In testing, "Section 103" was typed as "Section 13" for one voice.

Word error rate is the share of words that were wrong. Lower is better.

### English

| Test | Word error rate | Legal terms exactly right |
|---|---|---|
| 30 new legal sentences, 4 computer voices | 3.4% (5.6% without the macOS rules) | 81% (71%) |
| 44 legal sentences, 4 computer voices | 2.2% (3.7%) | 86% (77%) |
| The same 44 at four mixes of speed and pitch | 4.5% overall. Three mixes were 1.1% to 1.8%; one was 14.1% because of a single failed clip (see below) | 88% |
| 60 clips of 3 real Indian speakers chatting, not legal | 9.1% | not applicable |

On the same 60 real-speaker clips, Whisper large-v3-turbo got 11.0% of words wrong. On a separate set of 70 legal sentences used for tuning, Whisper large-v3-turbo with no help got only 59% of legal terms right.

How to read this:

- The legal sentences were read by computer voices. **Nobody has yet measured this with lawyers dictating real work**, and results will probably be worse.
- The 44 and 30 sentence sets were scored before their mistakes were used to improve the rules. The 30 sentence set was run twice: the first run showed that citation numbers in the word list were turning "Article 227" into "Article 226", so those were removed. The first run scored 3.6% and 79%.
- One of 176 speed and pitch recordings made the model repeat the word list instead of the speech. Handy 0.10.1 and later detects this and types nothing, so you would need to say it again.

### Other languages

Each was tested on 40 recordings of people reading general sentences, from the FLEURS dataset. None were legal.

| Language | Model | Word error rate |
|---|---|---|
| Hindi | Qwen3-ASR 1.7B | 15.7% |
| Bengali | BengaliAI Whisper medium | 14.6% |
| Arabic | Qwen3-ASR 1.7B | 15.7% |
| Urdu | Whisper large-v3-turbo | 23.2%, so it is not offered in the switcher |

- **Bengali** comes without punctuation.
- **Mixed Hindi and English** works in part. English words are typed in Hindi script ("print" becomes "प्रिंट"), and some phrases are dropped. We do not have a fair score for it.
- The legal word list and citation rules are for English only.

The sentences and scoring script are in [`benchmark/`](benchmark).

## Limits

- Punctuation words are always treated as commands on macOS. If you say "comma" as an ordinary word, you get a comma.
- A legal document can be wrong in ways a spelling list cannot catch.

## Privacy

Speech is transcribed on your computer. Handy keeps its own history, which you can turn off in its settings. It also has an optional AI post-processing feature that can use online services if you switch it on. On macOS this project saves your most recent dictation as plain text, readable only by your user account, in `hooks/last_dictation.txt`. "Correct X to Y" needs it.

## Contributing

The most useful contributions are misheard legal terms: what you said, what was typed, your language and your operating system. **Never post client names, case details or recordings of real matters.** Run `prove tests/` before sending a change to the rules.

## Credits

- [Handy](https://github.com/cjpais/Handy) by CJ Pais, MIT.
- [Qwen3-ASR](https://huggingface.co/handy-computer/Qwen3-ASR-1.7B-gguf) by the Qwen team, Apache 2.0, converted by the Handy project.
- [BengaliAI Whisper medium](https://huggingface.co/bengaliAI/tugstugi_bengaliai-asr_whisper-medium) by Erdene-Ochir Tuguldur, Apache 2.0, [converted by Omnixima](https://huggingface.co/omnixima/bengaliai-whisper-medium-gguf). The setup changes one byte of its header after download so that Handy does not drop the first word.
- Test recordings: FLEURS (Google, CC BY 4.0) and EdAcc (University of Edinburgh). They are not included here.

None of the models or apps are bundled. Parts of this project were written with AI assistance (Claude).

[MIT licence](LICENSE).
