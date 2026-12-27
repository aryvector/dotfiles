# {{name}}. Made by aryshell from theme.json: change it there.
functions -e _pure_prompt_new_line fish_right_prompt
function fish_prompt
    set -l code $status
    set -l git ''
    set -l err ''
    set -l branch (command -q git; and begin; command git symbolic-ref --short HEAD 2>/dev/null; or command git rev-parse --short HEAD 2>/dev/null; end)
    test -n "$branch"; and set git {{gitPart}}
    test $code -ne 0; and set err {{errorPart}}
    echo -ns \n{{left}} \e'[0m'
end
# The grounds of the prompt and the fetch have places of their own among the colours of kitty. The terminal in Code has none: written out there.
if test "$TERM_PROGRAM" = vscode
    set -g __aryshell_grounds
    for c in 52,{{f52|rgb}} 58,{{f58|rgb}} 59,{{f59|rgb}} 22,{{f22|rgb}} 17,{{f17|rgb}} 53,{{f53|rgb}} 23,{{f23|rgb}}
        set -l c (string split , $c)
        set -a __aryshell_grounds -e "s/8;5;$c[1]([^0-9])/8;2;$c[2];$c[3];$c[4]\1/g"
    end
    functions fish_prompt | sed -E $__aryshell_grounds | source
end
set -g fish_color_normal normal
set -g fish_color_command green --bold
set -g fish_color_keyword green
set -g fish_color_param normal
set -g fish_color_option normal
set -g fish_color_quote white
set -g fish_color_redirection yellow
set -g fish_color_end yellow
set -g fish_color_error red
set -g fish_color_comment brblack
set -g fish_color_autosuggestion brblack
set -g fish_color_operator green
set -g fish_color_escape yellow
set -g fish_color_valid_path --underline
set -g fish_color_search_match --reverse
set -g fish_color_selection --reverse
set -g fish_pager_color_prefix green --bold
set -g fish_pager_color_completion normal
set -g fish_pager_color_description brblack
set -g fish_pager_color_progress brblack
set -g fish_pager_color_selected_background --reverse
