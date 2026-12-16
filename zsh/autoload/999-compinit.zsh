autoload -Uz compinit && compinit
zstyle ":completion:*" menu select
zstyle ":completion:*" matcher-list "m:{a-z}={A-Za-z}"
zstyle ":completion:*" format "%B%d%b"
zstyle ":completion:*:*:make:*" tag-order "targets"
zstyle ":completion:*:*:make:*:targets" call-command true

# [Shift-Tab]
bindkey "${terminfo[kcbt]}" reverse-menu-complete

eval "$(kubectl completion zsh)"
