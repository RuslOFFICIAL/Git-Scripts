#!/usr/bin/env bash
[ -n "${BASH_VERSION}" ] && set +H
cd "$(dirname "${0}")" || exit

# Variables.
VARIABLES_FILE_NAME="Variables.conf"
VARIABLES_FILE="../Configs/${VARIABLES_FILE_NAME}"

# Functions.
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
			Git_Fork_Version|Executable) ;;
			*) continue ;;
		esac
		[[ "${value}" =~ ^[A-Za-z0-9._*?/[:space:]-]+$ ]] || continue
		printf -v "${key}" '%s' "${value}"
	done < "${VARIABLES_FILE}"
else
	echo "[WARNING]: File not found at '${VARIABLES_FILE}'!" && echo -e "Check if there is that file or download it from the repository!\n"
fi

echo -e "Git-Fork v${Git_Fork_Version}\n"

# User input.
read -r -e -p "Enter the local directory for the fork directory: " repo_dir
read -r -e -p "Enter original Git repository link: " repo_link
read -r -e -p "Enter the Git repository link: " fork_link
read -r -e -p "Enter the target branch [Default: main]: " target_branch
echo

# Choose mode.
echo "Choose repository type:"
echo "1) Separate repository (Fresh Git history, Unlinked from original)"
echo "2) Fork structure (Preserves history, Links original as upstream)"
read -r -e -p "Enter choice (1, 2) [Default: 2]: " repo_type
echo

read -r -e -p "Enter the commit message [Default: Initial commit.]: " commit_message
commit_message="${commit_message:-Initial commit.}"
commit_description=""
echo

# Ensure .git suffix is present for links if missing.
[ -n "${repo_link}" ] && [[ "${repo_link}" != *.git ]] && repo_link="${repo_link}.git"
[ -n "${fork_link}" ] && [[ "${fork_link}" != *.git ]] && fork_link="${fork_link}.git"

# Set default branch.
if [ -z "${target_branch}" ]; then
	target_branch="main"
fi

# Set default repo type.
if [ -z "${repo_type}" ]; then
	repo_type="2"
fi

# Sanitize input.
repo_dir="${repo_dir//\"/}"
repo_link="${repo_link//\"/}"
fork_link="${fork_link//\"/}"

# Convert Windows path to Unix path.
if [[ "${repo_dir}" == [a-zA-Z]:\\* ]] || [[ "${repo_dir}" == [a-zA-Z]:/* ]]; then
	repo_dir=$(cygpath -u "${repo_dir}")
fi

# Check if path exists.
if [ ! -d "${repo_dir}" ]; then
	echo "Directory '${repo_dir}' does not exist. Creating it..."
	mkdir -p "${repo_dir}" || { echo -e "\nFailed to create directory!\n"; read -r -s -p "Press [Enter] to continue..."; exit 1; }
fi

# Find the cloned directory.
while [[ "${repo_link}" == */ || "${repo_link}" == */.git ]]; do repo_link="${repo_link%.git}"; repo_link="${repo_link%/}"; done
[[ "${repo_link}" != *.git ]] && repo_link="${repo_link}.git"
repo_folder="${repo_link%.git}"
repo_folder="${repo_folder##*[/:\\]}"
case "${repo_folder}" in
	""|.|..) echo "[ERROR]: Invalid repository link."; read -r -s -p "Press [Enter] to continue..."; exit 1 ;;
esac

# Navigate to the main directory.
cd "${repo_dir}" || { echo -e "\nDirectory not found!\n"; read -r -s -p "Press [Enter] to continue..."; exit 1; }

# Initialize and fork.
echo "Cloning Git repository..."
git clone -- "${repo_link}" "${repo_folder}" || { echo -e "\nClone failed!\n"; read -r -s -p "Press [Enter] to continue..."; exit 1; }
cd "${repo_folder}" || { echo -e "\nFailed to enter directory '${repo_folder}'!\n"; read -r -s -p "Press [Enter] to continue..."; exit 1; }

# Conditional logic based on choice.
if [ "${repo_type}" = "1" ]; then
	# Separate repository workflow.
	echo "Initializing a fresh local Git folder..."
	rm -rf .git
	git init
	git checkout -b "${target_branch}"
	echo "Adding and committing files..."
	git add .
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
	
	echo "Linking the local files to the Git repository..."
	if git remote get-url origin >/dev/null 2>&1; then
		git remote set-url origin "${fork_link}"
	else
		git remote add origin "${fork_link}"
	fi
else
	# Fork workflow.
	echo "Configuring repository remotes for fork structure..."
	if git remote get-url origin >/dev/null 2>&1; then
		git remote set-url origin "${fork_link}"
	else
		git remote add origin "${fork_link}"
	fi

	# Add original repository as upstream if it's different from the fork link.
	if [ -n "${repo_link}" ] && [ "${repo_link}" != "${fork_link}" ]; then
		echo "Configuring 'upstream' remote..."
		if git remote get-url upstream >/dev/null 2>&1; then
			git remote set-url upstream "${repo_link}"
		else
			git remote add upstream "${repo_link}"
		fi
	fi

	echo "Creating target branch '${target_branch}'..."
	git checkout -b "${target_branch}"
fi

echo "Pushing it to Git..."
git push -u origin "${target_branch}"

prompt_and_create_tag

# End.
echo -e "\nDone!"
read -r -s -p "Press [Enter] to continue..."; exit 0
