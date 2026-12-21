#!/usr/bin/env bash
if [ "${BASH_VERSINFO[0]}" -lt 4 ]; then echo "Bash 4+ required (e.g. 'brew install bash')."; read -r -s -p "Press [Enter] to continue..."; exit 1; fi
cd "$(dirname "${0}")" || exit

# Define the file path.
FILE_PATH="./Git-Launcher.sh"
DIRECTORY_NAME="Scripts"

cd "${DIRECTORY_NAME}" || { echo -e "Directory '${DIRECTORY_NAME}' not found.\n"; read -r -s -p "Press [Enter] to continue..."; exit 1; }

# Unblock file.
if [ -f "${FILE_PATH}" ]; then
	echo "Processing file: '$(basename "${FILE_PATH}")'..."
	if xattr -p com.apple.metadata:kMDItemWhereFroms "${FILE_PATH}" >/dev/null 2>&1 || \
	xattr -p com.apple.quarantine "${FILE_PATH}" >/dev/null 2>&1; then
		xattr -d com.apple.quarantine "${FILE_PATH}" 2>/dev/null
		echo "File unblocked."
	else
		echo "File not blocked."
	fi
	echo && bash "${FILE_PATH}"
else
	echo "File not found: '${FILE_PATH}'"
	read -r -s -p "Press [Enter] to continue..." && exit 1
fi
