#!/bin/bash

# This script creates the actual script that SAP Privileges will call

# Create the directory if it doesn't exist
mkdir -p "/Library/Application Support/Privileges"

# Create the privileges_changed.sh script
cat << 'EOF' > "/Library/Application Support/Privileges/privileges_changed.sh"
#!/bin/bash

# Privileges change script with Slack notifications
# Arguments from SAP Privileges: $1=username, $2=privilege_level, $3=reason

USERNAME="$1"
PRIVILEGE_LEVEL="$2"
REASON="$3"

# Get system information
HOSTNAME=$(hostname)
SERIAL=$(system_profiler SPHardwareDataType | awk '/Serial Number/{print $4}')
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
COMPUTER_NAME=$(scutil --get ComputerName)
MACOS_VERSION=$(sw_vers -productVersion)
MODEL=$(system_profiler SPHardwareDataType | awk '/Model Name/{print $3" "$4" "$5}' | head -1)
IP_ADDRESS=$(ifconfig | grep "inet " | grep -v 127.0.0.1 | awk '{print $2}' | head -1)
FULL_NAME=$(dscl . -read /Users/$USERNAME RealName | tail -1 | sed 's/^ *//')
PRIVILEGES_VERSION=$(defaults read /Applications/Privileges.app/Contents/Info.plist CFBundleShortVersionString 2>/dev/null || echo "Unknown")
TIME_ZONE=$(date +%Z)
UPTIME=$(uptime | awk '{print $3,$4}' | sed 's/,//')

# Your Slack webhook URL
SLACK_WEBHOOK="#INSERT WEBHOOK HERE"

# Create Slack message based on privilege level
if [[ "$PRIVILEGE_LEVEL" == "admin" ]]; then
    COLOR="warning"
    EMOJI="⚠️"
    ACTION="granted admin privileges"
    TITLE="Admin Privileges Granted"
else
    COLOR="good"
    EMOJI="✅"
    ACTION="revoked admin privileges"
    TITLE="Admin Privileges Revoked"
fi

# Format reason text for prominence
if [[ -n "$REASON" && "$REASON" != "" ]]; then
    REASON_DISPLAY="$REASON"
    TITLE_WITH_REASON="$EMOJI $TITLE"
else
    REASON_DISPLAY="No reason provided"
    TITLE_WITH_REASON="$EMOJI $TITLE"
fi

# JSON-escape function
json_escape() {
    echo "$1" | sed 's/\\/\\\\/g; s/"/\\"/g; s/	/\\t/g; s/$/\\n/g' | tr -d '\n'
}

# Escape variables for JSON
USERNAME_ESCAPED=$(json_escape "$USERNAME")
FULL_NAME_ESCAPED=$(json_escape "$FULL_NAME")
COMPUTER_NAME_ESCAPED=$(json_escape "$COMPUTER_NAME")
MODEL_ESCAPED=$(json_escape "$MODEL")
REASON_DISPLAY_ESCAPED=$(json_escape "$REASON_DISPLAY")
HOSTNAME_ESCAPED=$(json_escape "$HOSTNAME")

# Create Slack payload
SLACK_PAYLOAD=$(cat <<PAYLOAD
{
    "username": "SAP Privileges",
    "icon_emoji": ":shield:",
    "attachments": [
        {
            "color": "$COLOR",
            "title": "$TITLE_WITH_REASON",
            "text": "🔍 *Reason:* $REASON_DISPLAY",
            "fields": [
                {
                    "title": "User",
                    "value": "$USERNAME ($FULL_NAME)",
                    "short": true
                },
                {
                    "title": "Computer",
                    "value": "$COMPUTER_NAME",
                    "short": true
                },
                {
                    "title": "Serial Number",
                    "value": "$SERIAL",
                    "short": true
                },
                {
                    "title": "IP Address",
                    "value": "$IP_ADDRESS",
                    "short": true
                },
                {
                    "title": "Model",
                    "value": "$MODEL",
                    "short": true
                },
                {
                    "title": "macOS Version",
                    "value": "$MACOS_VERSION",
                    "short": true
                },
                {
                    "title": "Privileges Version",
                    "value": "$PRIVILEGES_VERSION",
                    "short": true
                },
                {
                    "title": "System Uptime",
                    "value": "$UPTIME",
                    "short": true
                },
                {
                    "title": "Hostname",
                    "value": "$HOSTNAME",
                    "short": true
                },
                {
                    "title": "Timezone",
                    "value": "$TIME_ZONE",
                    "short": true
                },
                {
                    "title": "Timestamp",
                    "value": "$TIMESTAMP",
                    "short": false
                }
            ]
        }
    ]
}
PAYLOAD
)

# Send to Slack
curl -X POST \
    -H "Content-type: application/json" \
    --data "$SLACK_PAYLOAD" \
    --max-time 10 \
    --silent \
    "$SLACK_WEBHOOK"

# Log locally as backup
LOG_MESSAGE="[$TIMESTAMP] $USERNAME $ACTION on $COMPUTER_NAME ($SERIAL). Reason: $REASON"
echo "$LOG_MESSAGE" >> /var/log/privileges_changes.log

# Log to system log as well
logger -t "SAP-Privileges" "$LOG_MESSAGE"

exit 0
EOF

# Make the script executable
chmod +x "/Library/Application Support/Privileges/privileges_changed.sh"

# Verify the script was created successfully
if [[ -f "/Library/Application Support/Privileges/privileges_changed.sh" ]]; then
    echo "SUCCESS: Privileges change script installed successfully"
    ls -la "/Library/Application Support/Privileges/privileges_changed.sh"
    exit 0
else
    echo "ERROR: Failed to create privileges change script"
    exit 1
fi