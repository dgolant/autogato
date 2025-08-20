#!/bin/bash

# Raycast Script Command Template

# Cleanup function to kill all background processes
cleanup() {
    # Kill all background processes in the same process group
    pkill -P $$
    exit
}

# Set up trap
trap cleanup EXIT INT TERM
# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Smart Toggle Key Light
# @raycast.mode compact
# @raycast.packageName Elgato Lights
# @raycast.description Toggles Elgato Key Light Air
# @raycast.author Dan Golant

CACHE_FILE="/tmp/keylight_ip_cache.txt"
CACHE_TIMEOUT=300  # 5 minutes

echo "Finding and toggling Key Light..."

# Enable debug logging
debug_log() {
    echo "[DEBUG] $1" >&2
}

# Function to find Key Light IP
find_keylight_ip() {
    # Get local network range
    LOCAL_IP=$(ifconfig | grep "inet " | grep -v 127.0.0.1 | awk '{print $2}' | head -1)
    debug_log "Local IP found: $LOCAL_IP"

    NETWORK=$(echo $LOCAL_IP | cut -d. -f1-3)
    debug_log "Scanning network: $NETWORK.0/24"

    # Create a temporary file to signal when we've found the IP
    FOUND_FILE=$(mktemp)
    rm -f "$FOUND_FILE"

    # Scan IPs in parallel
    for i in {1..254}; do
        # Check if another process already found the IP
        if [[ -f "$FOUND_FILE" ]]; then
            break
        fi

        (
            response=$(timeout 1 curl -s "http://${NETWORK}.$i:9123/elgato/lights" 2>/dev/null)
            curl_status=$?
            debug_log "Checking IP ${NETWORK}.$i (curl status: $curl_status)"
            if [[ $curl_status -eq 0 && -n "$response" ]] && echo "$response" | grep -q "lights"; then
                debug_log "Found Key Light at ${NETWORK}.$i!"
                echo "${NETWORK}.$i"
                touch "$FOUND_FILE"
                cleanup
                exit 0
            fi
        ) &

        # Run only 20 processes at a time
        if (( i % 20 == 0 )); then
            wait
        fi
    done
    wait

    # Clean up the temporary file
    rm -f "$FOUND_FILE"
}

# Function to check cached IP and set KEYLIGHT_IP if valid
check_cached_ip() {
    if [[ ! -f "$CACHE_FILE" ]]; then
        debug_log "No cache file found"
        KEYLIGHT_IP=""
        return 1
    fi

    CACHED_IP=$(cat "$CACHE_FILE")
    debug_log "Found cached IP: $CACHED_IP"

    # Test cached IP immediately instead of checking age
    if timeout 2 curl -s "http://$CACHED_IP:9123/elgato/lights" >/dev/null 2>&1; then
        debug_log "Successfully connected to cached IP"
        KEYLIGHT_IP="$CACHED_IP"
        echo "Using cached IP: $KEYLIGHT_IP"
        return 0  # Cache is valid
    else
        debug_log "Cached IP not responding, will scan network"
        KEYLIGHT_IP=""
        return 1
    fi
}

# Try to use cached IP first
check_cached_ip

# If no valid cached IP, find it
if [[ -z "$KEYLIGHT_IP" ]]; then
    echo "Scanning for Key Light..."
    KEYLIGHT_IP=$(find_keylight_ip)
    echo "$KEYLIGHT_IP"
    if [[ -z "$KEYLIGHT_IP" ]]; then
        echo "❌ Key Light not found on network"
        exit 1
    fi

    # Cache the IP
    echo "$KEYLIGHT_IP" > "$CACHE_FILE"
    echo "Found Key Light at: $KEYLIGHT_IP"
fi

# Get current state and toggle
debug_log "Fetching current state from $KEYLIGHT_IP..."
response=$(curl -s "http://$KEYLIGHT_IP:9123/elgato/lights")
debug_log "Response: $response"
current_state=$(echo "$response" | grep -o '"on":[01]' | cut -d: -f2)
debug_log "Current state: $current_state"

if [[ "$current_state" == "1" ]]; then
    new_state=0
    action="off"
else
    new_state=1
    action="on"
fi

# Send toggle command
response=$(curl -s -X PUT "http://$KEYLIGHT_IP:9123/elgato/lights" \
    -H "Content-Type: application/json" \
    -d "{\"lights\":[{\"on\":$new_state}]}")

if [[ $? -eq 0 ]]; then
    echo "✅ Key Light turned $action"
else
    echo "❌ Failed to toggle Key Light"
    # Clear cache on failure
    rm -f "$CACHE_FILE"
    exit 1
fi
