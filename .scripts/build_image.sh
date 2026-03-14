#!/usr/bin/bash

source "$(dirname "$(realpath "$0")")/common.sh"

if [ -z "$1" ]; then
    echo "Usage: "$(basename $0) " [debian|arch]"
    exit 1
fi

load_container_details "$1"

IMAGE_NAME="${MAP_SCRCPY_DETAILS["SCRCPY_CONTAINER_NAME"]}:latest"
MAP_SCRCPY_DETAILS["SCRCPY_IMAGE_NAME"]="$IMAGE_NAME"


docker build -f ../containers/builder.Dockerfile -t scrcpy-builder ../ && \
    docker build \
        -f "${MAP_SCRCPY_DETAILS["SCRCPY_DOCKERFILE"]}" \
        -t "${MAP_SCRCPY_DETAILS["SCRCPY_IMAGE_NAME"]}" \
        "${MAP_SCRCPY_DETAILS["SCRCPY_PROJECT_ROOT"]}" || \
    { log_error "Failed to build the Docker image. Please check the error messages above."; exit 1; }   


# echo "${MAP_SCRCPY_DETAILS["SCRCPY_DOCKERFILE"]}"
# echo "${MAP_SCRCPY_DETAILS["SCRCPY_DISTRIBUTION"]}"
# echo "${MAP_SCRCPY_DETAILS["SCRCPY_CONTAINER_NAME"]}"