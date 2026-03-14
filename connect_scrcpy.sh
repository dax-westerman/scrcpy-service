#!/usr/bin/bash

MOCK_ACTIONS=${MOCK_ACTIONS:-false}
RESTART_DELAY=${RESTART_DELAY:-1}

SERVICE_DEFINITION=/etc/systemd/system/scrcpy.d.service
SERVICE_LOG=/run/scrcpy.d/connect_scrcpy.log

SERVICE_MODE=false
if [ -n "$INVOCATION_ID" ]; then
    SERVICE_MODE=true
fi

START_INFO_COLOR="\033[0;32m" # Green
START_ERROR_COLOR="\033[0;31m" # Red
START_WARNING_COLOR="\033[0;33m" # Yellow
END_COLOR="\033[0m"

# Setting file descriptor 3, depending on the mode of execution
if [ "$SERVICE_MODE" = true ]; then
    # Set to SERVICE_LOG for service mode
    START_INFO_COLOR=""
    START_ERROR_COLOR=""
    START_WARNING_COLOR=""
    END_COLOR=""
    exec 3>>"$SERVICE_LOG" || exec 3>&2
else
    # Set to stderr for normal mode
    exec 3>&2
fi

########################################################################
# ------------------------ BEGIN logging SECTION -----------------------
########################################################################

function log_info() {
    echo -e "${START_INFO_COLOR}[INFO] $1${END_COLOR}" >&3
}

function log_error() {
    echo -e "${START_ERROR_COLOR}[ERROR] $1${END_COLOR}" >&3
}

function log_warning() {
    echo -e "${START_WARNING_COLOR}[WARNING] $1${END_COLOR}" >&3
}

function log_newline() {
    echo "" >&3
}

########################################################################
# ------------------------- END logging SECTION ------------------------
########################################################################


########################################################################
# ---------------- BEGIN systemd service script SECTION ----------------
########################################################################

function reload_daemon() {
    log_info "Reloading systemd daemon..."
    if [ "$MOCK_ACTIONS" = true ]; then
        log_info "Mock mode enabled. Skipping daemon reload."
        return
    fi
    sudo systemctl daemon-reload
}

function enable_service() {
    log_info "Enabling the service..."
    if [ "$MOCK_ACTIONS" = true ]; then
        log_info "Mock mode enabled. Skipping service enable."
        return
    fi
    sudo systemctl enable "$(basename "$SERVICE_DEFINITION")"
}

function start_service() {
    log_info "Starting the service..."
    if [ "$MOCK_ACTIONS" = true ]; then
        log_info "Mock mode enabled. Skipping service start."
        return
    fi
    sudo systemctl start "$(basename "$SERVICE_DEFINITION")"
}

function get_display_number() {
    if [ -z "$DISPLAY" ]; then
        log_info "DISPLAY environment variable is not set. Defaulting to :0"
        echo ":0"
    else
        echo "$DISPLAY"
    fi
}

function get_xauthority() {
    if [ -z "$XAUTHORITY" ]; then
        log_info "XAUTHORITY environment variable is not set. Defaulting to ~/.Xauthority"
        echo "$HOME/.Xauthority"
    else
        echo "$XAUTHORITY"
    fi
}

function check_if_scrcpy_available() {
    if ! command -v scrcpy &> /dev/null; then
        if [ "$AUTO_INSTALL_PACKAGES" = false ]; then
            log_warning "scrcpy command not found."
            read -p "Do you want to install scrcpy? (y/n): " -n 1 -r
            log_newline
        else
            REPLY="y"
        fi
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            if [[ "$OSTYPE" == "linux-gnu"* ]]; then
                if command -v apt &> /dev/null; then
                    sudo apt update && sudo apt install scrcpy -y
                elif command -v pacman &> /dev/null; then
                    sudo pacman -Syu scrcpy
                else
                    log_error "Unsupported package manager. Please install scrcpy manually."
                    exit 1
                fi
            else
                log_error "Unsupported operating system. Please install scrcpy manually."
            fi
        else
            log_error "scrcpy is required. Exiting."
        fi
        exit 1
    fi
}

