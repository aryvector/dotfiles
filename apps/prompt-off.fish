# The prompt from before, for shells that are open when the theme is switched off.
functions -e fish_prompt fish_right_prompt
for name in fish_prompt fish_right_prompt _pure_prompt_new_line
    for folder in $fish_function_path
        test -f $folder/$name.fish; and source $folder/$name.fish; and break
    end
    functions -q $name; or functions -q __aryshell_old_$name; and functions -c __aryshell_old_$name $name
end
set -ge fish_color_{normal,command,keyword,param,option,quote,redirection,end,error,comment,autosuggestion,operator,escape,valid_path,search_match,selection}
set -ge fish_pager_color_{prefix,completion,description,progress,selected_background}
