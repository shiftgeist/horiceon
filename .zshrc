# ZSH CONFIG
# Required: curl, docker, git, lsof
# zmodload zsh/zprof # Debug performance (keep @ start)

# Brew
test -d /home/linuxbrew/.linuxbrew && eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
test -d /opt/homebrew/bin/brew && eval "$(/opt/homebrew/bin/brew shellenv zsh)"

###
# Zshrc helper
###

preexec() {
	local after="${1##*|}"
	[[ $after =~ ^[[:space:]]*copy([[:space:]]|$) ]] && _last_cmd="${1%|*}" || _last_cmd="$1"
}

function _zcompile-many() {
	local f
	for f; do zcompile -R -- "$f".zwc "$f"; done
}

function _debug_log() {
	[ "$DEBUG" = "true" ] && echo "DEBUG: $*" >&2
}

function _check-commands() {
	local missing=()

	for cmd in "$@"; do
		if ! command -v "$cmd" &>/dev/null; then
			missing+=("$cmd")
		fi
	done

	if [ ${#missing[@]} -gt 0 ]; then
		echo "Missing commands: ${missing[*]}"
		return 1
	fi

	return 0
}

function _ask() {
	local prompt="$1"
	local response

	echo "$prompt (y/N) "
	read -r response
	[[ $response == [yY] ]] && return 0 || return 1
}

function _link-if-missing() {
	local source="$1"
	local target="$2"
	local use_sudo="${3:-true}"

	[[ -e $target ]] && return 0

	if [[ ! -e $source ]]; then
		echo "No source found for $target at $source, skipping." >&2
		return 1
	fi

	if [[ $use_sudo == true ]]; then
		_ask "$target is missing. Create symlink (sudo required in next step)?" || return 0

		echo "ln -s \"$source\" \"$target\""

		sudo ln -s "$source" "$target"
	else
		ln -s "$source" "$target"
	fi
}

function _detect_platform() {
	case "$(uname -s)" in
		Darwin)
			echo "macos"
			;;
		Linux)
			if grep -qi microsoft /proc/version 2>/dev/null; then
				echo "wsl"
			else
				echo "linux"
			fi
			;;
		MINGW* | MSYS* | CYGWIN*)
			echo "windows"
			;;
		*)
			echo "unknown"
			;;
	esac
}

function _detect_linux_distro() {
	[[ -f /etc/alpine-release ]] && echo "alpine" && return
	echo "debian"
}

PLATFORM="$(_detect_platform)"
LINUX_DISTRO=""
[[ $PLATFORM == "linux" ]] && LINUX_DISTRO="$(_detect_linux_distro)"

if _check-commands starship; then
	eval "$(starship init zsh)"
fi

[[ $TERM_PROGRAM == "vscode" ]] && . "$(code --locate-shell-integration-path zsh)"

###
# Basics
###

export HOME=${HOME:-~}
RICE_HOME="$HOME/.dotfiles"
export XDG_CACHE="$HOME/.cache/"
export ZSH_CONFIG="$HOME/.config/zsh"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
export AUTOSOURCE=1
export WORDCHARS='*?_-.[]~=&;!#$%^(){}<>' # where not to stop for word navigation
export DO_NOT_TRACK=1

# Clone missing plugins
if [[ ! -e "$ZSH_CONFIG/fzf-tab" ]]; then
	git clone git@github.com:Aloxaf/fzf-tab.git "$ZSH_CONFIG/fzf-tab"
fi

if [[ ! -e "$ZSH_CONFIG/alias-tips" ]]; then
	git clone git@github.com:djui/alias-tips.git "$ZSH_CONFIG/alias-tips"
fi

# if [[ ! -e "$ZSH_CONFIG/pnpm-shell-completion" ]]; then
# 	git clone git@github.com:g-plane/pnpm-shell-completion.git "$ZSH_CONFIG/pnpm-shell-completion"
# fi

