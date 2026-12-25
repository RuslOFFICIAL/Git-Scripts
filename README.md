# Git-Scripts

Interactive Bash scripts for everyday Git tasks: linking, syncing, forking, merging, logging in, and more.

I hope someone is gonna use it. :3

## Requirements

- **Bash 4+** (on macOS: `brew install bash`)
- **Git**, available in `PATH`

Optional, depending on what you use:

- `gh` (GitHub CLI), `glab` (GitLab CLI), `bkt` or `bb` (Bitbucket CLI) for logging in with `Git-Login`
- `ssh-keygen`, `ssh-add`, and `ssh-agent` for the SSH setup in `Git-Login`

On Windows, run the scripts in Git Bash.
Windows paths such as `D:\Projects\App` are converted automatically where a script asks for a folder.

## Quick start

```bash
git clone https://github.com/RuslOFFICIAL/Git-Scripts.git
cd Git-Scripts
bash Git-Scripts.sh
```

This opens a menu where you pick a script by its number.
You can also run any script directly, for example `bash Scripts/Git-Sync.sh`.

## Scripts

| Script | What it does |
| --- | --- |
| `Git-Bashrc` | Adds or updates your aliases and functions in `~/.bashrc`. |
| `Git-Fork` | Clones a repository and pushes it to your own, either as a fork (history kept, original set as `upstream`) or as a separate repository (fresh history). |
| `Git-Launcher` | Shows the menu and runs the script you choose. |
| `Git-LinkRepo` | Turns a local folder into a Git repository, commits it, and pushes it to a remote. |
| `Git-Login` | Sets your global Git name and email, with optional GPG, SSH, and GitHub / GitLab / Bitbucket login setup. |
| `Git-Merge` | Merges a branch from `origin` into your current branch, with optional commit and push. |
| `Git-Statistic` | Shows your commits and added and removed lines for a folder and its direct subfolders. |
| `Git-Sync` | Commits, pulls, and pushes a saved project, optionally merging from `upstream` first. |

`Git-Fork`, `Git-LinkRepo`, `Git-Merge`, and `Git-Sync` can also create and push tags. Commits are signed when a GPG signing key is configured.

## Configuration

Configuration files are in the `Configs` directory.
Some scripts need their own file: copy the matching `.example` file, remove the `.example` ending, and fill it in by following the instructions inside.

```bash
cp Configs/Git-Sync_Info.conf.example Configs/Git-Sync_Info.conf
```

| File | Used by | Contents |
| --- | --- | --- |
| `Git-Bashrc_Info.conf` | `Git-Bashrc` | Aliases and functions to add. |
| `Git-Launcher_Info.conf` | `Git-Launcher` | Menu entries. Already included. |
| `Git-Login_Info.conf` | `Git-Login` | Name, email, GPG, SSH, and login options. |
| `Git-Sync_Info.conf` | `Git-Sync` | Saved projects. `Git-LinkRepo` can add entries to it. |
| `Variables.conf` | All scripts | Versions and file patterns to mark as executable. Already included. |

## Before you run

- `Git-Login` changes your **global** Git configuration.
- The separate repository mode of `Git-Fork` deletes the cloned `.git` directory, so the original history is not carried over.
- `Git-LinkRepo`, `Git-Sync`, `Git-Merge` (when committing), and the separate repository mode of `Git-Fork` stage with `git add .`. Check your `.gitignore` so that secrets are not pushed.

## Updating

When switching to a new version, copy your own `.conf` files from the old `Configs` directory into the new one.

In version numbers, a change in the first two numbers means an actual change, and a change in the third means a small one.

See the [changelog](CHANGELOG.md) for details.

## Contributing and security

- [Contributing guide](CONTRIBUTING.md)
- [Code of Conduct](CODE_OF_CONDUCT.md)
- [Security policy](SECURITY.md)
- [List of contributors](CONTRIBUTORS.md)

## License

See the [license](LICENSE.md). By contributing, you agree that your contributions will be licensed under the project's [license](LICENSE.md).
