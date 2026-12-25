# Indian Legal Dictation

**Speak, and your words are typed in Word, email or any other program.** Free, works without internet once installed, and made for people who write Indian legal documents.

> You say: "the learned counsel relies on section one thirty eight and order seven rule eleven"
>
> It types: The learned counsel relies on Section 138 and Order VII Rule 11

## Windows: three steps

### [⬇ Download for Windows](../../raw/downloads/Indian-Legal-Dictation-Setup.exe)

1. **Open the file you downloaded** and click Next. It downloads about 600 MB once. No administrator password is needed.
   Windows may show a blue box saying "Windows protected your PC", because this is a new, free program without a paid certificate. Click **More info**, then **Run anyway**.
   If your browser refuses to download it, choose **Keep** in the downloads list (Ctrl + J), or use the [zip version](../../raw/downloads/Indian-Legal-Dictation-Setup.zip) and open the file inside.
2. **Click where you want the text,** in Word or anywhere else.
3. **Press Ctrl + Space, speak, then press Ctrl + Space again.** Esc cancels.

![The practice window: press Ctrl + Space, speak, press it again](docs/window.png)

**Words coming out wrong?** Open Settings > System > Sound > Input and set the microphone volume to 100. On the first laptop we tried, this made the biggest difference.

You need Windows 10 or 11, a microphone and about 1 GB of free space. No graphics card is needed. If Windows says **Smart App Control** blocked the file, there is no "Run anyway" button, and we do not have a way round that yet.

## Mac: four steps

### [⬇ Download for Mac](../../raw/downloads/Indian-Legal-Dictation-Mac.zip)

1. **Open the downloaded zip file,** then the folder inside it, and double-click **Install Dictation**.
2. **Your Mac will probably block it the first time,** because this is a new, free program that Apple has not checked. Click **Done**. Open **System Settings > Privacy & Security**, scroll down to **Security**, click **Open Anyway** and enter your Mac password. The button stays there for about an hour.
3. **A text window opens and downloads about 600 MB.** When it says Done, the Handy app asks for two permissions. Allow **Microphone** and **Accessibility**.
4. **Click where you want the text, press Option + Space, speak, then press Option + Space again.**

It works on Apple silicon Macs (M1 or later) and on Intel Macs. On Intel Macs use English or Arabic only: in our test Bengali took 2 minutes for a 4 second recording. To speak another language, open **Choose Language** in the same folder.

## What you can say

| Say | What happens |
|---|---|
| "new paragraph", "new line" | starts a new paragraph or line |
| "full stop", "comma", "question mark" | types the mark |
| "open bracket", "close bracket" | types ( and ) |
| "scratch that" | removes the last sentence |
| "correct plaintiff to petitioner" | said on its own, fixes a word in your last dictation |

To speak Hindi, Bengali or Arabic, open **Indian Legal Dictation** from the Start menu and choose the language.

**Always check section numbers, article numbers, names and dates before you file.** In testing, "Section 103" was once typed as "Section 13".

---

# Details

**Status: early, version 0.3.** There are no known users yet. Please [report what breaks](../../issues).