# alias horiceon-update-zsh="cd $ZSH_CONFIG/fzf-tab && git pull && cd $ZSH_CONFIG/alias-tips && git pull && cd $ZSH_CONFIG/pnpm-shell-completion && git pull && source ~/.zshrc"
alias horiceon--update-zsh="cd $ZSH_CONFIG/fzf-tab && git pull && cd $ZSH_CONFIG/alias-tips && git pull && source ~/.zshrc"

# Compile missing plugins
if [[ ! -e "$XDG_CACHE/completion-for-pnpm.zsh" ]]; then
	pnpm completion zsh >"$XDG_CACHE/completion-for-pnpm.zsh"
fi

# Set PATH
export PATH=$HOME/.local/bin:$PATH
export PATH=$HOME/.local/share/mise/installs/go/latest/bin:$PATH
export PATH=$HOME/.horiceon/bin:$PATH

# History
export HISTFILE=$HOME/.zsh_history
export HISTSIZE=100000 # 7y of 100 commands/day
export SAVEHIST=$HISTSIZE

# Options
# https://zsh.sourceforge.io/Doc/Release/Options.html
setopt AUTO_CD                # automatic directory change
setopt BANG_HIST              # perform textual history expansion, csh-style, treating the character ‘!’ specially
setopt EXTENDED_HISTORY       # write the history file in the ":start:elapsed;command" format.
setopt GLOBDOTS               # hidden files globbing
setopt HIST_EXPIRE_DUPS_FIRST # trim dupes first if history is full
setopt HIST_FIND_NO_DUPS      # do not display previously found command
setopt HIST_IGNORE_SPACE      # do not save if line starts with space
setopt HIST_NO_FUNCTIONS      # do not save function commands
setopt HIST_REDUCE_BLANKS     # strip superfluous blanks
setopt INC_APPEND_HISTORY     # write to the history file immediately, not when the shell exits.
setopt INTERACTIVE_COMMENTS   # ignore commands starting with hashtag
setopt NO_CASE_GLOB           # case insensitive globbing
setopt SHARE_HISTORY          # share history between all sessions.

# Set completion PATH
FPATH="$(brew --prefix)/share/zsh/site-functions:$HOME/.zsh/completions:$FPATH"
fpath=("$(brew --prefix)/share/zsh/site-functions" "/Users/felix/.zsh/completions" $fpath)

# User settings
export GIT_SEQUENCE_EDITOR="code --wait --diff"
export FZF_DEFAULT_OPTS="--height 90% --layout=reverse"

# Completion Settings
zstyle ':completion:*' completer _complete _ignored _expand_alias
zstyle ':completion:*:git-checkout:*' sort false
# preview content or directory's content with eza when completing
zstyle ':fzf-tab:complete:*:*' fzf-preview '
  if [[ -f "$realpath" ]]; then
    bat --color=always --style=numbers --line-range=:500 "$realpath" 2>/dev/null \
      || file --brief "$realpath"
  elif [[ -d "$realpath" ]]; then
    eza -la --color=always "$realpath"
  elif [[ -n "$commands[$word]" ]]; then
    local bin_path="$commands[$word]"
    if file --brief --mime-type "$bin_path" 2>/dev/null | grep -q "^text/"; then
      bat --color=always --style=numbers --line-range=:500 "$bin_path" 2>/dev/null \
        || cat "$bin_path"
    else
      file --brief "$bin_path"
    fi
  elif [[ -n "$desc" ]]; then
    echo "$word -- $desc" | fold -s -w "${FZF_PREVIEW_COLUMNS:-80}"
  fi
'
# zstyle ':fzf-tab:*' continuous-trigger tab # chain completions: cd /usr/[TAB] -> pick dir -> TAB again without re-typing
zstyle ':fzf-tab:*' switch-group '<' '>' # switch group using `<` and `>`

# Enable the "new" completion system (compsys)
autoload -Uz compinit && compinit
[[ ~/.zcompdump.zwc -nt ~/.zcompdump ]] || _zcompile-many ~/.zcompdump
unfunction _zcompile-many

###
# Plugins
###

