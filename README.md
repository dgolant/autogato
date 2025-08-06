# Autogato - Automation for the Elgato Key Light Air

This repo contains two scripts, and includes annotations that make it compatible with Raycast.

## Background

If you own an Elgato Key Light Air, you may have run into the fact that the light can only be controlled by the Elgato app (which does not offer widgets on iOS), or by the MacOS/Windows app, but not through Alexa, Google Home, etcetera. I was tired of reaching for my phone, and the desktop app would often need to be restarted after my Mac went to sleep.

These scripts discover the Elgato light on your network's IP, and then send HTTP requests to it, obviating the need for another menu bar app. It also contains all the annotations necessary to make them compatible with Raycast.
## Features

- **Toggle Key Light** - Turn light on/off instantly
- **Set Brightness** - Control brightness level (1-100%)
- **Smart IP Discovery** - Automatically finds your Key Light on the network
- **IP Caching** - Fast subsequent calls with 5-minute cache
- **Network Resilience** - Handles IP address changes gracefully
- **Raycast Integration** - Ready-to-use Raycast script commands

## Prerequisites

- macOS (optionally with Raycast installed)
- Elgato Key Light Air on the same network
- `curl` command (pre-installed on macOS)

## Setup Instructions

### 1. Clone/Download Scripts
All scripts are located in this directory and ready to use.

### 2. Test the Scripts
First, test the smart toggle script to ensure it can find your Key Light:

```bash
./smart-toggle-keylight.sh
```

You should see output like:
```
Finding and toggling Key Light...
Found Key Light at: 192.168.4.35
✅ Key Light turned on
```

### 3. Set Up Raycast Integration

#### Option A: Symlinks (Recommended)
Create symlinks to your Raycast scripts directory:

```bash
# Create Raycast scripts directory if it doesn't exist
mkdir -p ~/.raycast-scripts

# Create symlinks for the main scripts
ln -s "$(pwd)/smart-toggle-keylight.sh" ~/.raycast-scripts/
ln -s "$(pwd)/set-keylight-brightness.sh" ~/.raycast-scripts/
```

#### Option B: Copy Scripts
Alternatively, copy the scripts directly:

```bash
cp smart-toggle-keylight.sh ~/.raycast-scripts/
cp set-keylight-brightness.sh ~/.raycast-scripts/
```

### 4. Refresh Raycast
- Open Raycast
- Go to **Extensions** → **Script Commands**
- Add `~/.raycast-scripts` as a script directory (if not already added)
- Refresh or restart Raycast

## Usage

### In Raycast
- Open Raycast (⌘ + Space)
- Type "Smart Toggle Key Light" to toggle on/off
- Type "Set Key Light Brightness" to adjust brightness

### Command Line
```bash
# Toggle light
./toggle-keylight.sh

# Set brightness to 75%
./set-keylight-brightness.sh 75
```

## TODO
1. Make Keylight Brightness command discover IP
2. Test in ZSH. This seems to work in bash terminals but seems to crash zsh.
3.figure out why it crashed VS code terminal
