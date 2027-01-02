# Boost Your Mac

A skill for Claude that checks, cleans and tunes a Mac, without a paid cleaner app and without anything running in the background.

![Two steps. First, a small window runs Boost Check, which is read only. Then a result: the Mac is healthy, one thing needs you, a backup, and a short list of space you could free, such as iPhone simulators and old Claude Code chats.](assets/example.webp)

*Example with made-up numbers.*

Boost Your Mac gives Claude two small tools and the judgment to use them. The first one measures your Mac and never changes anything. The second one clears only what you pick. Claude reads the report, tells you what matters in plain words, and leaves the rest alone.

## What makes it different

- **It looks first.** The check is read only. It writes a report and stops.
- **You decide.** Nothing is cleared until you pick it and type yes. Cache and old chats go to the Trash, so you can still get them back.
- **No scare score.** No invented health number. If your Mac is fine, it says so.
- **Nothing stays running.** There is no app, no menu bar icon and no subscription. It runs when you start it.
- **You can read all of it.** The tools are two plain scripts. Your report stays on your Mac until you ask Claude to read it.
- **It's tested on real Macs.** Version 2.7 passed on an Apple silicon Mac with macOS 26 and on an Intel Mac with macOS 15.

## What it checks

| Area | What you learn |
|---|---|
| Storage | Free space, drive health, biggest folders, files over 1 GB and when you last opened them |
| Cache | How much each app keeps, and whether clearing it is worth it |
| AI and developer files | Claude Code chats, local AI models, iPhone simulators, node_modules |
| Duplicates | Likely copies over 20 MB |
| Updates | macOS and your apps, compared with the newest versions |
| Apps you don't use | No sign of use for 60 days, plus apps installed twice |
| Leftovers | Folders left by apps you removed, installers you may still have, and disk images you should not delete by mistake |
| Browser extensions | What is installed in Chrome, Edge, Brave, Arc, Firefox and Safari |
| Startup | What opens at login or starts by itself, with the memory and processor each one costs |
| Memory, processor, battery | The heaviest apps right now and over their whole running time |
| Stuck or crashing | Crash and freeze reports from the last 14 days |
| Network and safety | Wi-Fi security, disk encryption, firewall, backup |

## What it can clear or fix

| Option | What it does | Can you undo it? |
|---|---|---|
| 1. Cache | Clears the apps you choose, and skips any app that is open | Yes, from the Trash |
| 2. Websites won't open | Clears saved website addresses | Not needed |
| 3. Spotlight can't find things | Rebuilds the search index | Not needed |
| 4. Time Machine snapshots | Shrinks the local ones, never your real backups | No |
| 5. Old Claude Code chats | Keeps the last 30 days, your project files and Claude's saved notes | Yes, from the Trash |
| 6. iPhone simulators | Removes all of them, for people who don't test iPhone apps | No, but Xcode can download them again |

It never touches your documents, photos or passwords, or cache that belongs to macOS. It also knows which "cache" folders hold things you'd miss, such as the undo history of JetBrains apps and Android Studio, or the project environments of Poetry, and never offers them.

## What it doesn't do

- It doesn't scan for malware. Keep an antivirus for that.
- It can't see inside Photos, Mail or the Trash, because macOS protects them. Claude tells you where to look instead.
- It doesn't remove languages from apps or "free up" memory. Those tricks save little and can break things.

## Install

You need a Mac. Clearing cache and old chats needs macOS 15 or newer.

### Claude app (claude.ai and desktop)

