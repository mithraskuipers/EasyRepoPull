# EasyRepoPull

Quickly download and update selected public GitHub repositories on Windows, as ZIP files. No Git or GitHub account needed.

## Requirements

Windows 10 (1803) or newer.

## Usage

1. Run `EasyRepoPull.bat`.
2. On first run, add one repository URL per line in Notepad, save and close.
3. Press `D` to download or update, `C` to check, `E` to edit the list, then pick numbers or `A`.

Only public github.com repositories are supported. Updating replaces the folder; one previous copy is kept in `repos\_previous`.

## Updating the tool

Press `U` in the menu. Your repository list is never overwritten.

Downloads go in the `repos` subfolder. Your list is `repos.txt` in the tool folder. Git ignores both.
