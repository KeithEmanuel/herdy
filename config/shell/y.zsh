# herdy: cd to yazi's last directory on exit (bash/zsh — same wrapper, the
# standard pattern from yazi's own docs, ported here to match the fish
# version's exact behavior: cd only if the dir actually changed).
function y() {
	local tmp
	tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
	yazi "$@" --cwd-file="$tmp"
	if IFS= read -r -d '' cwd < "$tmp"; then
		[ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
	fi
	rm -f -- "$tmp"
}
