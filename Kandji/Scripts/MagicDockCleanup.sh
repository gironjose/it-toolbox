#!/bin/bash

# 1. Check if Liftoff is running to avoid interrupting provisioning
if pgrep "Liftoff" > /dev/null; then
    echo "Liftoff is running, aborting process..."
    exit 0
else
    echo "Liftoff is not running, continuing process..."
fi

# 2. Define standard paths
dockutil="/usr/local/bin/dockutil"

# 3. Verify Dock is running
dockProcess=$(pgrep -l "Dock")
until [ "$dockProcess" != "" ]; do
    echo "$(date "+%a %h %d %H:%M:%S"): Dock process not found. Waiting..."
    sleep 2
    dockProcess=$(pgrep -l "Dock")
done
echo "Dock is running. Continuing."

# 4. Get Current User and Wait for Login
currentUser=$(scutil <<< "show State:/Users/ConsoleUser" | awk '/Name :/ { print $3 }' | sed 's/@.*//')

while [[ "$currentUser" == "root" ]] || [[ "$currentUser" == "_mbsetupuser" ]] || [[ "$currentUser" == "loginwindow" ]] || [[ -z "$currentUser" ]]; do
    echo "Current user is $currentUser. Waiting for user session..."
    sleep 5
    currentUser=$(scutil <<< "show State:/Users/ConsoleUser" | awk '/Name :/ { print $3 }' | sed 's/@.*//')
done

echo "User $currentUser is logged in."
uid=$(id -u "$currentUser")

# 5. Install dockutil if not present
if [ ! -e "$dockutil" ]; then
    echo "Dockutil not found. Downloading latest release..."
    url=$(curl --silent --fail "https://api.github.com/repos/kcrawford/dockutil/releases/latest" | awk -F '"' "/browser_download_url/ && /pkg\"/ { print \$4; exit }")
    expectedTeamID="Z5J8CJBUWC"
    
    tempDirectory=$(mktemp -d "/private/tmp/dockutil.XXXXXX")
    curl --location --silent "$url" -o "$tempDirectory/Dockutil.pkg"
    
    # Verify Signature
    teamID=$(/usr/sbin/spctl -a -vv -t install "$tempDirectory/Dockutil.pkg" 2>&1 | awk -F '[()]' '/origin=/ {print $(NF-1)}')
    
    if [ "$expectedTeamID" = "$teamID" ]; then
        echo "Package verified. Installing..."
        installer -pkg "$tempDirectory/Dockutil.pkg" -target /
    else 
        echo "Verification failed. Expected $expectedTeamID, got $teamID. Aborting."
        rm -Rf "$tempDirectory"
        exit 1
    fi
    rm -Rf "$tempDirectory"
else
    echo "Dockutil already installed at $dockutil"
fi

# 6. Setup Dock Configuration
plist="/Users/$currentUser/Library/Preferences/com.apple.dock.plist"
dockApps=(
    "/System/Applications/App Store.app"
    "/System/Applications/Calendar.app"
    "/Applications/1Password.app"
    "/Applications/Privileges.app"
    "/Applications/Google Chrome.app"
    "/Applications/Slack.app"
    "/Applications/zoom.us.app"
    "/Applications/Kandji Self Service.app"
    "/System/Applications/System Settings.app"
)

# Function to run commands as the user
runAsUser() {
    launchctl asuser "$uid" sudo -u "$currentUser" "$@"
}

# 7. Modify the Dock
echo "Clearing existing Dock items..."
runAsUser "$dockutil" --remove all --no-restart "$plist"
sleep 2

echo "Adding new Dock items..."
for app in "${dockApps[@]}"; do
    if [[ -e "$app" ]]; then
        echo "Adding $app"
        runAsUser "$dockutil" --add "$app" --no-restart "$plist"
    else
        echo "App not found: $app"
    fi
done

# 8. Finalize
echo "Restarting Dock..."
killall -KILL Dock

exit 0