This project sets up [Handy](https://github.com/cjpais/Handy), a free dictation app, with a speech model chosen by testing, and adds rules that fix misheard legal words and write citations the way Indian courts do. It is not affiliated with Handy or its author.

## What has been tested

- **Windows, automatically:** on a clean Windows machine, and on one with an older Handy open, the installer ran, transcribed a recording, switched languages and uninstalled. A 4.5 second recording took about 0.6 seconds without a graphics card. An older office computer will be slower.
- **Mac, automatically:** on clean Apple silicon and Intel Macs, version 0.3 installed, switched languages, transcribed recordings and uninstalled. A 4 second English recording took 1 to 2 seconds on Apple silicon and 4 seconds on Intel.
- **Mac, by hand:** version 0.2 installed and transcribed on an M2 MacBook Air with 8 GB of memory, but took 36 seconds for a 7 second recording. Version 0.3 uses a much smaller model for that reason. Its speed on that Mac has not been measured.
- **Windows, by hand:** one person used an earlier build of 0.3 on a 2018 laptop (Intel i5). The shortcut, microphone and typing worked. Sentences of 7 to 12 seconds took 2 to 7 seconds to appear. With the microphone volume at 73 one short sentence came out completely wrong. At 100 the results were much better. This is one person's impression, not a measurement.
- **Not tested by hand yet:** the final 0.3 build, which also keeps quiet speech that the earlier one dropped.

## How accurate is it?

Word error rate is the share of words that were wrong. Lower is better. English uses Cohere Transcribe 2 Nano, a small model that runs on ordinary computers. "English, more accurate" uses Qwen3-ASR 1.7B, which is four times the size and much slower.

| Test | Small model (default) | Large model |
|---|---|---|
| 30 new legal sentences, 4 computer voices | 4.1% wrong, 80% of legal terms exactly right | 3.1%, 86% |
| 44 legal sentences, 4 computer voices | 2.3%, 91% (flattering, see below) | 2.2%, 86% |
| The same 44, spoken faster, slower, higher and lower | 1.0%, 94% (flattering) | 4.5%, 88% |
| 60 clips of 3 real Indian speakers chatting, not legal | 6.0% | 9.1% |
| 55 clips of 2 more real Indian speakers, talking fast and over each other | 13.5% | 15.7% |
| 24 everyday Indian English phrases ("do the needful", "five lakh"), 4 computer voices | 1.9% | not measured |

How to read this:

- The legal sentences were read by computer voices, some with Hindi, Bengali, Tamil or Marathi accents. **Nobody has yet measured this with lawyers dictating real work.**
- **The first row is the fairest one.** Those sentences were not used to improve the rules. The 44 sentences were, for the small model, so its scores there look better than they should.
- The legal scores include the rules that fix misheard words. Without them, the first row is 9.6% and 41% for the small model, and 6.2% and 68% for the large one.
- On the same 60 real-speaker clips, Whisper large-v3-turbo got 11.0% of words wrong.

### Other languages

Each was tested on 40 recordings of people reading general sentences, from the FLEURS dataset. None were legal, and the legal fixes are for English only.

| Language | Model | Words wrong |
|---|---|---|
| Arabic | Cohere Transcribe 2 Nano | 13.7% |
| Bengali | BengaliAI Whisper medium | 14.6% |
| Hindi | Qwen3-ASR 1.7B | 15.7% |
| Urdu | Whisper large-v3-turbo | 23.2%, so it is not offered |

- **Bengali** comes without punctuation.
- **Mixed Hindi and English** works in part. English words are typed in Hindi script ("print" becomes "प्रिंट"), and some phrases are dropped.
- **Hindi and "English, more accurate"** need a 2.2 GB download and a computer with at least 8 GB of memory. Bengali needs 830 MB.

The sentences and scoring script are in [`benchmark/`](benchmark).

## Limits

- Punctuation words are always treated as commands. If you say "comma" as an ordinary word, you get a comma.
- A legal document can be wrong in ways a spelling list cannot catch.

## Privacy

Speech is transcribed on your computer. Handy keeps its own history, which you can turn off in its settings. It also has an optional AI post-processing feature that can use online services if you switch it on. This project saves your most recent dictation as plain text, in the `hooks` folder of Handy's settings. "Correct X to Y" needs it.

## Contributing

The most useful contributions are misheard legal terms: what you said, what was typed, your language and your operating system. **Never post client names, case details or recordings of real matters.** Run `prove tests/` before sending a change to the rules.

## Credits

- [Handy](https://github.com/cjpais/Handy) by CJ Pais, MIT.
- [Cohere Transcribe 2 Nano](https://huggingface.co/CohereLabs/cohere-transcribe-2.0-nano) by Cohere Labs, Apache 2.0, converted by the Handy project.
- [Qwen3-ASR](https://huggingface.co/handy-computer/Qwen3-ASR-1.7B-gguf) by the Qwen team, Apache 2.0, converted by the Handy project.
- [BengaliAI Whisper medium](https://huggingface.co/bengaliAI/tugstugi_bengaliai-asr_whisper-medium) by Erdene-Ochir Tuguldur, Apache 2.0, [converted by Omnixima](https://huggingface.co/omnixima/bengaliai-whisper-medium-gguf). The setup changes one byte of its header after download so that Handy does not drop the first word.
- Test recordings: FLEURS (Google, CC BY 4.0) and EdAcc (University of Edinburgh). They are not included here.

None of the models or apps are bundled. The installer downloads them from GitHub and Hugging Face and checks each against a fixed SHA-256. Parts of this project were written with AI assistance (Claude).

[MIT licence](LICENSE).
