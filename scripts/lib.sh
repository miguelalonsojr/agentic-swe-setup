# Shared helpers and constants for agentic-swe-setup.
#
# Deliberately sets no shell options: doctor.sh must survive failing checks.
# Every path derives from $HOME so the test suite can sandbox installs.

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

SUPERPOWERS_REPO="https://github.com/obra/superpowers"

PRIME_AGENTS=(general explore implementer-light implementer implementer-strong reviewer reviewer-final reviewer-lite cross-checker)
# Repository-owned skills override same-name Superpowers skills.
LOCAL_SKILLS=(jira-fu slack-fu neuron-fu routing-model-tiers cross-checking-claims search-fu
              plain-technical-prose dispatching-parallel-agents
              subagent-driven-development using-git-worktrees using-superpowers
              agentic-manual-testing compound-step codebase-walkthrough
              finishing-a-development-branch systematic-debugging
              confluence-diagrams de-slop generating-design-doc low-level-design
              clean-architecture clean-coding ddd-expert design-patterns-expert
              pragmatic-engineer system-designing egm-design-check egm-drift-check
              show-me)

HARNESSES=(prime)

log()  { printf '==> %s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

# Old-install link cleanup only; no checkout is required or refreshed.
swe_skills_dir() { printf '%s\n' "${SWE_SKILLS_DIR:-$HOME/.swe-skills}"; }
# PRIME_AGENT_CODING_AGENT_DIR is Prime Agent's own override for its config
# root; honouring it keeps installs and the test sandbox on the same path.
prime_dir()      { printf '%s\n' "${PRIME_AGENT_CODING_AGENT_DIR:-$HOME/.prime/agent}"; }
# Prime consumes Superpowers skills directly from a shared checkout.
superpowers_dir() { printf '%s\n' "${SUPERPOWERS_DIR:-$HOME/.superpowers}"; }

# link_into SRC DEST — symlink SRC at DEST. A DEST that already exists and is
# not a symlink is moved aside first, so we never destroy a real file.
link_into() {
    local src=$1 dest=$2 backup
    [ -e "$src" ] || die "link source missing: $src"
    mkdir -p "$(dirname "$dest")"
    if [ -e "$dest" ] && [ ! -L "$dest" ]; then
        backup="$dest.bak.$(date +%s)"
        mv "$dest" "$backup"
        warn "backed up existing $dest to $backup"
    fi
    ln -sfn "$src" "$dest"
}

# links_into_repo PATH — true when PATH is a symlink resolving inside this repo.
links_into_repo() {
    local p=$1 target
    [ -L "$p" ] || return 1
    target=$(readlink -f "$p") || return 1
    case "$target" in
        "$REPO_ROOT"/*) return 0 ;;
        *) return 1 ;;
    esac
}

# links_to PATH SOURCE — compare exact lexical targets, even if sources are gone.
links_to() {
    local p=$1 source=$2 target
    [ -L "$p" ] || return 1
    target=$(readlink "$p") || return 1
    case "$target" in
        /*) ;;
        *) target="$(dirname "$p")/$target" ;;
    esac
    [ "$(realpath -ms -- "$target")" = "$(realpath -ms -- "$source")" ]
}

# ensure_checkout NAME URL DIR — clone or fast-forward a shared checkout.
ensure_checkout() {
    local name=$1 url=$2 dir=$3 changes
    have git || die "git is required to install $name"
    if [ -d "$dir/.git" ]; then
        changes=$(git -C "$dir" status --porcelain --untracked-files=all) \
            || die "cannot inspect $name checkout: $dir"
        [ -z "$changes" ] || die "$dir has local changes; commit or stash them before updating $name"
        log "updating $name in $dir"
        git -C "$dir" pull --ff-only
    elif [ -e "$dir" ]; then
        die "$dir exists but is not a git checkout; remove it and retry"
    else
        log "cloning $name to $dir"
        git clone --depth 1 "$url" "$dir"
    fi
}

# ensure_superpowers — clone or fast-forward the Superpowers checkout. Prime
# consumes the skills from this checkout.
ensure_superpowers() {
    ensure_checkout superpowers "$SUPERPOWERS_REPO" "$(superpowers_dir)"
}

# link_skill_tree SRC_DIR DEST_ROOT — symlink every SKILL.md-bearing directory
# directly under SRC_DIR into DEST_ROOT.
link_skill_tree() {
    local src=$1 dest_root=$2 d
    [ -d "$src" ] || return 0
    mkdir -p "$dest_root"
    for d in "$src"/*/; do
        [ -f "$d/SKILL.md" ] || continue
        case "$(basename "$d")" in egm-design-check|egm-drift-check) continue ;; esac
        link_into "${d%/}" "$dest_root/$(basename "$d")"
    done
}

