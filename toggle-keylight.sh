#!/bin/bash

# Raycast Script Command Template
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

# Function to find Key Light IP
find_keylight_ip() {
    # Get local network range
    LOCAL_IP=$(ifconfig | grep "inet " | grep -v 127.0.0.1 | awk '{print $2}' | head -1)
    NETWORK=$(echo $LOCAL_IP | cut -d. -f1-3)

    # Scan IPs in parallel
    for i in {1..254}; do
        (
            response=$(timeout 1 curl -s "http://${NETWORK}.$i:9123/elgato/lights" 2>/dev/null)
            if [[ $? -eq 0 && -n "$response" ]] && echo "$response" | grep -q "lights"; then
                echo "${NETWORK}.$i"
                exit 0
            fi
            echo "$response"
        ) &

        # Run only 20 processes at a time
        if (( i % 20 == 0 )); then
            wait
        fi
    done
    wait
}

# Check if we have a cached IP that's still valid
if [[ -f "$CACHE_FILE" ]]; then
    CACHED_IP=$(cat "$CACHE_FILE")
    CACHE_AGE=$(($(date +%s) - $(stat -f %m "$CACHE_FILE" 2>/dev/null || echo 0)))

    if [[ $CACHE_AGE -lt $CACHE_TIMEOUT ]]; then
        # Test cached IP
        if timeout 2 curl -s "http://$CACHED_IP:9123/elgato/lights" >/dev/null 2>&1; then
            KEYLIGHT_IP="$CACHED_IP"
            echo "Using cached IP: $KEYLIGHT_IP"
        fi
    fi
fi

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
current_state=$(curl -s "http://$KEYLIGHT_IP:9123/elgato/lights" | grep -o '"on":[01]' | cut -d: -f2)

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
