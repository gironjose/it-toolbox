#!/bin/bash

# Define the app name and paths
APP_NAME="" #include App name with .app
APP_PATH="/Applications/$APP_NAME"

echo "Starting removal of $APP_NAME..."

# 1. Quit the application if it is running
if pgrep -x "DeepL" > /dev/null; then
    echo "Closing $APP_NAME..."
    osascript -e "quit app \"$APP_NAME\""
    sleep 2
fi

# 2. Remove the main application (requires sudo)
if [ -d "$APP_PATH" ]; then
    echo "Removing application from /Applications..."
    sudo rm -rf "$APP_PATH"
else
    echo "Application not found in /Applications."
fi

# 3. Clean up Library files (user-specific)
echo "Cleaning up support files..."
PATHS_TO_REMOVE=(
    "$HOME/Library/Application Support/DeepL"
    "$HOME/Library/Caches/com.linguee.DeepLLauncher"
    "$HOME/Library/Preferences/com.linguee.DeepLLauncher.plist"
    "$HOME/Library/Logs/DeepL"
)

for path in "${PATHS_TO_REMOVE[@]}"; do
    if [ -e "$path" ]; then
        rm -rf "$path"
        echo "Deleted: $path"
    fi
done

echo "Removal complete."