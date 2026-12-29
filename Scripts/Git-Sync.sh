#!/usr/bin/env bash
[ -n "${BASH_VERSION}" ] && set +H
cd "$(dirname "${0}")" || exit

# Variables.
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

pull_origin() {
	local flag="--rebase"
	[ "${upstream_merged:-0}" = 1 ] && flag="--rebase=merges"
	if ! git rev-parse --abbrev-ref --symbolic-full-name '@{u}' >/dev/null 2>&1; then
		echo "[INFO] No tracking branch found. Setting upstream..."
		git fetch origin
		if git ls-remote --exit-code --heads origin "${target_branch}" >/dev/null 2>&1; then
			git branch --set-upstream-to="origin/${target_branch}" "${target_branch}" || return 1
		else
			git push -u origin "${target_branch}" || return 1
		fi
	fi
	git pull "${flag}"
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
			Git_Sync_Version|Executable) ;;
			*) continue ;;
		esac
		[[ "${value}" =~ ^[A-Za-z0-9._*?/[:space:]-]+$ ]] || continue
		printf -v "${key}" '%s' "${value}"
	done < "${VARIABLES_FILE}"
else
	echo "[WARNING]: File not found at '${VARIABLES_FILE}'!" && echo -e "Check if there is that file or download it from the repository!\n"
fi

if [ ! -f "${COMMANDS_FILE}" ]; then
	echo "[ERROR]: File not found at '${COMMANDS_FILE}'!" && echo -e "Check if there is that file or follow the instruction in '${COMMANDS_FILE_NAME}.example'!\n"
	read -r -s -p "Press [Enter] to continue..."; exit 1
fi