source "$(brew --prefix)/opt/fzf/shell/completion.zsh"
source "$(brew --prefix)/opt/fzf/shell/key-bindings.zsh"
source "$(brew --prefix)/share/zsh/site-functions"
source "$ZSH_CONFIG/fzf-tab/fzf-tab.plugin.zsh"
source "$ZSH_CONFIG/alias-tips/alias-tips.plugin.zsh"
# source "$ZSH_CONFIG/pnpm-shell-completion/pnpm-shell-completion.plugin.zsh"
source "$XDG_CACHE/completion-for-pnpm.zsh"
source "$HOME/.cargo/env"

###
# Keybinds
###

bindkey -e # emacs mode

###
# User space
###

alias "..."="cd ../.."
alias "...."="cd ../../.."
alias finder="open"
alias grepf="fzf -f"
alias grep10="grep -B 10 -A 10"
alias horiceon="/usr/bin/git --git-dir=$RICE_HOME --work-tree=$HOME"
alias la="ls -la"
alias now="date +%s"
alias timestamp="date +%s"
alias date-iso="date +%s"
alias censor="anon"
alias oc-censor="anon"

function rm() {
	local args=()
	for arg in "$@"; do
		case "$arg" in
			-r | -f | -rf | -fr) ;;
			*) args+=("$arg") ;;
		esac
	done
	trash "${args[@]}"
}

case "$PLATFORM" in
	macos)
		alias open-file='open'
		alias install='brew install'
		alias clipboard='pbcopy'
		alias pasteboard='pbpaste'
		;;
	wsl)
		alias open-file='explorer.exe'
		alias install='sudo apt-get install'
		alias clipboard='iconv -f UTF-8 -t UTF-16LE | clip.exe'
		alias pasteboard='powershell.exe -NoProfile -Command Get-Clipboard | tr -d "\r"'
		;;
	linux)
		alias open-file='xdg-open'

		case "$LINUX_DISTRO" in
			alpine) alias install='sudo apk add' ;;
			debian) alias install='sudo apt-get install' ;;
		esac

		if command -v xclip &>/dev/null; then
			alias clipboard='xclip -selection clipboard'
			alias pasteboard='xclip -selection clipboard -o'
		elif command -v wl-copy &>/dev/null; then
			alias clipboard='wl-copy'
			alias pasteboard='wl-paste'
		fi
		;;
esac

function difff() {
	git diff --no-index <(printf '%s\n' "$1") <(printf '%s\n' "$2")
}
function diff-inline() {
	git diff --no-index --word-diff=color --word-diff-regex=. <(printf '%s\n' "$1") <(printf '%s\n' "$2")
}
alias wttr="curl 'https://wttr.in/?view=v1&output=txt&no-terminal=true&emoji=plain&superquiet=true&narrow=true&days=1'"
function cheat {
	curl "cht.sh/$1" | less -R
}
alias example="cheat"
alias expl="cheat"
alias explain="cheat"
alias tldr="cheat"
alias help="cheat"
function til() {
	target=$(date -j -f "%H:%M" "$1" "+%s")
	now=$(date +%s)
	sleep $((target - now))
}
alias continues="pnpx continues"
alias continues-sg="pnpx github:shiftgeist/cli-continues"
alias continues-dump="continues dump ./sessions --preset full --limit 1"
alias dir-size="du -sh"

[[ $PLATFORM == "macos" ]] && alias unquarantine="xattr -rd com.apple.quarantine"

function check-port() {
	local port=$1
	local wants_kill=false
	[[ $2 == "-k" || $2 == "--kill" ]] && wants_kill=true

	lsof -i tcp${port:+":$port"} -sTCP:LISTEN || return 1

	[[ $wants_kill == true ]] || return 0

	local pids=$(lsof -t -i tcp:$port -sTCP:LISTEN)
	echo "Killing processes on port $port:" $pids
	echo $pids | xargs kill -9
}

function copy() {
	local include_cmd=false
	[[ $1 == "-c" ]] && include_cmd=true

	local content=$(cat)
	printf '%s\n' "$content"

	if $include_cmd; then
		printf '%s\n%s\n' "$_last_cmd" "$content" | clipboard
	else
		printf '%s\n' "$content" | clipboard
	fi
}

