# Fixes by symptom

Start with the smallest fix that fits. Run one at a time and check whether it helped. Don't run fixes "to be safe" on a healthy Mac.

| Symptom | First | Then |
|---|---|---|
| Slow right now | Activity Monitor > CPU: quit or reopen the top app | Restart if it has run over 2 weeks |
| Slow all the time | The report's "Heaviest over their whole running time": turn off background activity they don't need | Check swap and free space |
| Hot or loud, battery drains | "Using the most energy" and the browser's own Task Manager | Two antivirus or cleaner apps at once? Keep one |
| One app is stuck | Option + Command + Esc > Force Quit. Unsaved work is lost | Update it, then clear its cache in Boost Clean |
| One app keeps crashing | Update it | Its damaged settings file, then reinstall |
| Disk almost full | Big files, old Downloads, AI and developer files, then empty the Trash | iCloud > Optimize Mac Storage |
| Space doesn't come back after deleting | Empty the Trash | Boost Clean option 4, if there are snapshots |
| Some websites won't open | Try another browser or network | Boost Clean option 2 |
| Spotlight can't find files | Check System Settings > Spotlight | Boost Clean option 3. The Mac is slower while it rebuilds |
| Mail search broken or messages blank | Empty Junk and Trash in Mail | Select the mailbox, then Mailbox > Rebuild. It can take long |
| Can't move or open your own files | Get Info > Sharing & Permissions | Apple Support, before any permission command |
| Dock icon shows a question mark | The app was moved or removed: drag the icon off and add it again | |
| External drive misbehaves | Disk Utility > First Aid | Copy the files off first if it is failing |

## Not worth doing

- **"Freeing" memory.** macOS fills memory on purpose and gives it back when needed. On Apple silicon, cleaner apps don't even offer it.
- **Repairing permissions as routine.** Only for the symptom above.
- **Periodic maintenance scripts.** Newer macOS versions don't use them.
- **Clearing all cache every month.** Apps rebuild it, and start slower until they have.
- **Quitting every app from the Dock.** Idle apps cost almost nothing.

## Everyday apps that weigh the most

- **Browser:** the number of open pages matters most. Turn on Memory Saver, and close tabs over a week old.
- **Antivirus:** keep one. Schedule full scans for a time the Mac is on but unused.
- **Cleaner apps:** their background monitor and scans run even when the app is closed. Turn off their background activity, or remove them.
- **Grammarly:** one copy is enough, either the desktop app or the browser extension. Fewer suggestion types make it quieter, not lighter: account.grammarly.com/customize/suggestions.
- **Chat apps:** quit the ones they don't use daily, and turn off opening at login.
- **AI apps:** a coding agent's chat history can grow by many gigabytes. Boost Clean option 5 clears the old part.
