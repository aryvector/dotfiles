# Made by aryshell; read at the end of config.fish. The prompt of the theme, also in a shell that is already open when
# the theme changes, and the theme's fetch as greeting.
status is-interactive; or exit 0

# The prompt from before, for the day the theme is switched off: fish keeps its own only until another takes the name.
for name in fish_prompt fish_right_prompt
    functions -q $name; and not functions -q __aryshell_old_$name; and functions -c $name __aryshell_old_$name
end

function __aryshell_prompt --on-event fish_prompt
    set -l now (path resolve "{{data}}/current/prompt.fish")
    test "$now" = "$__aryshell_now"; and return
    set -g __aryshell_now $now
    source $now
end
__aryshell_prompt

# Smaller than this the pictures break, and a small tile is for work anyway.
function fish_greeting
    test $COLUMNS -ge 82 -a $LINES -ge 18 -a -e "{{data}}/fetch/config.jsonc"
    and command -q fastfetch
    and fastfetch
end
# The theme's fetch, in kitty with its picture.
function fastfetch
    set -l kitty "{{data}}/fetch/kitty.jsonc"
    if test (count $argv) = 0 -a "$TERM" = xterm-kitty -a -e "$kitty"
        command fastfetch -c "$kitty"
    else if test (count $argv) = 0 -a -e "{{data}}/fetch/config.jsonc" -a -n "$__aryshell_grounds"   # in Code, see prompt.fish
        command fastfetch -c "{{data}}/fetch/config.jsonc" --pipe false | sed -E $__aryshell_grounds
    else if test (count $argv) = 0 -a -e "{{data}}/fetch/config.jsonc"
        command fastfetch -c "{{data}}/fetch/config.jsonc"
    else
        command fastfetch $argv
    end
end
if test -x "{{data}}/code.sh"
    function code --wraps code
        "{{data}}/code.sh" $argv
    end
end
