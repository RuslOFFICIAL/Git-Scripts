#!/usr/bin/env bash
[ -n "${BASH_VERSION}" ] && set +H
cd "$(dirname "${0}")" || exit

# Variables.
VARIABLES_FILE_NAME="Variables.conf"
VARIABLES_FILE="../Configs/${VARIABLES_FILE_NAME}"
COMMANDS_FILE_NAME="Git-Launcher_Info.conf"
COMMANDS_FILE="../Configs/${COMMANDS_FILE_NAME}"

# Configs.
if [ -f "${VARIABLES_FILE}" ]; then
	while IFS='=' read -r key value || [[ -n "${key}" ]]; do
		value="${value%$'\r'}"
		case "${key}" in
			Git_Launcher_Version) ;;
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

while true; do
	echo -e "Git-Launcher v${Git_Launcher_Version}\n"
	
	# Display options and build selection array.
	unset script_map
	declare -A script_map
	options=()
	
	while IFS='|' read -r key label script || [[ -n "${key}" ]]; do
		script="${script%$'\r'}"
		
		# Skip comments or empty lines, clean and trim whitespace from key.
		[[ "${key}" =~ ^#.* ]] || [[ -z "${key}" ]] && continue
		key=$(echo "${key}" | tr -d '[:space:]')
		
		# Check for duplicate keys
		if [[ -n "${script_map["${key}"]}" ]]; then
			echo "[WARNING]: Duplicate key '${key}' detected in '${COMMANDS_FILE_NAME}'. Skipping duplicate."
			continue
		fi
		
		echo "[${key}] ${label}"
		options+=("${key}")
		script_map["${key}"]="${script}"
	done < "${COMMANDS_FILE}"
	
	# Prompt for selection.
	if [ ${#options[@]} -eq 0 ]; then
		echo "[ERROR]: No options found in '${COMMANDS_FILE_NAME}'." && echo
		read -r -s -p "Press [Enter] to continue..."; exit 1
	fi
	
	echo
	while true; do
		read -r -e -p "Enter the choice ($(printf "%s, " "${options[@]}" | sed 's/, $//')): " user_choice
		
		if [[ -n "${user_choice}" && -n "${script_map["${user_choice}"]+x}" ]]; then
			selected_script="${script_map[${user_choice}]}"
			break
		else
			echo "Invalid choice, please try again."
		fi
	done
	
	# Exit.
	if [[ "${selected_script}" == "Exit" || "${selected_script}" == "exit" ]]; then
		echo "Exiting..."
		exit 0
	fi
	
	# Execute the selected script.
	SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
	TARGET_SCRIPT="${SCRIPT_DIR}/${selected_script}"
	echo -e "Running \"${selected_script}\"...\n"
	
	if [ -f "${TARGET_SCRIPT}" ]; then
		bash "${TARGET_SCRIPT}"
	else
		echo "[ERROR]: Could not find script at ${TARGET_SCRIPT}"
	fi
	
	echo -e "\n" && read -r -s -p "Press [Enter] to return to the menu..."
	clear
done
