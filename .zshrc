# ============================================
# .zshrc - Interactive shell setup (minimal)
# ============================================

# --- Homebrew ---
eval "$(/opt/homebrew/bin/brew shellenv)"

# --- mise ---
# セットアップ途中（mise 未インストール）でもシェルを起動できるようにする
(( $+commands[mise] )) && eval "$(mise activate zsh)"
# mise が GitHub の API を呼ぶときのトークン（認証なしだと 1 時間 60 回で制限される）。
# gh は mise が管理するので、mise activate のあとで呼ぶ。対話用のシェルだけで実行する
(( $+commands[gh] )) && export MISE_GITHUB_TOKEN="$(gh auth token 2>/dev/null)"

# --- sheldon ---
# sheldon は mise が管理する（.config/mise/config.toml の [tools]）
(( $+commands[sheldon] )) && eval "$(sheldon source)"

# --- Local overrides (secrets, machine-specific) ---
[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"