1. [Download boostyourmac.zip](https://github.com/hypelust/boostyourmac/releases/latest/download/boostyourmac.zip). There is no need to unzip it.
2. Open **Plugins** (claude.ai/plugins), choose **Add**, then **Upload plugin** (some menus say **Upload skill**), and select the zip.
3. Make sure it's turned on. Then follow [How to use](#how-to-use) below.

Some accounts still show this under Customize instead of Plugins. On Team and Enterprise plans, an owner may need to allow skills first.

### Claude Code

Get the repo, then copy the inner `boostyourmac` folder (the one with `SKILL.md` in it) into your personal skills folder:

```bash
git clone https://github.com/hypelust/boostyourmac.git
mkdir -p ~/.claude/skills
cp -r boostyourmac/boostyourmac ~/.claude/skills/
```

### Without Claude

Get the repo and allow the two tools to run:

```bash
git clone https://github.com/hypelust/boostyourmac.git
chmod +x boostyourmac/boostyourmac/scripts/*.command
```

Then double-click `boost-check.command` or `boost-clean.command` in `boostyourmac/scripts`. The report is a plain text file in a `Reports` folder next to the script. If you download the files with a browser instead, macOS blocks them the first time: allow them in System Settings > Privacy & Security.

## How to use

It works from one folder on your Mac. Claude can't look inside your Mac from the web, so you start the check, it writes a report in that folder, and Claude reads it there.

### First time

1. Install the skill (see above).
2. Open the **Claude desktop app on your Mac** and start a new chat. The website and the phone app can't put files on your Mac.
3. Click **+**, choose **Add folder** and pick your **Desktop**.
4. Say "boost my Mac". Claude makes a folder called `Boost Your Mac` on your Desktop and puts both tools in it.
5. Open that folder and double-click **Boost Check**. If your Mac asks whether Terminal may look in a folder, click Allow. It takes about 4 minutes and changes nothing.
6. When it says "Done", go back to the chat and say "boost my Mac" again. Claude reads the report and tells you what matters.

If there is something worth clearing, Claude tells you which number to pick in **Boost Clean**. Double-click it, type the number, then type yes.

### After that

Double-click **Boost Check**, then say "boost my Mac". Once a month is enough, or when your Mac feels slow, hot or full. Claude compares the new report with the last one.

### What is in the folder

```
Desktop
└── Boost Your Mac
    ├── Boost Check.command    looks and writes a report, changes nothing
    ├── Boost Clean.command    clears only what you pick
    ├── Reports                one text file for each check
    └── My Mac notes.md        what you decided to keep, so Claude won't ask again
```

Keep the folder on your Mac. If you delete it, you lose only your reports and notes, and Claude makes a new one next time.

### Things you can ask

- "What is using my storage?"
- "Which apps don't I use?"
- "What starts by itself, and what does it cost me?"
- "My Mac is hot and slow. Find out why."

## Good to know

- To compare versions, the check asks each app's own update page, Apple and the public Homebrew list. Those servers can see which app you asked about, as with any update check. Your report and your files are never sent.
- The report holds names of your files, apps and devices. Don't post it publicly.
- If your Mac won't let the check save in its own folder, the report goes to your home folder instead, and it's copied so you can paste it to Claude.
- Files that are only in iCloud are left alone, so the check never downloads them.
- On a Mac that isn't set to English, some lines, such as battery and Wi-Fi, may be missing.
- If something looks wrong on your Mac, [open an issue](https://github.com/hypelust/boostyourmac/issues/new/choose).
- Clean one thing at a time, and look in the Trash before you empty it.

Not affiliated with Apple, Anthropic or any cleaner app.

## Works well with

- [Smooth Operator](https://github.com/hypelust/smooth-operator), for websites that feel crafted, not generated.
- [SEO Scout](https://github.com/hypelust/seo-scout), for getting found on Google and in AI answers.
- [Ads That Stick](https://github.com/hypelust/ads-that-stick), for social media ads people remember.
- [appCOD](https://github.com/hypelust/appcod), for apps that are safe, fast and hard to break.

## Contributing

Suggestions are welcome through issues and pull requests. The check must stay read only, and anything that clears must ask first. Run `bash tests/test.sh` on your Mac before you send a change. It uses made-up files in a temporary folder.

## License

MIT. See [LICENSE](LICENSE).
