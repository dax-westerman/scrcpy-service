#!/usr/bin/bash

scripts_dir="$(dirname "$(realpath "$0")")"
containers_dir="$(dirname "$scripts_dir")/containers"
project_root="$(dirname "$containers_dir")"

source "${scripts_dir}/common.sh"



ditros=("debian" "arch")

for distro in "${ditros[@]}"; do
    
    load_container_details "${distro}"
    log_info "Cleaning up Docker images and containers for ${distro}..."
    container_name="${MAP_SCRCPY_DETAILS["SCRCPY_CONTAINER_NAME"]}"
    image_name="${MAP_SCRCPY_DETAILS["SCRCPY_IMAGE_NAME"]}"
    docker rm -f "$container_name" &> /dev/null && \
         log_info "Removed container: $container_name" || \
         log_warning "Container $container_name does not exist or could not be removed."
    docker rmi -f "$image_name" &> /dev/null && \
         log_info "Removed image: $image_name" || \
         log_warning "Image $image_name does not exist or could not be removed."
    log_info "Cleanup completed for ${distro}."
    
done

docker rm -f scrcpy-builder &> /dev/null && \
     log_info "Removed builder container: scrcpy-builder" || \
     log_warning "Builder container scrcpy-builder does not exist or could not be removed."
docker rmi -f scrcpy-builder &> /dev/null && \
     log_info "Removed builder image: scrcpy-builder" || \
     log_warning "Builder image scrcpy-builder does not exist or could not be removed."

echo > /dev/null <<EOF
Cleanup completed for all specified distributions.
EOF