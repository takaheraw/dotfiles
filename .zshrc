# ============================================
# .zshrc - Interactive shell setup (minimal)
# ============================================

# --- Homebrew ---
eval "$(/opt/homebrew/bin/brew shellenv)"

# --- mise ---
# セットアップ途中（mise 未インストール）でもシェルを起動できるようにする
(( $+commands[mise] )) && eval "$(mise activate zsh)"

# --- sheldon ---
# sheldon は mise が管理する（.config/mise/config.toml の [tools]）
(( $+commands[sheldon] )) && eval "$(sheldon source)"

# --- Local overrides (secrets, machine-specific) ---
[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"