# Automatically convert any Windows paths in the config file to Unix paths.
if grep -qE '[a-zA-Z]:[/\\]' "${COMMANDS_FILE}"; then
	temp_conf=$(mktemp)
	while IFS= read -r line || [[ -n "${line}" ]]; do
		if [[ "${line}" =~ ^[[:space:]]*# ]] || [[ -z "${line}" ]]; then
			echo "${line}" >> "${temp_conf}"
			continue
		fi
		
		key="${line%%=*}"
		rest="${line#*=}"
		label="${rest%%|*}"
		remainder="${rest#*|}"
		path="${remainder%%|*}"
		branch="${remainder#*|}"
		
		clean_path="${path//\"/}"
		clean_path="${clean_path%$'\r'}"
		
		if [[ "${clean_path}" =~ ^[a-zA-Z]:[/\\] ]]; then
			unix_path=$(cygpath -u "${clean_path}")
			echo "${key}=${label}|${unix_path}|${branch}" >> "${temp_conf}"
		else
			echo "${line}" >> "${temp_conf}"
		fi
	done < "${COMMANDS_FILE}"
	mv "${temp_conf}" "${COMMANDS_FILE}"
	echo -e "[INFO] Converted Windows paths to Unix paths in '${COMMANDS_FILE_NAME}'.\n"
fi

echo "Git-Sync v${Git_Sync_Version}" && echo

# Build project map.
unset project_paths
unset project_branches
unset project_upstreams
declare -A project_paths
declare -A project_branches
declare -A project_upstreams
options=()

while IFS='=' read -r key rest || [[ -n "${key}" ]]; do
	# Skip comments or empty lines, clean and trim whitespace from key.
	[[ "${key}" =~ ^#.* ]] || [[ -z "${key}" ]] && continue
	key=$(echo "${key}" | tr -d '[:space:]')
	
	# Check for duplicate keys
	if [[ -n "${project_paths["${key}"]}" ]]; then
		echo "[WARNING]: Duplicate key '${key}' detected in '${COMMANDS_FILE_NAME}'. Skipping duplicate."
		continue
	fi
	
	# Split by "|".
	IFS='|' read -r label path branch upstream <<< "${rest%$'\r'}"
	
	# Clean quotes and carriage returns
	path="${path//\"/}"
	path="${path%$'\r'}"
	upstream="${upstream//\"/}"
	upstream="${upstream%$'\r'}"
	
	# Convert any Windows-style path to Unix path.
	if [[ "${path}" =~ ^[a-zA-Z]:[/\\] ]]; then
		path=$(cygpath -u "${path}")
	fi
	
	echo "[${key}] ${label}"
	options+=("${key}")
	project_paths["${key}"]="${path}"
	project_branches["${key}"]="${branch:-main}"
	project_upstreams["${key}"]="${upstream}"
done < "${COMMANDS_FILE}"

echo
while true; do
	read -r -e -p "Enter the choice ($(printf "%s, " "${options[@]}" | sed 's/, $//')): " user_choice
	if [[ -n "${user_choice}" && -n "${project_paths["${user_choice}"]+x}" ]]; then
		target_dir="${project_paths[${user_choice}]}"
		target_branch="${project_branches[${user_choice}]}"
		break
	else
		echo "Invalid choice, please try again."
	fi
done

# Convert Windows path to Unix.
target_dir="${target_dir//\"/}"
if [[ "${target_dir}" == [a-zA-Z]:\\* ]] || [[ "${target_dir}" == [a-zA-Z]:/* ]]; then
	target_dir=$(cygpath -u "${target_dir}")
fi

[ -n "${target_dir}" ] || { echo "[ERROR]: Project path is empty."; read -r -s -p "Press [Enter] to continue..."; exit 1; }
cd "${target_dir}" || { echo -e "\nDirectory not found!\n"; read -r -s -p "Press [Enter] to continue..."; exit 1; }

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

# Switch to the target branch.
echo "Switching to the branch '${target_branch}'..."
git switch "${target_branch}" || { echo -e "\n[ERROR]:Failed to switch branch!\n"; read -r -s -p "Press [Enter] to continue..."; exit 1; }

# No changes logic.
if [ -z "$(git status --porcelain)" ]; then
	echo -e "No local changes detected.\n"
	read -r -e -p "Try to force a commit? (y/N): " force_commit
	if [[ ! "${force_commit,,}" == "y" ]]; then
		echo "Checking for online updates..."
		pull_origin || { echo "[ERROR]: Pull failed!"; echo; read -r -s -p "Press [Enter] to continue..."; exit 1; }
		
		prompt_and_create_tag
		
		echo -e "\nDone!"
		read -r -s -p "Press [Enter] to continue..."; exit 0
	fi
fi
echo

# Commit logic.
while true; do
	read -r -e -p "Enter the commit message: " commit_message
	clean_message=$(echo "${commit_message}" | sed 's/\x1b\[[A-Z]//g')
	
	if [ -n "${clean_message}" ]; then
		commit_message="${clean_message}"
		break
	else
		echo "[ERROR]: Commit message (title) cannot be empty!"
	fi
done

commit_description=""
read -r -e -p "Add a commit description? (y/N): " add_commit_desc
if [[ "${add_commit_desc,,}" == "y" ]]; then
	echo "Enter the commit description (Optional) (Press [ENTER] then [Ctrl+D] on a new line when finished):"
	commit_description=$(cat)
fi

# Adding files and commit. Applying executable permissions.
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
[ -z "$(git status --porcelain)" ] && commit_flags+=("--allow-empty")
if [ -n "$(git config --get user.signingkey)" ]; then
	commit_flags+=("-s" "-S")
	echo "[INFO] It may ask now for the keyphrase of a GPG key if there is one."
	echo "[INFO] GPG key detected. Adding signed commit ('-s -S')..."
else
	echo "[INFO] No GPG key detected. Making standard commit..."
fi
git commit "${commit_flags[@]}" -m "${commit_message}" -m "${commit_description}"

# Upstream pull logic.
target_upstream="${project_upstreams[${user_choice}]}"
if [ -n "${target_upstream}" ]; then
	upstream_remote="${target_upstream%%/*}"
	upstream_branch="${target_upstream#*/}"
	
	if ! git remote get-url "${upstream_remote}" >/dev/null 2>&1; then
		echo "[INFO] Remote '${upstream_remote}' is defined in config but not configured locally."
		read -r -e -p "Enter repository URL for '${upstream_remote}': " auto_upstream_url
		if [ -n "${auto_upstream_url}" ]; then
			[[ "${auto_upstream_url}" != *.git ]] && auto_upstream_url="${auto_upstream_url}.git"
			git remote add "${upstream_remote}" "${auto_upstream_url}"
		fi
	fi

	if git remote get-url "${upstream_remote}" >/dev/null 2>&1; then
		read -r -e -p "Pull latest changes from ${target_upstream}? (y/N): " pull_upstream
		if [[ "${pull_upstream,,}" == "y" ]]; then
			upstream_merged=1
			echo "Fetching from ${upstream_remote}..."
			git fetch "${upstream_remote}"
			echo "Merging changes from ${target_upstream}..."
			if ! git merge --no-edit "${target_upstream}"; then
				echo -e "\n[ERROR]: Merge conflicts detected from upstream! Please resolve them, finish the commit, and re-run the script.\n"
				read -r -s -p "Press [Enter] to continue..."; exit 1
			fi
		fi
	fi
fi

# Pull logic from Origin.
echo "Pulling any changes from Origin..."
pull_origin || { echo -e "\n[ERROR]: Pull failed or needs conflict resolution!\n"; read -r -s -p "Press [Enter] to continue..."; exit 1; }

# Push logic.
echo "Pushing the changes..."
git push origin "${target_branch}" || { echo -e "\n[ERROR]: Push failed!\n"; read -r -s -p "Press [Enter] to continue..."; exit 1; }

prompt_and_create_tag

echo -e "\nDone!"
read -r -s -p "Press [Enter] to continue..."; exit 0
