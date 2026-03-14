#!/usr/bin/bash

export MOCK_ACTIONS=true

cmd="/usr/share/scrcpy.d/connect_scrcpy.sh"

if [ ! -f "${cmd}" ]; then
    echo "Error: ${cmd} not found. Please ensure the connect_scrcpy.sh script is present in the image to run the coverage test."
    exit 1
fi

"${cmd}" --register --device xyz --packages || \
    { echo "Failed to execute connect_scrcpy.sh. Please check the error messages above."; exit 1; }

config_path="/root/.config/scrcpy.d/scrcpy.d.cfg"

if [ ! -f "${config_path}" ]; then
    echo "Configuration file not found: ${config_path}. Please ensure the configuration file is present in the image to run the coverage test."
    exit 1
fi

source "${config_path}" || \
    { echo "Failed to source the configuration file. Please check the error messages above."; exit 1; }

if [ "${SCRSCP_DISPLAY}" != ":0" ]; then
    echo "SCRSCP_DISPLAY is not set to :0. Please set it to :0 to run the coverage test."
    exit 1
fi

if [ "${SCRSCP_XAUTHORITY}" != "/root/.Xauthority" ]; then
    echo "SCRSCP_XAUTHORITY is not set to /root/.Xauthority. Please set it to /root/.Xauthority to run the coverage test."
    exit 1
fi

if [ "${SCRSCP_DEVICE_ID}" != "xyz" ]; then
    echo "SCRSCP_DEVICE_ID is not set to xyz. Please set it to the test device ID (e.g., xyz) to run the coverage test."
    exit 1
fi

service_definition="/etc/systemd/system/connect_scrcpy.service"


if [ ! -f "${service_definition}" ]; then
    echo "Service definition file not found: ${service_definition}. Please ensure the service is set up correctly to run the coverage test."
    exit 1
fi

# Check required lines in service definition
required_lines=(
    'Environment=DISPLAY=:0'
    'Environment=XAUTHORITY=/root/.Xauthority'
    'ExecStart=/usr/share/scrcpy.d/connect_scrcpy.sh'
    'StandardOutput=append:/var/log/connect_scrcpy.log'
    'StandardError=append:/var/log/connect_scrcpy.log'
)

for line in "${required_lines[@]}"; do
    if ! grep -qF "$line" "$service_definition"; then
        echo "Missing required line in service definition: $line"
        exit 1
    fi
done

exit 0