# Refuse either EGM destination unless absent or linked to its exact local skill.
guard_egm_skill_destination() {
    local dest_root=$1 skill dest
    for skill in egm-design-check egm-drift-check; do
        dest="$dest_root/$skill"
        if [ -e "$dest" ] || [ -L "$dest" ]; then
            if ! links_to "$dest" "$REPO_ROOT/skills/$skill"; then
                warn "occupied EGM skill destination: $dest"
                return 1
            fi
        fi
    done
}

# link_local_skills DIR — symlink this repo's skills into Prime skills.
link_local_skills() {
    local dest_root=$1 s
    guard_egm_skill_destination "$dest_root" || return 1
    for s in "${LOCAL_SKILLS[@]}"; do
        link_into "$REPO_ROOT/skills/$s" "$dest_root/$s"
    done
}

# harness_heading — the Prime section of AGENTS.md.
harness_heading() { [ "$1" = prime ] && printf '%s\n' '#### When running under Prime Agent'; }

# valid_provider PROVIDER — providers are simple repository config names, not paths.
valid_provider() {
    [[ $1 =~ ^[a-z0-9][a-z0-9-]*$ ]]
}

# valid_model_selector PROVIDER SELECTOR — a Prime selector belongs to its
# authenticated provider and has exactly one model-name component.
valid_model_selector() {
    local provider=$1 selector=$2 selector_provider=$provider
    [ "$provider" = "openai" ] && selector_provider="openai-codex"
    [[ $selector =~ ^$selector_provider/[A-Za-z0-9][A-Za-z0-9._-]*$ ]]
}

# valid_thinking_level LEVEL — LEVEL is accepted by Prime Agent's RLM runtime.
valid_thinking_level() {
    case $1 in
        off|minimal|low|medium|high|xhigh|max) return 0 ;;
        *) return 1 ;;
    esac
}

# rendered_agents_md HARNESS PROVIDER — where the rendered instructions are
# written. Inside the repo, so the installed path stays a symlink into this
# repo and doctor, uninstall, and update keep working unchanged.
rendered_agents_md() { printf '%s\n' "$REPO_ROOT/build/$1/$2/AGENTS.md"; }

