# Changelog

All notable changes to **Git-Scripts** are listed here, newest first.

The format is based on [Keep a Changelog](https://keepachangelog.com/), and this project follows [Semantic Versioning](https://semver.org/).

Each version's date is the date of its last commit.

## [Unreleased]

## [12.2.5] - 2026-12-29

### Security
- Restricted reading configuration files to only needed variables.

## [12.2.4] - 2026-12-29

### Fixed
- Applying executable permissions is much faster, so the script no longer appears to hang at this step.

## [12.2.3] - 2026-12-29

### Security
- `Git-Fork.sh` no longer deletes the parent directory's `.git` when the repository link ends with a slash.
- `Git-LinkRepo.sh`, `Git-Merge.sh`, and `Git-Sync.sh` now ask before committing files that may contain secrets.
- `Git-Statistic.sh` no longer lets a repository's config run a program through signature display.
- `Git-LinkRepo.sh`, `Git-Merge.sh`, and `Git-Sync.sh` now reject an empty directory path.
- `Git-Login.sh` no longer leaves a new `ssh-agent` running after it exits.
- `Git-Bashrc.sh` now keeps the permissions and symlink of `.bashrc`.
- `Git-Login.sh` now loads only known variables from its config.

## [12.2.2] - 2026-12-27

### Fixed
- Tag creation now stops if the current commit isn't on any branch on `origin`, preventing tags that show GitHub's "does not belong to any branch" warning.
- Tag creation now stops with an error if `origin` can't be reached.

## [12.2.1] - 2026-12-26

### Added
- `v` before version.

### Changed
- Now releases will be pushed as a tag, not GitHub release.
- Rewrote `README.md`.
- `[]` names in `.md` files.

## [12.2.0] - 2026-12-21

### Added
- `CHANGELOG.md`, `SECURITY.md`, `CONTRIBUTORS.md`, `.gitattributes`.
- `--no-ff` option in `Git-Merge.sh`.
- `{}` to `$` variables across scripts to prevent possible bugs.

### Changed
- `#!/bin/bash` to `#!/usr/bin/env bash` in `.sh` scripts.

### Fixed
- Bugs.

## [12.1.0] - 2026-11-22

### Added
- SSH setup and Bitbucket CLI support in `Git-Login.sh`, plus additional configuration variables.
- `-r` flag to `read` commands across scripts.

### Changed
- Updated texts in `Git-LinkRepo.sh`, `Git-Merge.sh`, and `Git-Sync.sh`.
- Updated `.gitignore` and `.conf.example` files.

## [12.0.0] - 2026-11-14

### Removed
- `Git-Release` (replaced by downloading source code directly).

## [11.8.0] - 2026-11-14

### Added
- Upstream branch options in `Git-Fork.sh`, `Git-LinkRepo.sh`, `Git-Merge.sh`, and `Git-Sync.sh`.

## [11.7.7] - 2026-11-14

### Added
- `-s` (sign-off) flag to commit creation in `Git-Fork.sh`, `Git-LinkRepo.sh`, `Git-Merge.sh`, and `Git-Sync.sh`.
- More `[INFO]` log flags.

### Changed
- Updated `.gitignore`.

### Fixed
- Duplicate key bugs in `Git-Launcher.sh` and `Git-Sync.sh`.

## [11.7.6] - 2026-11-13

### Fixed
- Bug with duplicate keys in `Git-Launcher.sh` and `Git-Sync.sh`.

## [11.7.5] - 2026-11-09

### Added
- Commit signing support in `Git-Fork.sh`, `Git-LinkRepo.sh`, `Git-Merge.sh`, and `Git-Sync.sh`.

## [11.7.4] - 2026-11-07

### Changed
- Removed `you` phrasing from `README.md` and `.conf.example` files.

## [11.7.3] - 2026-11-06

### Changed
- Replaced `set +H` with `[ -n 5.3.15(2)-release ] && set +H` across all scripts.

## [11.7.2] - 2026-11-06

### Fixed
- Tag input formatting in `Git-Fork.sh`, `Git-LinkRepo.sh`, `Git-Merge.sh`, and `Git-Sync.sh`.

## [11.7.1] - 2026-11-04

### Changed
- Cleaned up output formatting with `\n`.

### Fixed
- Tag creation bug and a bug in `Git-Bashrc.sh`.

## [11.7.0] - 2026-10-30

### Added
- Tag creation and tag message selection in `Git-Sync.sh`, `Git-Merge.sh`, `Git-Fork.sh`, and `Git-LinkRepo.sh`.

### Changed
- Updated `LICENSE.md` from MIT to GPL.
- Replaced `echo && echo` with `echo -e`, escaped quotes in `tag_message`, and improved commit description input.

## [11.6.0] - 2026-10-26

### Changed
- Improved executable permission handling across scripts and updated `CONTRIBUTING.md`.

## [11.5.0] - 2026-10-20

### Added
- Execution loop and exit option in `Git-Launcher.sh`.

### Changed
- Improved executable permission handling and updated `Git-Launcher_Info.conf.example`.

## [11.4.1] - 2026-10-20

### Added
- `LICENSE.md` (MIT), `CONTRIBUTING.md`, and `CODE_OF_CONDUCT.md`.

## [11.4.0] - 2026-10-12

### Added
- Automatic cleanup of extra blank lines between entries and enforcement of a single trailing newline in configuration files.

### Changed
- Replaced `"GitHub"` references with `"Git"` and removed `"you"` phrasing across scripts.

### Fixed
- `Git-LinkRepo.sh` bug with `Git-Sync_Info.conf`.

## [11.3.0] - 2026-09-26

### Added
- Automatic conversion of Windows paths to Unix paths in `Git-Sync.sh`.

### Changed
- Cosmetic updates and updated `Git-Sync_Info.conf.example`.

## [11.2.1] - 2026-09-25

### Changed
- Removed remaining mentions of `"Git-Push"` across documentation and scripts.

### Fixed
- Bug in `Git-LinkRepo.sh`.

## [11.2.0] - 2026-09-20

### Changed
- Renamed `Git-Push` to `Git-Sync` (including `Git-Sync_Info.conf.example`).

## [11.1.1] - 2026-09-17

### Changed
- Updated remote origin handling in `Git-Merge.sh` and `Git-Push.sh`.

## [11.1.0] - 2026-09-16

### Added
- `source $BASHRC` to `Git-Bashrc.sh`.

## [11.0.0] - 2026-08-30

### Changed
- Reworked `Git-Aliases` and renamed it to `Git-Bashrc` (`Git-Bashrc.sh` and `Git-Bashrc_Info.conf.example`).

## [10.17.0] - 2026-08-27

### Added
- Executable method support to `Git-Fork.sh` and `Git-Merge.sh`, and updated it in `Git-Push.sh` and `Git-LinkRepo.sh`.

### Fixed
- Bugs in `Git-Fork.sh` and `Git-Merge.sh`.

## [10.16.1] - 2026-08-26

### Added
- `VARIABLES_FILE_NAME` variable across all scripts.

## [10.16.0] - 2026-08-26

### Added
- Executable entry points to `Git-Push.sh`, `Git-LinkRepo.sh`, and `Git-Release.sh`.

## [10.15.0] - 2026-08-25

### Changed
- Converted line endings from CRLF to LF across the repository.

### Fixed
- Bugs across scripts.

## [10.14.1] - 2026-08-23

### Changed
- Cosmetic update in `Git-Scripts.sh`.

## [10.14.0] - 2026-08-17

### Changed
- Ensured repository origin links always end with `.git` in `Git-Fork.sh`, `Git-LinkRepo.sh`, `Git-Merge.sh`, and `Git-Push.sh`.

## [10.13.0] - 2026-08-15

### Added
- Confirmation prompt to `Git-LinkRepo.sh`.

## [10.12.0] - 2026-08-15

### Fixed
- Upstream branch bug in `Git-Push.sh`, including during force commits.

## [10.11.4] - 2026-08-07

### Changed
- Added GitHub and GitLab CLIs to `README.md` and refined `echo` output in `Git-Push.sh` and `Git-LinkRepo.sh`.

## [10.11.3] - 2026-08-05

### Changed
- Cosmetic update in `Git-LinkRepo.sh` and `Git-Push.sh`.

## [10.11.2] - 2026-08-05

### Fixed
- `Variables` file loading in `Git-Statistic.sh` and cosmetic updates.

## [10.11.1] - 2026-08-05

### Fixed
- `Git-Push` version number (from `5.0.0` to `6.0.0`).

## [10.11.0] - 2026-08-05

### Changed
- Replaced `read -p` with `read -r -e -p` across scripts.

## [10.10.0] - 2026-08-05

### Added
- Commit description support in `Git-LinkRepo.sh` and `Git-Push.sh`, `-e` flag in `read` commands, and clean escape sequences in `Git-LinkRepo.sh`.

## [10.9.0] - 2026-08-05

### Added
- CLI login support (GitHub/GitLab CLIs) in `Git-Login.sh`.

## [10.8.1] - 2026-08-04

### Changed
- Cosmetic updates in `README.md` and `.conf.example` files.

## [10.8.0] - 2026-08-03

### Fixed
- File ownership handling in `Git-Release.sh`.

## [10.7.0] - 2026-08-03

### Added
- Automatic creation of `Git-Push_Info.conf` in `Git-LinkRepo.sh`.

## [10.6.0] - 2026-08-03

### Changed
- Included `.example` configuration files in `Git-Release.sh` archives.

## [10.5.0] - 2026-07-31

### Fixed
- `Git-LinkRepo.sh`.

## [10.4.1] - 2026-07-31

### Changed
- Cosmetic update in `Git-LinkRepo.sh`.

## [10.4.0] - 2026-07-31

### Added
- Option to run `Git-Push` directly inside `Git-LinkRepo.sh`.

## [10.3.0] - 2026-07-31

### Changed
- Updated `Git-Release.sh`.

## [10.2.0] - 2026-07-31

### Changed
- Updated `Git-Release.sh`.

## [10.1.0] - 2026-07-31

### Changed
- Renamed `Conf-Files` to `Configs` and `Sh-Files` to `Scripts`.

## [10.0.1] - 2026-07-30

### Changed
- Cosmetic update in `Git-Push.sh`.

## [10.0.0] - 2026-07-30

### Changed
- Renamed `.conf-files` to `Conf-Files` and `.sh-files` to `Sh-Files`.

## [9.2.0] - 2026-07-26

### Added
- Two fork modes/options in `Git-Fork.sh`.

## [9.1.0] - 2026-07-26

### Added
- Confirmation prompts in `Git-Aliases.sh`, `Git-Login.sh`, and `Git-Release.sh`.

### Fixed
- `Git-Fork.sh` and updated `README.md`.

## [9.0.2] - 2026-07-25

### Changed
- Cosmetic updates in `.example` configuration files.

## [9.0.1] - 2026-07-25

### Changed
- Updated `.example` configuration files.

## [9.0.0] - 2026-07-22

### Added
- `Git-Fork.sh` script and bugfixes.

## [8.3.2] - 2026-07-21

### Changed
- Updated `README.md`.

## [8.3.1] - 2026-07-20

### Changed
- Cosmetic updates across `.sh` scripts.

## [8.3.0] - 2026-07-20

### Changed
- Switched line endings to LF.

## [8.2.1] - 2026-07-18

### Changed
- Cosmetic update in `Git-Push.sh`.

## [8.2.0] - 2026-07-17

### Changed
- Switched prompts to use the Enter key.

## [8.1.2] - 2026-07-17

### Changed
- Updated `README.md`.

## [8.1.1] - 2026-07-16

### Changed
- Cosmetic update in `Git-Release.sh`.

## [8.1.0] - 2026-07-16

### Changed
- Bugfixes and cosmetic updates across `.sh` scripts.

## [8.0.0] - 2026-07-15

### Changed
- Migrated all scripts from Windows Batch (`.bat`) to Bash (`.sh`).

## [7.0.1] - 2026-07-15

### Changed
- Updated `README.md`.

## [7.0.0] - 2026-07-15

### Added
- `Git-Statistic.bat` and `Git-Launcher_Info.conf.example`.

### Changed
- Updated `Git-Release.bat` and `Git-Launcher.bat`.

## [6.7.1] - 2026-07-12

### Changed
- Cosmetic update in `Git-Release.bat`.

## [6.7.0] - 2026-07-12

### Changed
- Updated `Git-Release.bat`.

## [6.6.0] - 2026-07-12

### Changed
- Updated `Git-Push.bat`.

## [6.5.1] - 2026-07-08

### Changed
- Updated `Git-Login_Info.conf.example`.

## [6.5.0] - 2026-07-08

### Fixed
- Bug in `Git-Login.bat`.

## [6.4.0] - 2026-07-08

### Added
- GPG signing key configuration option in `Git-Login.bat`.

## [6.3.0] - 2026-07-08

### Changed
- Switched to three-part semantic version numbering.

## [6.3] - 2026-07-08

### Changed
- Replaced `.lnk` launcher shortcut with `Git-Scripts.bat` and reordered scripts in `Git-Launcher.bat`.

## [6.2] - 2026-07-06

### Changed
- Updated `Git-Launcher.bat`.

## [6.1] - 2026-07-06

### Changed
- `Git-Aliases.bat` now updates existing alias lines if changed, and updated `Git-Aliases_Info.conf.example` for privacy.

## [6.0] - 2026-07-04

### Added
- `Git-Aliases.bat` and `Git-Aliases_Info.conf.example`.

## [5.1] - 2026-07-04

### Added
- Error handling for `Git-Push.bat`.

### Fixed
- Bug in `Git-Push.bat`.

## [5.0] - 2026-07-04

### Added
- `Git-Login.bat` and `Git-Login_Info.conf.example`.

## [4.2] - 2026-07-04

### Changed
- Updated console `echo` formatting in `Git-Push.bat`.

## [4.1] - 2026-07-04

### Changed
- Cosmetic code updates across scripts.

## [4.0] - 2026-07-01

### Added
- `Git-Merge.bat` for merging branches.

## [3.0] - 2026-07-01

### Added
- Target branch option in `Git-Push.bat` and `Git-Push_Info.conf.example`.

## [2.1] - 2026-07-01

### Fixed
- Bugs across `.bat` scripts.

## [2.0] - 2026-07-01

### Added
- `Git-Launcher.bat` menu launcher.

## [1.1] - 2026-06-30

### Fixed
- Included `Variables.conf` in release `.zip` archives and repository files.

## [1.0] - 2026-06-30

### Added
- Initial release with `Git-Link-Repo.bat`, `Git-Push.bat`, `Git-Release.bat`, configuration templates, and `README.md`.
