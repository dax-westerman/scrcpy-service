#!/usr/bin/bash

export MOCK_ACTIONS=true

/usr/share/scrcpy.d/connect_scrcpy.sh --register --device xyz --packages

config_path="/root/.config/scrcpy.d/scrcpy.d.cfg"
source "${config_path}"

if [ "${SCRSCP_DISPLAY}" != ":0" ]; then
    echo "SCRSCP_DISPLAY is not set to :0. Please set it to :0 to run the coverage test."
    exit 1
fi

if [ "${SCRSCP_XAUTHORITY}" != "/root/.Xauthority"]; then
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