# render_agents_md HARNESS PROVIDER — render Prime instructions and its provider's
# model table, then print the path. Returns non-zero rather than
# dying, so the caller decides whether a failed render is fatal.
render_agents_md() {
    local harness=${1:-} provider=${2:-} keep out src config filtered table rendered
    local agent model thinking reviewer reviewer_thinking
    src="$REPO_ROOT/AGENTS.md"
    if [ -z "$harness" ] || [ -z "$provider" ]; then
        warn "render_agents_md requires a harness and provider"
        return 1
    fi
    if ! keep=$(harness_heading "$harness"); then
        warn "unknown harness: $harness"
        return 1
    fi
    if ! valid_provider "$provider"; then
        warn "invalid provider: $provider"
        return 1
    fi
    config="$REPO_ROOT/prime/$provider.json"
    if [ ! -f "$config" ]; then
        warn "unknown provider: $provider"
        return 1
    fi
    if ! grep -qxF "$keep" "$src"; then
        warn "AGENTS.md has no section titled: $keep"
        return 1
    fi
    out=$(rendered_agents_md "$harness" "$provider")
    mkdir -p "$(dirname "$out")"
    filtered=$(mktemp "${out}.filtered.XXXXXX") || return 1
    # A section runs from its heading to the next heading of any level. The
    # fence toggle keeps a `#` comment inside a code block from ending one.
    if ! awk -v keep="$keep" '
        /^```/ { fence = !fence }
        !fence && /^#### When running under / {
            drop = ($0 != keep)
            if (drop) next
        }
        !fence && /^#/ && !/^#### When running under / { drop = 0 }
        drop { next }
        { print }
    ' "$src" > "$filtered"; then
        rm -f "$filtered"
        return 1
    fi
    table=$(mktemp "${out}.table.XXXXXX") || { rm -f "$filtered"; return 1; }
    for agent in "${PRIME_AGENTS[@]}"; do
        if ! model=$(jq -er --arg agent "$agent" \
            '.agent[$agent].model | select(type == "string" and length > 0)' "$config"); then
            warn "provider $provider has no model for Prime agent: $agent"
            rm -f "$filtered" "$table"
            return 1
        fi
        if ! valid_model_selector "$provider" "$model"; then
            warn "provider $provider has an invalid model for Prime agent: $agent"
            rm -f "$filtered" "$table"
            return 1
        fi
        if ! thinking=$(jq -er --arg agent "$agent" \
            '.agent[$agent].thinking | select(type == "string" and length > 0)' "$config"); then
            warn "provider $provider has no thinking for Prime agent: $agent"
            rm -f "$filtered" "$table"
            return 1
        fi
        if ! valid_thinking_level "$thinking"; then
            warn "provider $provider has unsupported thinking for Prime agent: $agent"
            rm -f "$filtered" "$table"
            return 1
        fi
        if ! printf '| `%s` | `%s` | `%s` |\n' "$agent" "$model" "$thinking" >> "$table"; then
            rm -f "$filtered" "$table"
            return 1
        fi
    done
    if ! reviewer=$(jq -er \
        '.agent.reviewer.model | select(type == "string" and length > 0)' "$config"); then
        warn "provider $provider has no model for Prime agent: reviewer"
        rm -f "$filtered" "$table"
        return 1
    fi
    if ! valid_model_selector "$provider" "$reviewer"; then
        warn "provider $provider has an invalid model for Prime agent: reviewer"
        rm -f "$filtered" "$table"
        return 1
    fi
    if ! reviewer_thinking=$(jq -er \
        '.agent.reviewer.thinking | select(type == "string" and length > 0)' "$config"); then
        warn "provider $provider has no thinking for Prime agent: reviewer"
        rm -f "$filtered" "$table"
        return 1
    fi
    if ! valid_thinking_level "$reviewer_thinking"; then
        warn "provider $provider has unsupported thinking for Prime agent: reviewer"
        rm -f "$filtered" "$table"
        return 1
    fi
    rendered=$(mktemp "${out}.rendered.XXXXXX") || {
        rm -f "$filtered" "$table"
        return 1
    }
    if ! awk -v table="$table" -v reviewer="$reviewer" -v reviewer_thinking="$reviewer_thinking" '
        $0 == "<!-- PRIME_AGENT_ROLE_ROUTING_TABLE -->" {
            print "| Role | Model | Thinking |"
            print "|---|---|---|"
            while ((getline row < table) > 0) print row
            close(table)
            next
        }
        {
            gsub(/<!-- PRIME_AGENT_REVIEWER_MODEL -->/, reviewer)
            gsub(/<!-- PRIME_AGENT_REVIEWER_THINKING -->/, reviewer_thinking)
            print
        }
    ' "$filtered" > "$rendered"; then
        rm -f "$filtered" "$table" "$rendered"
        return 1
    fi
    rm -f "$filtered" "$table"
    if [ -d "$out" ]; then
        warn "render output is a directory: $out"
        rm -f "$rendered"
        return 1
    fi
    if ! mv "$rendered" "$out"; then
        rm -f "$rendered"
        return 1
    fi
    printf '%s\n' "$out"
}
