#!/usr/bin/bash

scripts_dir="$(dirname "$(realpath "$0")")"
containers_dir="$(dirname "$scripts_dir")/containers"
project_root="$(dirname "$containers_dir")"

source "${scripts_dir}/common.sh"

if [ -z "$1" ]; then
    echo "Usage: "$(basename $0) " [debian|arch]"
    exit 1
fi

load_container_details "$1"

image_name="${MAP_SCRCPY_DETAILS["SCRCPY_CONTAINER_NAME"]}:latest"


DOCKER_BUILDKIT=1 docker build --output type=image,compression=zstd -f "${containers_dir}/builder.Dockerfile" -t scrcpy-builder "${project_root}" && \
    DOCKER_BUILDKIT=1 docker build --output type=image,compression=zstd \
        -f "${MAP_SCRCPY_DETAILS["SCRCPY_DOCKERFILE"]}" \
        -t "${MAP_SCRCPY_DETAILS["SCRCPY_IMAGE_NAME"]}" \
        "${MAP_SCRCPY_DETAILS["SCRCPY_PROJECT_ROOT"]}" || \
    { log_error "Failed to build the Docker image. Please check the error messages above."; exit 1; }
