#!/usr/bin/bash

# Open a bash shell in the container
# Usage: open_container_bash.sh <distribution>

source "$(dirname "$(realpath "$0")")/build_image.sh"

container_name="${MAP_SCRCPY_DETAILS["SCRCPY_CONTAINER_NAME"]}"

if docker container inspect "$container_name" &> /dev/null; then
    log_info "Container $container_name already exists. Removing it..."
    docker rm -f "$container_name"
fi

docker run --rm -it \
    --name "${MAP_SCRCPY_DETAILS["SCRCPY_CONTAINER_NAME"]}" \
    "${MAP_SCRCPY_DETAILS["SCRCPY_IMAGE_NAME"]}" \
    bash