function alpine() {
	function _help() {
		echo "Usage: alpine [--pkg=PKG] <binary> [args...]"
		echo "Example: 'alpine --pkg=android-tools adb pair 192.168.172.123:45678 123456'"
	}

	local package=$1

	if [[ $1 == --pkg=* ]]; then
		package="${1#--pkg=}"
		shift
	elif [[ $1 == --pkg ]]; then
		echo "Error: --pkg requires a value (use --pkg=VALUE)\n"
		_help
		return 1
	fi

	if [ $# -lt 1 ]; then
		_help
		return 1
	fi

	local bin=$1
	shift

	docker run --rm -it --init -v "$(pwd)":/app -w /app alpine:latest sh -c "apk add --quiet $package && $bin \"\$@\"" -- "$@"
}

if _check-commands docker; then
	function command_not_found_handler() {
		local cmd=$1

		if [[ ! -t 0 ]]; then
			echo "Command '$cmd' not found"
			return 127
		fi

		echo
		echo "Command '$cmd' not found. Try with alpine? [y/N]"
		read -k 1 run_response

		if [[ $run_response == "y" || $run_response == "Y" ]]; then
			shift
			alpine $cmd "$@"
		fi

		return 127
	}
fi

function sleepdrain() {
	echo "=== Processes preventing sleep (caffeinate, Docker, IDEs, video calls...) ==="
	pmset -g assertions | grep -E "^\s+pid " || echo "none"

	echo
	echo "=== Wake-ups scheduled in the future ==="
	pmset -g sched | grep -vE "^Repeating power events:|^Scheduled power events:" | grep . || echo "none"

	echo
	echo "=== Settings that allow work during sleep ==="
	pmset -g | grep -E "powernap|tcpkeepalive|networkoversleep|womp|standby|hibernatemode"

	echo
	echo "=== Last 15 wake-ups (DarkWake = silent wake, drains battery) ==="
	pmset -g log | grep -E " (DarkWake|Wake) +" | tail -15

	echo
	echo "=== Docker containers running ==="
	docker stats --no-stream --format 'table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}' || echo "Docker not running"

	echo
	echo "=== Dev servers listening on a port ==="
	lsof -iTCP -sTCP:LISTEN -nP | awk 'NR==1 {print "PROCESS PID ADDRESS"} NR>1 {print $1, $2, $9}' | column -t

	echo
	echo "=== Top 8 CPU processes right now ==="
	ps -Arcwwo pid,%cpu,comm | head -9
}

function alias-suggest() {
	local noise='awk|sort|head'

	local raw
	raw=$(fc -l 1)
	_debug_log "alias-suggest: raw history lines=$(echo "$raw" | wc -l)"

	local stripped
	stripped=$(echo "$raw" | sed -E 's/^[[:space:]]*[0-9]+[[:space:]]*//')

	local trimmed
	trimmed=$(echo "$stripped" | awk 'NF { $1=$1; print }')

	local with_space
	with_space=$(echo "$trimmed" | grep -E ' ')
	_debug_log "alias-suggest: lines with a space=$(echo "$with_space" | wc -l)"

	local no_noise
	no_noise=$(echo "$with_space" | grep -Ev "^($noise) ")
	_debug_log "alias-suggest: after dropping noise commands ($noise)=$(echo "$no_noise" | wc -l)"

	local no_pipes
	no_pipes=$(echo "$no_noise" | grep -v '|')
	_debug_log "alias-suggest: after dropping pipelines=$(echo "$no_pipes" | wc -l)"

	local clean
	clean=$(echo "$no_pipes" | awk '$1 !~ /["=]/ && $1 ~ /[a-z]/')
	_debug_log "alias-suggest: after dropping assignments/quoted=$(echo "$clean" | wc -l)"

	local normalized
	normalized=$(echo "$clean" | while read -r line; do
		local cmd="${line%% *}"
		local rest="${line#"$cmd"}"
		print -r -- "${aliases[$cmd]:-$cmd}$rest"
	done)
	_debug_log "alias-suggest: normalized sample=$(echo "$normalized" | head -3 | tr '\n' ';')"

	local result
	result=$(echo "$normalized" | sort | uniq -c | awk '$1 > 1' | sort -rn)
	_debug_log "alias-suggest: final suggestion count=$(echo "$result" | grep -c .)"

	echo "$result"
}

#
# Helper
#

if _check-commands bat; then
	alias cat="bat"
	alias cati="bat --style=plain --color=always --pager=\"less -RF +G\""
fi

if _check-commands brew; then
	function brew-bundle-dump() {
		brew bundle dump --global --force --no-go --no-npm
		brew bundle remove --global awscli azure-cli
		echo "Brewfile dumped and filtered ✅"
	}

	function dprint-up() {
		dprint config update -c ${1:-./dprint.jsonc}
	}
	alias dprint-g="dprint --config ~/dprint.jsonc"
	alias mise-up="cd $HOME && mise up"
	alias brew-recover="brew bundle install --global --upgrade && mise-up"
	[[ $PLATFORM != "wsl" ]] && alias brew-up-apps="brew upgrade \
		affinity \
		beekeeper-studio \
		blender \
		bruno \
		cyberduck \
		figma \
		iterm2 \
		homebrew/cask/ladybird \
		obsidian \
		spotifast \
		spotify \
		zen"
	alias brew-up="brew upgrade && mise-up && dprint-up && brew-bundle-dump && echo 'brew ✅'"
	alias brew-up-all="brew upgrade --greedy && mise-up && dprint-up && brew-bundle-dump && echo 'brew all updated'"
fi

if _check-commands code; then
	export VISUAL="code"

	alias horiceon-code='GIT_DIR="$RICE_HOME" GIT_WORK_TREE="$HOME" code "$HOME"'
fi

if _check-commands dprint; then
	alias horiceon--check='horiceon ls-files | xargs dprint check --config ~/dprint.jsonc'
	alias horiceon--fmt='horiceon ls-files | xargs dprint fmt --config ~/dprint.jsonc'
fi

if _check-commands dua; then
	alias disk-usage="dua i"
fi

if _check-commands eza; then
	alias exa="eza"
	alias ls="eza"
	alias la="ls -lab"
	alias ls-mod="ls -l -s modified -r"
fi

if _check-commands fd; then
	alias fda="fd --unrestricted --full-path"
fi

if _check-commands glow; then
	alias glow="glow --width \"$(tput cols)\""
fi

if _check-commands markitdown; then
	function md() {
		local input="${1:--}"
		local output="${2:--}"

		if [[ $input == "-" ]]; then
			input="$(pbpaste)"
		fi

		if [[ -z $input ]]; then
			echo "clipboard is empty" >&2
			return 1
		fi

		if [[ $output == "-" ]]; then
			local markdown
			markdown="$(uvx --from 'markitdown[all]@latest' markitdown "$input")" || return 1
			printf '%s\n' "$markdown" | pbcopy
			return
		fi

		if [[ $output -ef $input ]]; then
			echo "refusing to overwrite source: $input" >&2
			return 1
		fi

		uvx --from 'markitdown[all]@latest' markitdown "$input" -o "$output" && echo "$output"
	}

	function mddocling() {
		local input="${1:--}"
		local output="${2:--}"

		if [[ $input == "-" ]]; then
			input="$(pbpaste)"
		fi

		if [[ -z $input ]]; then
			echo "clipboard is empty" >&2
			return 1
		fi

		if [[ $output != "-" && $output -ef $input ]]; then
			echo "refusing to overwrite source: $input" >&2
			return 1
		fi

		local work_dir markdown conversion_status
		work_dir="$(mktemp -d)" || return 1

		if [[ $input == "<"* ]]; then
			printf '<html><body>%s</body></html>' "$input" | sed -E 's#</span><span#</span> <span#g' >"$work_dir/clipboard.html"
			uvx docling@latest convert --to md --image-export-mode placeholder --output "$work_dir/out" "$work_dir/clipboard.html" >&2 &&
				markdown="$(<"$work_dir/out/clipboard.md")"
		else
			markdown="$(uvx --from 'markitdown[all]@latest' markitdown "$input")"
		fi
		conversion_status=$?

		rm -rf "$work_dir"
		[[ $conversion_status -eq 0 ]] || return 1

		if [[ $output == "-" ]]; then
			printf '%s\n' "$markdown" | pbcopy
			return
		fi

		printf '%s\n' "$markdown" >"$output" && echo "$output"
	}
fi

# pnpm, pnpx, uv, uvx, go, ...
if _check-commands mise; then
	eval "$(mise activate zsh)"

	alias mise-g="mise --cd ~"

	_link-if-missing $HOME/.local/share/mise/shims/bun /usr/local/bin/bun
	_link-if-missing $HOME/.local/share/mise/shims/go /usr/local/bin/go
	_link-if-missing $HOME/.local/share/mise/shims/node /usr/local/bin/node

	if [[ -e "$HOME/code/dprint/target/release/dprint" ]]; then
		_link-if-missing $HOME/code/dprint/target/release/dprint /usr/local/bin/dprint
	else
		_link-if-missing $HOME/.local/share/mise/shims/dprint /usr/local/bin/dprint
	fi

	if [[ -e "$HOME/code/dprint/target/release/dprint" ]]; then
		_link-if-missing $HOME/code/dprint/target/release/dprint /usr/local/bin/dprint
	else
		_link-if-missing $HOME/.local/share/mise/shims/dprint /usr/local/bin/dprint
	fi

	alias ts-prune="pnpx knip"
	alias pip="uv pip"
	alias whichllm="uvx whichllm@latest"
	alias llmfast="whichllm --speed fast"
	alias llmcode="whichllm --profile coding --speed fast"
	alias llmbench="whichllm bench --yes"
fi

if _check-commands networkQuality; then
	alias networkQuality="networkQuality -M 300"
	alias nq="networkQuality -M 300"
fi

if _check-commands nvim; then
	export EDITOR="nvim"
fi

if _check-commands opencode headroom; then
	alias oc-auth-gh="opencode auth login github-copilot"
	alias oc="opencode"
	alias oc-run="opencode run --model=github-copilot/gpt-6-luna --thinking"
	alias serena="uvx --from serena-agent serena"
	alias serena-index="serena project index"
	alias models-gh="opencode models | grep github-copilot"
	alias skills-update="pnpx skills update"
	alias skills-update-g="pnpx skills update -g"

	function headroom-install-apply() {
		# opencode -s ses_ec164f53cffe1qRMZ1EQKydHi1
		local args=(
			--preset persistent-service
			--scope provider
			--providers manual
			--target opencode

			# local telemetry
			--env HEADROOM_TELEMETRY=on
			# debug message content tokens
			# --env HEADROOM_LOG_MESSAGES=1

			# Privacy: no remote telemetry
			--env DO_NOT_TRACK=1
			--env HEADROOM_BEACON=off

			# Beta features (output shaper)
			--env HEADROOM_ROLLOUT_CHANNEL=beta

			# Trim response verbosity
			--env HEADROOM_OUTPUT_SHAPER=1
			# 10% of conversations without output saving to compare
			--env HEADROOM_OUTPUT_HOLDOUT=0.1

			# budget
			--env HEADROOM_BUDGET=5
			--env HEADROOM_BUDGET_PERIOD=hourly

			# Cache-safe dedup of text repeated across turns
			--env HEADROOM_DEDUPE=1
		)
		headroom install apply "${args[@]}"
	}

	function tokens() {
		TIME_SPAN=weekly

		case "$1" in
			help | -h | --help)
				/bin/cat <<EOF
Show OpenCode token usage grouped

Usage:
	${0##*/} [-v] [-o output_file] input_file

Convert input_file to the output format.

Options:
  TIME_SPAN				daily|weekly|monthly|session (default $TIME_SPAN)
  -h, --help, help			Show help
EOF
				pnpx ccusage@latest opencode $TIME_SPAN --help | grep '^  -'
				;;
			*)
				pnpx ccusage@latest opencode "${@:-$TIME_SPAN}" && headroom savings
				;;
		esac
	}
