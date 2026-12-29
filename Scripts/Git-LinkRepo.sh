#!/usr/bin/env bash
[ -n "${BASH_VERSION}" ] && set +H
cd "$(dirname "${0}")" || exit

# Variables.
SCRIPT_DIR="$(pwd)"
VARIABLES_FILE_NAME="Variables.conf"
VARIABLES_FILE="../Configs/${VARIABLES_FILE_NAME}"
COMMANDS_FILE_NAME="Git-Sync_Info.conf"
COMMANDS_FILE="../Configs/${COMMANDS_FILE_NAME}"

# Functions.
confirm_secrets() {
	local found answer
	found=$(git -c core.quotePath=false diff --cached --name-only --diff-filter=AMR | grep -Ei '(^|/)(\.env(\..*)?|id_(rsa|ed25519|ecdsa)|[^/]*\.(pem|key|p12|pfx)|[^/]*_Info\.conf)$')
	[ -z "${found}" ] && return 0
	echo -e "[WARNING]: These files may contain secrets:\n${found}"
	read -r -e -p "Commit them anyway? (y/N): " answer
	[[ "${answer,,}" == "y" ]] && return 0
	git reset -q
	return 1
}

prompt_and_create_tag() {
	echo
	read -r -e -p "Create a Git tag? (y/N): " create_tag
	if [[ "${create_tag,,}" != "y" ]]; then
		echo -e "\nOperation cancelled by user."
		return 0
	fi

	git fetch -q --prune origin || { echo "[ERROR]: Could not reach origin."; return 1; }
	if [ -z "$(git branch -r --list 'origin/*' --contains HEAD)" ]; then
		echo "[ERROR]: This commit isn't on any branch on origin. Push your branch first."
		return 1
	fi

	read -r -e -p "Enter tag name (e.g., v1.0.0): " tag_name
	[ -z "${tag_name}" ] && return 0

	local use_editor=""
	read -r -e -p "Add a tag message? (y/N): " add_tag_msg
	[[ "${add_tag_msg,,}" == "y" ]] && use_editor=1
	echo

	local tag_type
	if [ -n "$(git config --get user.signingkey)" ]; then
		tag_type="-s"
		echo "[INFO] It may ask now for the keyphrase of a GPG key if there is one."
		echo "[INFO] GPG key detected. Creating signed tag ('-s')..."
	else
		tag_type="-a"
		echo "[INFO] No GPG key detected. Creating annotated tag ('-a')..."
	fi

	local tag_ok=0
	if [ -n "${use_editor}" ]; then
		git tag "${tag_type}" "${tag_name}" && tag_ok=1
	else
		git tag "${tag_type}" "${tag_name}" -m "${tag_name}" && tag_ok=1
	fi

	if [ "${tag_ok}" -ne 1 ]; then
		echo "[ERROR]: Tag creation failed or was aborted (empty message, existing tag, or GPG error). Nothing was pushed."
		return 1
	fi

	git push origin "${tag_name}" && echo "[INFO] Tag '${tag_name}' pushed successfully." || echo "[ERROR]: Failed to push tag!"
}

# Configs.
if [ -f "${VARIABLES_FILE}" ]; then
	while IFS='=' read -r key value || [[ -n "${key}" ]]; do
		value="${value%$'\r'}"
		case "${key}" in
			Git_LinkRepo_Version|Executable) ;;
			*) continue ;;
		esac
		[[ "${value}" =~ ^[A-Za-z0-9._*?/[:space:]-]+$ ]] || continue
		printf -v "${key}" '%s' "${value}"
	done < "${VARIABLES_FILE}"
else
	echo "[WARNING]: File not found at '${VARIABLES_FILE}'!" && echo -e "Check if there is that file or download it from the repository!\n"
fi

echo -e "Git-Link-Repo v${Git_LinkRepo_Version}\n"

# User input.
read -r -e -p "Enter the local repository directory: " repo_dir
read -r -e -p "Enter the commit message [Default: Initial commit.]: " commit_message

commit_description=""
read -r -e -p "Add a commit description? (y/N): " add_commit_desc
if [[ "${add_commit_desc,,}" == "y" ]]; then
	echo "Enter commit description (Optional) (Press [ENTER] then [Ctrl+D] on a new line when finished):"
	commit_description=$(cat)
fi

while true; do
	read -r -e -p "Enter the Git repository link: " repo_link
	if [ -z "${repo_link}" ]; then
		echo -e "[WARNING]: Git repositoy link cannot be empty. Please try again.\n"
		continue
	else
		break
	fi
done
read -r -e -p "Enter the target branch [Default: main]: " target_branch
echo

# Clean escape sequences.
commit_message=$(echo "${commit_message}" | sed 's/\x1b\[[A-Z]//g')
commit_description=$(echo "${commit_description}" | sed 's/\x1b\[[A-Z]//g')

# Ensure .git suffix is present for links if missing.
[ -n "${repo_link}" ] && [[ "${repo_link}" != *.git ]] && repo_link="${repo_link}.git"

# Set defaults.
if [ -z "${commit_message}" ]; then
	commit_message="Initial commit."
fi
if [ -z "${target_branch}" ]; then
	target_branch="main"
fi

# Sanitize input.
repo_dir="${repo_dir//\"/}"
repo_link="${repo_link//\"/}"

