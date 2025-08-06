#!/bin/bash

# Raycast Script Command Template
# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Set Key Light Brightness
# @raycast.mode fullOutput
# @raycast.packageName Elgato Lights
# @raycast.description Set brightness level for Elgato Key Light Air
# @raycast.author Dan Golant
# @raycast.argument1 {"type": "text", "placeholder": "Brightness (1-100)"}

CACHE_FILE="/tmp/keylight_ip_cache.txt"
CACHE_TIMEOUT=300  # 5 minutes

BRIGHTNESS=$1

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
        ) &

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

    if [[ -z "$KEYLIGHT_IP" ]]; then
        echo "❌ Key Light not found on network"
        exit 1
    fi

    # Cache the IP
    echo "$KEYLIGHT_IP" > "$CACHE_FILE"
    echo "Found Key Light at: $KEYLIGHT_IP"
fi



# Validate brightness input
if [[ ! "$BRIGHTNESS" =~ ^[0-9]+$ ]] || [[ "$BRIGHTNESS" -lt 1 ]] || [[ "$BRIGHTNESS" -gt 100 ]]; then
    echo "Error: Brightness must be a number between 1 and 100"
    exit 1
fi

echo "Setting Key Light brightness to ${BRIGHTNESS}%..."

# Send brightness command (also turn on the light)
response=$(curl -s -X PUT "http://$KEYLIGHT_IP:9123/elgato/lights" \
    -H "Content-Type: application/json" \
    -d "{\"lights\":[{\"on\":1,\"brightness\":$BRIGHTNESS}]}")

if [[ $? -eq 0 ]]; then
    echo "Key Light brightness set to ${BRIGHTNESS}%"
else
    echo "Failed to set brightness"
    echo "$response"
    exit 1
fi