fi

if _check-commands tre; then
	alias tree="tre"
fi

if _check-commands vnstat; then
	alias network-history="vnstat -m"
fi

if _check-commands yq; then
	alias jq="yq"
	alias yq-combine="yq ea '[.]'"
	alias yqx="yq -p=xml"
	function yq-jsonc() {
		sed -E 's#^\s*//.*##' $1 | yq ${2:-'.'}
	}
	alias yqc="yq-jsonc"

	function curl-pretty {
		curl -s $@ | yq -P
	}

	function _run_exec_task() {
		local tool="$1"
		local name="$2"

		case "$tool" in
			make) make $name ;;
			pnpm) pnpm $name ;;
			*) "$tool" run $name ;;
		esac
	}

	function _run_list_all_commands() {
		_debug_log "_run_list_all_commands: tool=$1"
		case "$1" in
			make) grep '^[[:alnum:]_.-][[:alnum:]_.-]*:' Makefile | cut -d: -f1 | grep -v '^\.PHONY$' ;;
			mise)
				(
					mise help 2>&1 | awk '/^  [a-z]/ { print $1 }'
					mise tasks ls --name-only
				)
				;;
			npm)
				(
					npm help 2>&1 | awk '/All commands:/,/^[^ ]/ {print}' | tr ',' '\n' | awk '/^[a-z]/ {print}'
					yq -r '.scripts // {} | keys | .[]' package.json
				)
				;;
			pnpm)
				(
					pnpm help | sed -nE '/^Options:/q; s/^[[:space:]]*([[:alnum:]-]+, )?([[:alnum:]-]+)[[:space:]]{2,}.*/\2/p'
					yq -r '.scripts // {} | keys | .[]' package.json
				)
				;;
			bun)
				(
					bun help 2>&1 | awk '/^  [a-z]/ {print $1}'
					yq -r '.scripts // {} | keys | .[]' package.json
				)
				;;
			*) yq -r '.scripts // {} | keys | .[]' package.json ;;
		esac | sort -u
	}

	function _run_list_project_tasks() {
		_debug_log "_run_list_project_tasks: tool=$1"
		case "$1" in
			make) grep '^[[:alnum:]_.-][[:alnum:]_.-]*:' Makefile | cut -d: -f1 | grep -v '^\.PHONY$' ;;
			mise) mise tasks ls --name-only ;;
			*) [ -f package.json ] && yq -r '.scripts // {} | keys | .[]' package.json ;;
		esac | sort -u
	}

	function run() {
		local tool
		case "$1" in
			npm | pnpm | bun | mise | make)
				tool="$1"
				_debug_log "run: explicit tool='$tool' given as \$1"
				shift
				;;
			*)
				if [ -f ".mise.toml" ] || [ -f "mise.toml" ]; then
					tool="mise"
				elif [ -f "package.json" ]; then
					if [ -f "pnpm-lock.yaml" ]; then
						tool="pnpm"
					elif [ -f "bun.lockb" ] || [ -f "bun.lock" ]; then
						tool="bun"
					else
						tool="npm"
					fi
				elif [ -f "Makefile" ]; then
					tool="make"
				else
					_debug_log "run: no project file matched"
					echo "RUN: No recognized project file found (mise.toml / Makefile / package.json)"
					return 1
				fi
				_debug_log "run: auto-detected tool='$tool'"
				;;
		esac

		local tool_file
		case "$tool" in
			make) tool_file="Makefile" ;;
			mise) tool_file=".mise.toml, mise.toml" ;;
			bun | npm | pnpm) tool_file="package.json" ;;
		esac

		local task="$1"
		_debug_log "run: task='$task' tool='$tool'"
		local names=$(_run_list_all_commands "$tool")
		_debug_log "run: available tasks=[$(echo "$names" | tr '\n' ' ')]"

		if [ -z "$names" ]; then
			_debug_log "run: no tasks found via $tool_file"
			echo "RUN: No task available for $tool. Check $tool_file."
			return
		fi

		if [ -z "$task" ]; then
			_debug_log "run: no task argument given, listing tasks"
			echo "RUN: Task not given"
			echo "Usage: run [command]\n"
			echo "Available tasks ($tool):"
			echo "$names"
			return
		fi

		# exact match: run directly
		if echo "$names" | grep -qxF -- "$task"; then
			_debug_log "run: exact match found for '$task'"
			echo 'RUN: Found exact match. Running "_run_exec_task '$tool" "$task"\""
			_run_exec_task "$tool" "$task"
			return
		fi

		# fuzzy match
		local matches count
		matches=$(echo "$names" | grep -iE -- "$task")
		count=$(echo "$matches" | grep -c .)
		_debug_log "run: fuzzy match count=$count matches=[$(echo "$matches" | tr '\n' ' ')]"

		if [ "$count" -eq 0 ]; then
			echo "RUN: No tasks matching '$task'"
			return 1
		elif [ "$count" -eq 1 ]; then
			echo "RUN: Running \"$matches\" with $tool"
			sleep 0.3
			_run_exec_task "$tool" "$matches"
		else
			echo "$matches"
		fi
	}

	alias B="run build"
	alias D="run dev"
	alias I="run install"
	alias S="run start"
	alias T="run test"
