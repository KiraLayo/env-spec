eval "$(oh-my-posh init bash --config atomic)"

# Git 命令补全
if [ -f /mingw64/share/git/completion/git-completion.bash ]; then
    source /mingw64/share/git/completion/git-completion.bash
fi

# fzf 模糊搜索集成（Ctrl+T 找文件，Ctrl+R 搜历史）
eval "$(fzf --bash)"

# 常用别名
alias ll='ls -lah --color=auto'
alias la='ls -A --color=auto'
alias grep='grep --color=auto'

# scoop-search
SCOOP_EXEC=$(which scoop)
scoop() {
  if [[ "$1" == "search" ]]; then
    scoop-search ${@:2}
  else
    $SCOOP_EXEC $@
  fi
}