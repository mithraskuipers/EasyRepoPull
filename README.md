# EasyRepoPull

Quickly download and update selected Git repositories on Windows, mainly for machines where GitHub is not set up (no account, SSH key or Git configuration needed for public repositories).

## Requirements

[Git for Windows](https://git-scm.com/download/win)

## Usage

1. Run `EasyRepoPull.bat`.
2. On first run, add one repository URL per line in Notepad, save and close.
3. Type numbers such as `1 3 5-7` (or `A`) to download or update. Type `C` to check only, `E` to edit the list.

Use HTTPS URLs for public repositories. Private repositories require signing in, and SSH URLs require an SSH key.

## Updating the tool

Press `T` in the menu. Your repository list is never overwritten.

Downloads go in the `repos` subfolder. Your list is stored in `%USERPROFILE%\EasyRepoPull-data\`, outside this project.
