#!/usr/bin/env bash
[ -n "${BASH_VERSION}" ] && set +H
cd "$(dirname "${0}")" || exit

# Variables.
VARIABLES_FILE_NAME="Variables.conf"
VARIABLES_FILE="../Configs/${VARIABLES_FILE_NAME}"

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
			Git_Merge_Version|Executable) ;;
			*) continue ;;
		esac
		[[ "${value}" =~ ^[A-Za-z0-9._*?/[:space:]-]+$ ]] || continue
		printf -v "${key}" '%s' "${value}"
	done < "${VARIABLES_FILE}"
else
	echo "[WARNING]: File not found at '${VARIABLES_FILE}'!" && echo -e "Check if there is that file or download it from the repository!\n"
fi

echo -e "Git-Merge v${Git_Merge_Version}\n"

# User insert directory path.
read -r -e -p "Enter the path of the Git repository folder: " dir_path
dir_path="${dir_path//\"/}"

# Convert Windows path to Unix.
if [[ "${dir_path}" == [a-zA-Z]:\\* ]] || [[ "${dir_path}" == [a-zA-Z]:/* ]]; then
	dir_path=$(cygpath -u "${dir_path}")
fi

[ -n "${dir_path}" ] || { echo "[ERROR]: Directory cannot be empty."; read -r -s -p "Press [Enter] to continue..."; exit 1; }
cd "${dir_path}" || { echo -e "\nDirectory not found!\n"; read -r -s -p "Press [Enter] to continue..."; exit 1; }

# Check if it is Git folder.
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
	echo -e "\n[FATAL]: This directory is not a Git repository.\n"
	read -r -s -p "Press [Enter] to continue..."; exit 1
fi

# Ensure .git suffix is present for links if missing.
repo_link=$(git remote get-url origin 2>/dev/null || git remote -v | awk '/^origin.*\(fetch\)$/{print $2}')

if [ -z "${repo_link}" ]; then
	echo "[INFO] No 'origin' remote found for this repository."
	read -r -e -p "Enter the remote repository URL to set as origin: " repo_link
	if [ -n "${repo_link}" ]; then
		[ -n "${repo_link}" ] && [[ "${repo_link}" != *.git ]] && repo_link="${repo_link}.git"
		git remote add origin "${repo_link}" 2>/dev/null || git remote set-url origin "${repo_link}"
		echo "Created and set remote origin: '${repo_link}'"
	fi
else
	if [[ -n "${repo_link}" && "${repo_link}" != *.git ]]; then
		[ -n "${repo_link}" ] && [[ "${repo_link}" != *.git ]] && repo_link="${repo_link}.git"
		git remote set-url origin "${repo_link}"
		echo "Updated remote origin: '${repo_link}'"
	fi
fi

# Fetch from Upstream and Origin if they exist.
echo -e "\nCurrent location: $(pwd)"
if git remote get-url upstream >/dev/null 2>&1; then
	echo "Fetching latest updates from upstream and origin..."
	git fetch upstream
else
	echo "Fetching latest updates from origin..."
fi
git fetch origin

echo -e "\nAvailable branches (Local and Remote):"
git branch -a

# Switch branch.
read -r -e -p $'\nEnter a branch to switch to (or press [ENTER] to stay on current): ' switch_branch
if [ -n "${switch_branch}" ]; then
	echo -e "\nSwitching branch..."
	if ! git checkout "${switch_branch}"; then
		echo -e "\n[ERROR]: Git checkout failed. Script stopped to prevent breaking things.\n"
		read -r -s -p "Press [Enter] to continue..."; exit 1
	fi
fi

echo "======================================="

# Current branch info.
current_branch=$(git branch --show-current)
echo "Current branch: [ ${current_branch} ]"

# Merge branch selection.
read -r -e -p $'\nEnter the branch to merge FROM: ' source_branch
if [ -z "${source_branch}" ]; then
	echo -e "\n[ERROR]: A source branch must be specifed.\n"
	read -r -s -p "Press [Enter] to continue..."; exit 1
fi

read -r -e -p "Allow unrelated histories? (y/N) [Default: n]: " allow_unrelated
read -r -e -p "Use '--no-ff' (create a merge commit even if fast-forward is possible)? (y/N) [Default: n]: " no_ff

# Merge.
echo -e "\nFetching latest branches from Git..."
git fetch origin

merge_flags=()
[[ "${no_ff,,}" == "y" ]] && merge_flags+=("--no-ff")
if [ -n "$(git config --get user.signingkey)" ]; then
	merge_flags+=("-S")
	echo "[INFO] GPG key detected. Signing merge commit ('-S')..."
fi

if [[ "${allow_unrelated,,}" == "y" ]]; then
	git merge "${merge_flags[@]}" origin/"${source_branch}" --allow-unrelated-histories -m "Force merge '${source_branch}' history"
else
	git merge "${merge_flags[@]}" --no-edit origin/"${source_branch}"
fi

# Conflicts and Error handling.
if [ $? -ne 0 ]; then
	echo -e "\nMerge stopped or failed."
	echo "Hint: If Git says 'unmerged files', run 'git merge --abort' in a terminal to reset." && echo "Hint: If it is an actual conflict, resolve the file markers and use 'Git-Sync'."
else
	echo -e "\nMerge completed successfully!"
	
	commit_now="n"
	[ -n "$(git status --porcelain)" ] && read -r -e -p "Uncommitted changes found. Commit them now? (Y/n) [Default: y]: " commit_now
	if [[ ! "${commit_now,,}" == "n" ]]; then
		read -r -e -p "Enter commit message: " commit_msg
		commit_msg="${commit_msg:-Merge ${source_branch} into ${current_branch}}"
		
		commit_description=""
		read -r -e -p "Add a commit description? (y/N): " add_commit_desc
		if [[ "${add_commit_desc,,}" == "y" ]]; then
			echo "Enter the commit description (Optional) (Press [ENTER] then [Ctrl+D] on a new line when finished):"
			commit_description=$(cat)
		fi
		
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
		git commit "${commit_flags[@]}" -m "${commit_msg}" -m "${commit_description}"
	fi
	
	read -r -e -p "Should the merged changes be pushed to Git right now? (Y/n) [Default: y]: " push_now
	if [[ ! "${push_now,,}" == "n" ]]; then
		echo "Pushing to Git..."
		git push -u origin "${current_branch}"
		prompt_and_create_tag
	else
		echo "Operation cancelled by user."
	fi
fi

# End.
echo -e "\nDone!"
read -r -s -p "Press [Enter] to continue..."; exit 0
