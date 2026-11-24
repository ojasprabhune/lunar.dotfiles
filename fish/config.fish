set fish_greeting

direnv hook fish | source

# added by Antigravity CLI installer
set -gx PATH "/Users/ojasprabhune/.local/bin" $PATH

# opencode
fish_add_path /Users/ojasprabhune/.opencode/bin

# starts iris, no fish autosuggestions
# eval (iris init fish | string collect)
# set -g fish_autosuggestion_enabled 0

