![.pst Librarian](Resources/Logo.png)

# .pst Librarian — test build 0.14

Browse, star, rename, file and clean up your Logic Pro / GarageBand plugin settings.

## Build and run (one time, about a minute)

1. Unzip this folder somewhere, for example your Desktop.
2. Open **Terminal** and type `cd ` (with a space), drag the unzipped `pst-librarian` folder onto the Terminal window, then press Return.
3. Run:

   ```
   bash build.sh
   ```

   - If it says the developer tools aren't installed, run `xcode-select --install`, click **Install**, wait for it to finish, then run `bash build.sh` again.
4. The app opens by itself. It's saved as `build/PST Librarian.app`. Drag it to Applications if you want to keep it.

Because you built it on your own Mac, it opens without the "unidentified developer" warning.

## What it reads

- `~/Music/Audio Music Apps/Plug-In Settings` — one folder per plugin, `.pst` files and subfolders inside.
- Installed Audio Units (`/Library/Audio/Plug-Ins/Components` and the one in your user Library) — that's how it tells Native from Third-party and knows each maker. Nothing is guessed.
- If your settings live somewhere else: **Go ▸ Choose Settings Folder…**

## What it changes

Only ever: rename a preset, move it into a folder, create a folder, or move it to the **Trash** (with Undo in the status bar). It never permanently deletes anything.

Starred plugins and open tabs are stored by the app on this Mac only. Logic doesn't see stars. Star a plugin with the ☆ next to its name, or right-click it in the sidebar.

## Shortcuts

| Keys | Action |
| --- | --- |
| ⌘P | Go to plugin (type loosely, ↑ ↓ to move, Return to open, Esc to close) |
| ⌘W | Close the current tab |
| ⌘1 – ⌘8 | Jump to tab 1–8 |
| ⌘9 | Jump to the last tab |
| ⌘R | Refresh |
| Double-click a name | Rename (Return saves, Esc cancels) |
| Right-click a folder heading | New Subfolder…, Reveal in Finder |

## Known limits in this test build

- Native lists Apple's Logic plugins from a list built into the app (the GarageBand set if Logic isn't installed), plus anything else found with saved settings. Third-party shows every installed Audio Unit.
- Older Logic 9 locations, `.aupreset` files and plugins with their own preset systems (Serum, Kontakt…) aren't included yet.
- Alchemy keeps its presets in a database, so it may show few or no `.pst` files.

Not affiliated with Apple or Sublime HQ. Logic Pro and GarageBand are trademarks of Apple Inc.