function check_if_adb_available() {
    if ! command -v adb &> /dev/null; then
        if [ "$AUTO_INSTALL_PACKAGES" = false ]; then
            
            log_warning "adb command not found."
            read -p "Do you want to install adb? (y/n): " -n 1 -r
            log_newline
        else
            REPLY="y"
        fi
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            if [[ "$OSTYPE" == "linux-gnu"* ]]; then
                if command -v apt &> /dev/null; then
                    sudo apt update && sudo apt install -y adb
                elif command -v pacman &> /dev/null; then
                    sudo pacman -Syu android-tools
                else
                    log_error "Unsupported package manager. Please install adb manually."
                    exit 1
                fi
            else
                log_error "Unsupported operating system. Please install adb manually."
                exit 1
            fi
        else
            log_error "adb is required. Exiting."
            exit 1
        fi
    fi
}

function restart_adb_server() {
    log_info "Restarting adb server..."
    adb kill-server
    adb start-server
    log_info "adb server restarted."
}

function get_config_path(){
    local config_path="$HOME/.config/scrcpy.d/scrcpy.d.cfg"
    echo "$config_path"
}

function read_config() {
    local config_path
    config_path=$(get_config_path)
    if [ -f "$config_path" ]; then
        source "$config_path"
        log_info "Configuration loaded from $config_path"
    else
        log_error "Configuration file not found at $config_path. Please run the script in normal mode to initialize the configuration."
        exit 1
    fi
}

function init_config() {

    local device_id="$1"

    log_info "Initializing configuration..."
    local config_path=$(get_config_path)

    if [ ! -f "$config_path" ] || [ "$FORCE" = true ]; then

        if [ ! -z "$device_id" ]; then
            log_info "Using provided device ID: $device_id"
        else
            log_info "Ensure that USB debugging is enabled, plug in your phone with a data cable, and Allow USB debugging on your device."
            read -p "Press Enter to continue..."
            log_info "Checking for connected devices..."

            local device_id="$(adb devices | awk 'NR>1 && NF>0 {print $1}')"
            local attempt=1
            while [ -z "$device_id" ]; do
                log_warning "No devices found. Please connect your device and allow USB debugging."
                read -p "Press Enter to retry..."
                device_id="$(adb devices | awk 'NR>1 && NF>0 {print $1}')"
                attempt=$((attempt + 1))
                if [ $attempt -gt 5 ]; then
                    log_error "Failed to detect device after 5 attempts. Exiting."
                    exit 1
                fi
            done
            log_info "Device detected: $device_id"
        fi
        
        log_info "Creating configuration directory at $config_dir..."
        mkdir -p "$(dirname "$config_path")"

        local display_number
        local xauthority
        display_number=$(get_display_number)
        xauthority=$(get_xauthority)
        
        sudo tee "$config_path" > /dev/null <<EOF
SCRSCP_DISPLAY=$display_number
SCRSCP_XAUTHORITY=$xauthority
SCRSCP_DEVICE_ID=$device_id
EOF
        log_info "Configuration initialized successfully at $config_path"
    fi
    # Check if adb is available
    check_if_adb_available && \
        check_if_scrcpy_available
}


function register_service() {

    local device_id="$1"
    local script_cmd="$2"

    if [ -f "$SERVICE_DEFINITION" ]; then
        log_warning "Service definition already exists at $SERVICE_DEFINITION"
        read -p "Do you want to overwrite it? (y/n): " -n 1 -r
        log_newline
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_error "Aborting service registration."
            exit 1
        fi
    fi

    init_config "${device_id}"

    read_config

    sudo tee "$SERVICE_DEFINITION" > /dev/null <<EOF
[Unit]
Description=Auto-connect scrcpy for Galaxy A71
After=network.target

[Service]
Type=simple
RuntimeDirectory=scrcpy.d
Environment=DISPLAY=$SCRSCP_DISPLAY
Environment=XAUTHORITY=$SCRSCP_XAUTHORITY
Environment=XDG_RUNTIME_DIR=/run/scrcpy.d
ExecStart=$script_cmd
StandardOutput=append:$SERVICE_LOG
StandardError=append:$SERVICE_LOG
Restart=always
User=dax

[Install]
WantedBy=multi-user.target
EOF

    log_info "Service definition created at $SERVICE_DEFINITION"
    
    if [ $? -ne 0 ]; then
        log_error "Failed to create service definition. Please check your permissions."
        exit 1
    fi

    reload_daemon && \
    enable_service && \
    start_service
}

