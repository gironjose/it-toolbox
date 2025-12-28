#!/bin/zsh

# Used for presentation laptops / loaners to restrict local save to Desktop + Downloads + Documents
# Find all standard users on the system
# Exclude system and admin users
for user in $(dscl . -list /Users | grep -v '^_'); do
  if [[ "$(dscl . -read /Users/$user PrimaryGroupID | awk '{print $2}')" == "20" ]]; then
    
    # Define the target directories
    USER_DESKTOP="/Users/$user/Desktop"
    USER_DOWNLOADS="/Users/$user/Downloads"
    USER_DOCUMENTS="/Users/$user/Documents"
    
    # Check if the directories exist before changing permissions
    if [ -d "$USER_DESKTOP" ]; then
      # Make the folder and its contents read-only for the user
      chmod -R 444 "$USER_DESKTOP"
      # Prevent the user from deleting or creating items in the parent directory
      chflags schg "$USER_DESKTOP"
    fi

    if [ -d "$USER_DOCUMENTS" ]; then
      chmod -R 444 "$USER_DOCUMENTS"
      chflags schg "$USER_DOCUMENTS"
    fi

    if [ -d "$USER_DOWNLOADS" ]; then
      chmod -R 444 "$USER_DOWNLOADS"
      chflags schg "$USER_DOWNLOADS"
    fi
  fi
done

exit 0