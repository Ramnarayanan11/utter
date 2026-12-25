# Utter

Voice to text for Mac. Press **Cmd+Shift+Space**, speak, and your words are typed wherever your cursor is: Slack, email, docs, the terminal, anywhere.

Speech is turned into text on your Mac with OpenAI's Whisper model. No subscription, no usage limits, and your audio never leaves your machine.

![Utter's History page](docs/screenshots/history.png)

## Install

You need a Mac with Apple Silicon (M1 or newer) and macOS 14 or later. This is an early test release, so please [report anything that goes wrong](https://github.com/Ramnarayanan11/utter/issues).

### Option 1: Download

1. Download the `.dmg` file from the [latest release](https://github.com/Ramnarayanan11/utter/releases/latest).
2. Open it and drag **Utter** into **Applications**.
3. Open Utter. macOS will block it the first time, because this test release isn't checked by Apple yet.
4. Go to **System Settings > Privacy & Security**, scroll down and click **Open Anyway**. You only do this once per download.

### Option 2: Homebrew

```bash
brew install --cask ramnarayanan11/tap/utter
```

This removes the "downloaded from the internet" mark from Utter, so macOS skips the warning above. Use Option 1 if you'd rather keep that check.

Prefer to build it yourself? See [Build from source](#build-from-source).

### First launch

Utter opens a short setup checklist. Each step ticks green as soon as it's done:

1. **Allow the microphone** so Utter can hear you.
2. **Allow Accessibility** so Utter can type into the app you're using.
3. **Speech model** downloads once (about 490 MB). You can carry on with the other steps meanwhile.
4. **Try it**: click into any text box, press Cmd+Shift+Space, say a sentence, press it again.

You can reopen this checklist any time from **Setup** in the sidebar. It shows a green tick when everything is working.

## How to use it

1. Click into any text field.
2. Press **Cmd+Shift+Space** and start talking.
3. Press **Cmd+Shift+Space** again when you're done.
4. The text appears where your cursor was, usually within 1-2 seconds.

You can also click **Dictate** in the Utter window, or click the floating indicator.

### The floating indicator

A small pill at the bottom of your screen shows what Utter is doing. It stays dark in light and dark mode.

| State | Looks like |
|---|---|
| Ready | A thin line. Hover to see the mic, click to start |
| Listening | Red dot, live voice level, timer, and an **X** to cancel |
| Transcribing | Spinner, "Transcribing..." |
| Done | "Pasted", or "Copied - press Cmd+V" if the text couldn't be typed in (click it to open History) |

![Listening](docs/screenshots/pill-recording.png)

Drag it anywhere. Turn it off or reset its position in Settings.

## History

Every dictation is saved on your Mac, so nothing is lost if a paste fails.

- **Search** what you said. Matching words are highlighted.
- **Copy** any entry again, **Fix** a wrong word, or **delete** it.
- Entries that couldn't be typed in are marked **Not pasted**.
- Kept for 7 days by default. Choose 1, 7, 30 or 90 days, or until you delete it, in Settings. Turning history off deletes it.

![Search with highlighted matches](docs/screenshots/history-search.png)

## Vocabulary: teach Utter your words

Product names, people, acronyms and code terms often come out wrong. Teach Utter once and it spells them right from then on.

1. **Fix words as you go.** In History, click **Fix** on an entry, type what Utter wrote and what you said. Utter corrects the entry, copies it, and remembers the fix.
2. **Import your work words.** On the Vocabulary page, click **Import .md File...** and pick a glossary, README or notes file. Utter picks out names and terms, and you untick anything you don't want.

![Fix a word](docs/screenshots/fix-word.png)

How it works: your words are given to the speech model as a hint before it listens, so it leans towards those spellings. Saved fixes are then applied to the text, every time, to whole words only. In a test with jargon-heavy sentences, 11 of 11 terms came out right with a vocabulary, against 7 of 11 without.

## Updates

Utter looks for a new version when it opens and every 6 hours. When one is out, you'll see a notification and a banner on the History page. Click **Update Now**:

- **Installed with Homebrew:** Utter updates itself and reopens.
- **Installed from the download:** the download page opens. Quit Utter, then drag the new version into Applications.

After an update, macOS may switch off Utter's Accessibility access. The Setup page shows an orange mark if it does.

## Privacy

- **Your audio never leaves your Mac.** Recording and transcription both happen on-device. Audio is never saved.
- **Your history and vocabulary stay on your Mac**, in `~/Library/Application Support/Utter`, readable only by your Mac account.
- **No tracking.** Utter sends no usage data or analytics.
- **The internet is also used to** download the speech model once from Hugging Face and check GitHub for updates.
- **Open source.** Read the code in this repo.

## Troubleshooting

| Problem | Fix |
|---|---|
| Text doesn't appear, but Cmd+V pastes it | Accessibility is off. Open **Setup** in the sidebar and follow step 2. If Utter is already switched on, switch it off and on again. |
| The shortcut does nothing | Check **Setup**. If another app uses Cmd+Shift+Space, change that app's shortcut. |
| A word keeps coming out wrong | Click **Fix** on that entry in History. Utter fixes it from then on. |
| "Didn't catch that" | Speak for at least a second before stopping, close to the mic. Utter understands English only. |
| Update didn't finish | Click **Try Again**. |
| Model download stuck | On a VPN or corporate proxy downloads can be slow. Click **Retry** on the Setup page; finished parts are kept. |

To see detailed logs, run the app from Terminal:

```bash
/Applications/Utter.app/Contents/MacOS/Utter
```

## Under the hood

- Native SwiftUI app for macOS 14+ on Apple Silicon.
- [WhisperKit](https://github.com/argmaxinc/WhisperKit) runs Whisper on the Neural Engine with Core ML.
- Model: Whisper small.en (English), about 490 MB, stored in `~/Library/Application Support/Utter/models`.
- The logo is the letter U in Morse code (dot, dot, dash), followed by a text cursor.

### Build from source

Needs Xcode 15+ and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```bash
git clone https://github.com/Ramnarayanan11/utter.git
cd utter
xcodegen generate
xcodebuild -project Utter.xcodeproj -scheme Utter -configuration Release -derivedDataPath build
cp -R build/Build/Products/Release/Utter.app /Applications/
open /Applications/Utter.app
```

For development, open `Utter.xcodeproj` in Xcode. `./deploy.sh` installs the latest Debug build.

To regenerate the screenshots in `docs/screenshots`, see [docs/SCREENSHOTS.md](docs/SCREENSHOTS.md).

## License

MIT License. See [LICENSE](LICENSE).

- [WhisperKit](https://github.com/argmaxinc/WhisperKit): MIT License
- [Whisper](https://github.com/openai/whisper): MIT License

Built by Ram as a side project.