# Convert Windows path to Unix path.
if [[ "${repo_dir}" == [a-zA-Z]:\\* ]] || [[ "${repo_dir}" == [a-zA-Z]:/* ]]; then
	repo_dir=$(cygpath -u "${repo_dir}")
fi

# Navigate to directory.
[ -n "${repo_dir}" ] || { echo "[ERROR]: Directory cannot be empty."; read -r -s -p "Press [Enter] to continue..."; exit 1; }
cd "${repo_dir}" || { echo -e "\nDirectory not found!\n"; read -r -s -p "Press [Enter] to continue..."; exit 1; }

# Confirmation.
while true; do
	echo -e "Repository Directory: '${repo_dir}'\nRepository Link: '${repo_link}'\nBranch: '${target_branch}'\nCommit Message: '${commit_message}'\nCommit Description: '${commit_description}'\n"
	read -r -e -p "Run this script? (Y/N) " confirmation
	case "${confirmation}" in
		[Yy]* ) echo; break ;;
		[Nn]* ) echo -e "\nOperation cancelled by user.\n"; read -r -s -p "Press [Enter] to continue..."; exit 0 ;;
		* ) echo -e "Please answer Y or n.\n" ;;
	esac
done

# Initialize and link.
echo "Initializing the local Git folder..."
git init
echo "Adding all local files..."
git add .
confirm_secrets || { echo "Commit cancelled."; read -r -s -p "Press [Enter] to continue..."; exit 1; }
if [ -n "${Executable}" ]; then
	echo "Applying executable permissions..."
	read -r -a exec_patterns <<< "${Executable}"
	exec_files=()
	
	# Only tracked, not yet executable files; ignored files are never in the index.
	while IFS=$'\t' read -r -d '' info file; do
		[[ "${info}" == 100644* ]] && exec_files+=("${file}")
	done < <(git ls-files -s -z -- "${exec_patterns[@]/#/:(glob)**/}")
	if [ "${#exec_patterns[@]}" -gt 0 ] && [ "${#exec_files[@]}" -gt 0 ]; then
		printf '%s\0' "${exec_files[@]}" | xargs -0 chmod +x 2>/dev/null
		printf '%s\0' "${exec_files[@]}" | xargs -0 git update-index --chmod=+x --
	fi
fi

commit_flags=()
if [ -n "$(git config --get user.signingkey)" ]; then
	commit_flags+=("-s" "-S")
	echo "[INFO] It may ask now for the keyphrase of a GPG key if there is one."
	echo "[INFO] GPG key detected. Adding signed commit ('-s -S')..."
else
	echo "[INFO] No GPG key detected. Making standard commit..."
fi
git commit "${commit_flags[@]}" -m "${commit_message}" -m "${commit_description}"

echo "Renaming the default branch to '${target_branch}'..."
git branch -M "${target_branch}"
echo "Linking the local files to the Git repository..."
git remote add origin "${repo_link}"
echo "Pushing it to Git..."
git push -u origin "${target_branch}"

# Optional Upstream configuration for.
read -r -e -p "Add an upstream repository link for this project? (y/N): " add_upstream
if [[ "${add_upstream,,}" == "y" ]]; then
	read -r -e -p "Enter the upstream repository link: " upstream_link
	if [ -n "${upstream_link}" ]; then
		[[ "${upstream_link}" != *.git ]] && upstream_link="${upstream_link}.git"
		git remote add upstream "${upstream_link}"
		echo "[INFO] Upstream remote added successfully: '${upstream_link}'"
	fi
fi

prompt_and_create_tag

# Option to add to "${COMMANDS_FILE_NAME}".
echo
read -r -e -p "Add this repository to '${COMMANDS_FILE_NAME}'? (y/N): " add_to_conf
if [[ "${add_to_conf,,}" == "y" ]]; then
	cd "${SCRIPT_DIR}" || exit
	if [ ! -f "${COMMANDS_FILE}" ]; then
		touch "${COMMANDS_FILE}"
	fi
	
	# Prompt for project label.
	while true; do
		read -r -e -p "Enter a short label/name for this project: " proj_label
		if [ -z "${proj_label}" ]; then
			echo -e "[WARNING]: Project label cannot be empty. Please try again.\n"
		else
			break
		fi
	done
	
	# Prompt for project number.
	while true; do
		read -r -e -p "Enter a number ID for this project in the config: " proj_num
		if [ -z "${proj_num}" ]; then
			echo -e "[WARNING]: Project number cannot be empty. Please try again.\n"
			continue
		fi
		
		# Check if number already exists in the file.
		if grep -qE "^[[:space:]]*${proj_num}=" "${COMMANDS_FILE}"; then
			echo -e "[WARNING]: Number '${proj_num}' is already taken in '${COMMANDS_FILE_NAME}'. Please choose another one.\n"
		else
			break
		fi
	done
	
	# Prompt for optional upstream path.
	read -r -e -p "Enter optional upstream path (e.g., upstream/main) [Leave blank if none]: " proj_upstream
	
	# Append config line.
	printf "\n%s=%s|%s|%s|%s\n" "${proj_num}" "${proj_label}" "${repo_dir}" "${target_branch}" "${proj_upstream}" >> "${COMMANDS_FILE}"
	sed -i '/^[[:space:]]*$/d' "${COMMANDS_FILE}"
	sed -i 's/\r$//' "${COMMANDS_FILE}"
	
	echo -e "\nSuccessfully added to '${COMMANDS_FILE_NAME}'!"
else
	echo -e "\nOperation cancelled by user."
fi

# End.
echo -e "\nDone!"
read -r -s -p "Press [Enter] to continue..."; exit 0
