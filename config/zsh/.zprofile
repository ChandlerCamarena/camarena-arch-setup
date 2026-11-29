# TTY and other non-session logins don't get environment.d, so point them
# at the same agent. Left alone over ssh, where a forwarded agent wins.
if [[ -z $SSH_CONNECTION ]]; then
    export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.socket"
fi

#if uwsm check may-start; then
#	exec uwsm start hyprland.desktop
#fi
