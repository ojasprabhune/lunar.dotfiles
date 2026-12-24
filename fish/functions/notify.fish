function notify
    $argv
    set code $status
    if test $code -eq 0
        osascript -e 'display notification "Finished" with title "Command done"'
        afplay /System/Library/Sounds/Glass.aiff
    else
        osascript -e 'display notification "Failed" with title "Command failed"'
        afplay /System/Library/Sounds/Basso.aiff
    end
    return $code
end
