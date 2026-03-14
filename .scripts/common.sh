#!/usr/bin/bash

START_INFO_COLOR="\033[0;32m" # Green
START_ERROR_COLOR="\033[0;31m" # Red
START_WARNING_COLOR="\033[0;33m" # Yellow
END_COLOR="\033[0m"


########################################################################
# ------------------------ BEGIN logging SECTION -----------------------
########################################################################

function log_info() {
    echo -e "${START_INFO_COLOR}[INFO] $1${END_COLOR}" >&2
}

function log_error() {
    echo -e "${START_ERROR_COLOR}[ERROR] $1${END_COLOR}" >&2
}

function log_warning() {
    echo -e "${START_WARNING_COLOR}[WARNING] $1${END_COLOR}" >&2
}

########################################################################
# ------------------------- END logging SECTION ------------------------
########################################################################


function load_container_details() {

    # Loads the details of a container based on the distribution key.

    log_info "Loading container details for distribution: $1..."

    local distribution="$1"
    if [[ "$distribution" != "arch" && "$distribution" != "debian" ]]; then
        log_error "Usage: $0 [arch|debian]"
        exit 1
    fi

    local project_root
    project_root="$(dirname "$(dirname "$(realpath "$0")")")"

    local container_path
    container_path="$project_root/containers/$distribution"
    if [ ! -d "$container_path" ]; then
        log_error "Container directory not found: $container_path"
        exit 1
    fi
    declare -gA MAP_SCRCPY_DETAILS
    MAP_SCRCPY_DETAILS["SCRCPY_DOCKERFILE"]="${container_path}/${distribution}.Dockerfile"
    MAP_SCRCPY_DETAILS["SCRCPY_DISTRIBUTION"]="${distribution}"
    MAP_SCRCPY_DETAILS["SCRCPY_CONTAINER_NAME"]="scrcpy_d_${distribution}"
    MAP_SCRCPY_DETAILS["SCRCPY_IMAGE_NAME"]="${MAP_SCRCPY_DETAILS["SCRCPY_CONTAINER_NAME"]}:latest"
    MAP_SCRCPY_DETAILS["SCRCPY_PROJECT_ROOT"]="${project_root}"

    log_info "Dockerfile: ${MAP_SCRCPY_DETAILS["SCRCPY_DOCKERFILE"]}"
    log_info "Distribution: ${MAP_SCRCPY_DETAILS["SCRCPY_DISTRIBUTION"]}"
    log_info "Container Name: ${MAP_SCRCPY_DETAILS["SCRCPY_CONTAINER_NAME"]}"
    log_info "Project Root: ${MAP_SCRCPY_DETAILS["SCRCPY_PROJECT_ROOT"]}"
}