function copy_script_to_local_bin() {
    local script_path="$(realpath "${BASH_SOURCE[0]}")"
    local local_bin_dir="$HOME/.local/bin"
    local script_cmd="${local_bin_dir}/$(basename "${script_path}")"

    if [ -f "$script_cmd" ]; then
        log_warning "Script already exists at $script_cmd"
        read -p "Do you want to overwrite it? (y/n): " -n 1 -r
        log_newline
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_error "Aborting script copy."
            exit 1
        fi
    fi

    cp "$script_path" "$script_cmd" && \
        chmod +x "$script_cmd" && \
        chown "$(whoami)" "$script_cmd" || \
        { log_error "Failed to copy the script to ${script_cmd}. Please check your permissions."; exit 1; }

    echo "${script_cmd}"
}

########################################################################
# ----------------- END systemd service script SECTION -----------------
########################################################################

if [ -n "$INVOCATION_ID" ]; then

    if [ -z "$SCRSCP_DEVICE_ID" ]; then
        read_config
    fi

    while true; do
        log_info "Waiting for device $SCRSCP_DEVICE_ID to be available..."
        adb -s "$SCRSCP_DEVICE_ID" wait-for-device
        log_info "Device $SCRSCP_DEVICE_ID is now available. Starting scrcpy..."
        scrcpy -s "$SCRSCP_DEVICE_ID"
        exit_code=$?
        USER_CLOSED_APP=$((exit_code == 0))
        PHONE_DISCONNECTED=$((exit_code == 2))
        ADB_CONNECTION_STATE=$(( "$(adb -s "$SCRSCP_DEVICE_ID" get-state 2>&1)" != "device" ))

        if [ $USER_CLOSED_APP -eq 1 ]; then
            log_info "scrcpy was closed by the user. Restarting when the device becomes available again."

            
        elif [ $PHONE_DISCONNECTED -eq 1 ] || [ $ADB_CONNECTION_STATE -eq 1 ]; then
            log_warning "Device $SCRSCP_DEVICE_ID disconnected. Restarting scrcpy when it becomes available again."
        else
            log_error "scrcpy exited with an unexpected error (exit code: $exit_code). Restarting..."
        fi
        
        log_info "scrcpy exited. Restarting in ${RESTART_DELAY} seconds..."
        sleep "$RESTART_DELAY"
    done

else

    REGISTER_SERVICE=false
    SCRSCP_DEVICE_ID=""
    AUTO_INSTALL_PACKAGES=false
    FORCE=false

    while [ $# -gt 0 ]; do
        case "$1" in
            --register|-r)
                REGISTER_SERVICE=true
                ;;
            --start)
                sudo systemctl start scrcpy.d.service
                exit 0
                ;;
            --stop)
                sudo systemctl stop scrcpy.d.service
                exit 0
                ;;
            --device|-d)
                shift
                if [ -z "$1" ]; then
                    log_error "No device ID provided after --device option."
                    exit 1
                fi
                SCRSCP_DEVICE_ID="$1"
                log_info "Using device ID: $SCRSCP_DEVICE_ID"
                ;;
            --packages)
                AUTO_INSTALL_PACKAGES=true
                ;;
            --force|-f)
                FORCE=true
                ;;
            --help|-h)
                log_info "Usage: $0 [options]"
                log_info "Options:"
                log_info "  --register, -r                          Register the script as a systemd service"
                log_info "  --device <device_id>, -d <device_id>    Specify the device ID to connect to (optional)"
                log_info "  --adb                                   Automatically install adb if it's not found (optional)"
                log_info "  --packages                              Automatically install adb and scrcpy if they're not found (optional)"
                log_info "  --force, -f                             Force re-registration of the service even if it already exists (use with caution)"
                log_info "  --help, -h                              Show this help message"
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                log_info "Use --help to see available options."
                exit 1
                ;;
        esac
        shift
    done

    if [ "$REGISTER_SERVICE" = false ]; then
        log_warning "This script is intended to be run as a systemd service. Use the \033[0;32m--register\033[0m option to set it up."
        exit 1
    fi

    log_info "Registering the service..."
    script_cmd=$(copy_script_to_local_bin)
    register_service "${SCRSCP_DEVICE_ID}" "${script_cmd}"
    log_info "Service registered successfully."
    log_info "You can check the service status with: sudo systemctl status connect_scrcpy.service"
    log_info "Logs will be available at: $SERVICE_LOG"
    log_info "Tailing the log file (ctrl-c to stop)..."

    tail -n 20 -f "${SERVICE_LOG}"

fi






