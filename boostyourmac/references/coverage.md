# What a cleaner app does, and how to do it here

Built from CleanMyMac's own help pages, read on 28 December 2026 (macpaw.com/support/cleanmymac/knowledgebase). "Check" means the Boost Check report. "Clean" means the Boost Clean tool.

## Tools

| Job | How it is covered |
|---|---|
| Smart scan of everything | Check, then section 3 of the skill |
| System junk | Check: Cache and temporary files. Clean: option 1 |
| Trash bins | Check says if it is readable. The person empties it in Finder |
| Mail attachments | Not readable. In Mail: Message > Remove Attachments. Set account downloads to "Recent" to stop it growing |
| Malware scan | Not covered. The antivirus does it. If there is none, say macOS has basic built-in checks and suggest a tested antivirus |
| Unwanted apps | Read the app list, background items and management profiles. Look up names you don't know |
| Privacy traces | Browser: Settings > Clear browsing data. Recent items: Apple menu > Recent Items > Clear Menu. Explain that saved logins may be lost |
| App permissions | Not readable. System Settings > Privacy & Security. Go through Camera, Microphone, Screen Recording, Accessibility and Full Disk Access |
| Maintenance tasks | Clean: options 2 to 4, and `fixes.md` |
| Login items | Check: Open at login, with what each one costs. Sort them with section 2 of the skill |
| Background items | Check: Start by themselves and Helpers, with what each one costs |
| Unused apps | Check: Apps you may not use. Counts 60 days without any sign of use |
| Time Machine snapshots | Check: Storage. Clean: option 4 |
| Uninstaller | Section 4 of the skill |
| App updater | Check: App updates |
| App leftovers | Check: Left by removed apps, plus MISSING FILE and MISSING APP items. For one app, look for its name and bundle ID in `~/Library` under Application Support, Caches, Preferences, LaunchAgents and Saved Application State |
| Large and old files | Check: Files over 1 GB, with the date last opened |
| Duplicates | Check: Duplicate files |
| Similar photos | Photos app > Utilities > Duplicates. For photo folders outside Photos, offer to compare them if the folder is connected |
| Downloads | Check: old and unfinished files in Downloads |
| Installers | Check: Installers you may still have. "Other disk images" are a different thing, see section 2 of the skill |
| AI clutter | Check: AI and developer files. Clean: option 5 for old Claude Code chats |
| Storage map | Check: Folder sizes and what is inside the biggest ones |
| Cloud cleanup | Check: iCloud space and cloud folders. For Google Drive or OneDrive, use their connector or website if available |
| Email cleanup | Needs the person's mailbox: connector or browser. Group by sender, show counts, keep anything they replied to, starred or that involves money, work or people. Move to Trash only after a yes |
| Browser tabs | Check: browser pages open and memory. In Chrome: Memory Saver in Settings > Performance, and Window > Task Manager to find the heavy tab |
| Browser extensions | Check: Browser extensions. To remove one: chrome://extensions, about:addons in Firefox, or Safari > Settings > Extensions. Keep the password manager and the ad blocker unless they say otherwise |
| Hidden watchers (spyware, key loggers) | System Settings > Privacy & Security: Accessibility, Input Monitoring, Screen Recording and Full Disk Access show who can see keys or the screen. Look up any name they don't know. Then the antivirus |
| Drive check | Check: Drive health. If files or drives misbehave: Disk Utility > First Aid |
| Battery care | System Settings > Battery, the info button next to Charging. Keep Optimized Battery Charging on. A Mac with Apple silicon and macOS 26.4 or newer can also set a charge limit from 80%, useful when it is plugged in most of the day (support.apple.com/102338) |
| Animations and transparency | Only for older Macs that feel slow: System Settings > Accessibility > Display > Reduce transparency, and Accessibility > Motion > Reduce motion |
| Fans and dust | Keep the air openings clear. Some MacBooks, such as the Air with Apple silicon, have no fan. Dust inside is a job for a repair shop |
| Screen cleaning mode | Shut the Mac down, or use a free keyboard lock app |
| Ignore list | `My Mac notes.md` |
| Activity history | Older files in `Reports` |

## Junk groups

| Group | Advice |
|---|---|
| User cache | Safe to clear with the app closed. It comes back |
| System cache and logs | Leave them. macOS manages them, and clearing them can cause trouble |
| User logs | Small. Clear only if huge |
| Broken login items | MISSING FILE items. Safe to remove |
| Broken settings files | Check: Damaged settings files. Remove one only if that app misbehaves: the app goes back to its default settings |
| Language files | Leave them. Removing them can break an app's signature and saves little |
| Universal binaries | Leave them. The extra part returns with the next update |
| Document versions | Leave them. They are the person's older drafts |
| Old iPhone backups | Finder > the iPhone > Manage Backups. Always keep the newest |
| Deleted users | May hold someone's files. Open and look before anything else |
| Xcode junk | Build files are safe. Archives are needed to examine crashes in released apps. Remove simulators with Clean option 6, or in Xcode |

## Monitors

| Monitor | Where |
|---|---|
| Free space, disk health | Storage |
| Memory pressure, swap, heaviest apps | Memory |
| Processor load, heaviest apps, time since restart | Processor, This Mac |
| Battery health, cycles, heaviest apps | Battery and heat, Using the most energy |
| Heat | Heat limits. "None" means the Mac is not slowing itself down. Exact temperatures are not readable |
| Network safety | Network |
| Connected devices | Batteries of connected devices |

The health score in cleaner apps mixes real problems with "you haven't used our app lately". Don't copy it. Use the table in section 2 of the skill.