fi

if _check-commands zoxide; then
	export _ZO_DOCTOR=0
	eval "$(zoxide init zsh)"
	alias cd="z"
	alias cdi="zi"
fi

###
# WSL setups
###

if [[ $PLATFORM == "wsl" ]]; then
	bindkey "\e[1;5C" forward-word
	bindkey "\e[1;5D" backward-word

	_link-if-missing /mnt/c/Users/user/ "$HOME/c/"

	# Ensure developer mode is on (why?)
	# if _check-commands powershell.exe; then
	# 	value="$(powershell.exe -NoProfile -Command "(Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock' -Name AllowDevelopmentWithoutDevLicense -ErrorAction SilentlyContinue).AllowDevelopmentWithoutDevLicense" 2>/dev/null | tr -d '\r')"
	# 	[[ "$value" == "1" ]] && DEV_MODE_ENABLED=true
	# 	[[ $DEV_MODE_ENABLED ]] || echo "Developer mode is turned off (System > Advanced > Section "For developers" - Developer Mode = on)"
	# fi

	if [[ $(command -v apt-get) ]]; then
		alias apt-setup="brew-recover && sudo apt-get update && sudo apt-get install trash-cli"
	fi

	function win-backup() {
		if [[ -e "~/c/user/AppData/Local/Packages/Microsoft.WindowsTerminal_*/LocalState/settings.json" ]]; then
			cp ~/c/user/AppData/Local/Packages/Microsoft.WindowsTerminal_*/LocalState/settings.json ~/.horiceon/windows/WindowsTerminal/settings.json
		fi
	}

	function win-restore() {
		cp ~/Library/Application\ Support/Code/User/snippets/typescript.json ~/c/AppData/Roaming/Code/User/snippets/javascript.json
		cp ~/Library/Application\ Support/Code/User/snippets/typescript.json ~/c/AppData/Roaming/Code/User/snippets/typescript.json
		cp ~/Library/Application\ Support/Code/User/snippets/typescript.json ~/c/AppData/Roaming/Code/User/snippets/typescriptreact.json
		echo "🪟 vscode snippet (javascript, typescript, typescriptreact) file updated"

		cp ~/Library/Application\ Support/Code/User/settings.json ~/c/AppData/Roaming/Code/User/settings.json && echo "🪟 vscode settings file updated"
	}

	echo "🪟 Additional Windows commands"
	echo "	apt-setup		# setups up brew dependencies, apt cache and installs"
	echo "	win-restore		# restore files: rice -> win"
	echo "	win-backup		# back up files: win -> rice"
fi

# zprof # Debug performance (keep @ bottom)
