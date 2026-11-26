#!/usr/bin/env bats

load test_helper

@test "dnf type handler is discovered on Linux and excluded on Darwin" {
  run zsh -c '
    repo_dir="$1"
    source "$repo_dir/lib/dotfiles.zsh"
    function uname() {
      case "$1" in
        -m) echo x86_64 ;;
        *) echo Linux ;;
      esac
    }
    function dotfiles() { echo "$repo_dir/defaults"; }
    dotfiles_type_handlers_find "*.zsh"
  ' -- "$BATS_TEST_DIRNAME/.."
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"defaults/dotfiles-type-handlers.d/dnf.zsh.linux"* ]]

  run zsh -c '
    repo_dir="$1"
    source "$repo_dir/lib/dotfiles.zsh"
    function uname() {
      case "$1" in
        -m) echo arm64 ;;
        *) echo Darwin ;;
      esac
    }
    function sysctl() { echo "Apple M1"; }
    function dotfiles() { echo "$repo_dir/defaults"; }
    dotfiles_type_handlers_find "*.zsh"
  ' -- "$BATS_TEST_DIRNAME/.."
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"dnf.zsh.linux"* ]]
}

@test "dnf type handler skips when dnf is not in PATH" {
  mkdir -p "$TEST_DIR/empty_bin"
  run zsh -c '
    function uname() { echo Linux; }
    function run() { echo "RUN:$2"; }
    PATH="$2/empty_bin"
    source "$1/defaults/dotfiles-type-handlers.d/dnf.zsh.linux"
  ' -- "$BATS_TEST_DIRNAME/.." "$TEST_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "dnf type handler upgrades and installs only missing packages from install.rpm" {
  mkdir -p "$TEST_DIR/bin"
  cat > "$TEST_DIR/bin/dnf" <<'EOF'
#!/usr/bin/env sh
exit 0
EOF
  chmod +x "$TEST_DIR/bin/dnf"

  cat > "$TEST_TOPIC_DIR/install.rpm" <<'EOF'
# comment line
git

ripgrep
already-installed
git
EOF

  run zsh -c '
    source "$1/lib/dotfiles.zsh"
    PATH="$2/bin:$PATH"
    function uname() {
      case "$1" in
        -m) echo x86_64 ;;
        *) echo Linux ;;
      esac
    }
    function dotfiles() { echo "$test_dir"; }
    test_dir="$2"
    function rpm() {
      [[ "$3" == "already-installed" ]]
    }
    function run() { print -r -- "RUN:$1|$2"; }
    source "$1/defaults/dotfiles-type-handlers.d/dnf.zsh.linux"
  ' -- "$BATS_TEST_DIRNAME/.." "$TEST_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"RUN:updating dnf metadata|sudo dnf makecache"* ]]
  [[ "$output" == *"RUN:upgrading dnf packages|sudo dnf upgrade -y"* ]]
  [[ "$output" == *"RUN:installing via dnf (git, ripgrep)|sudo dnf install -y git ripgrep"* ]]
  [[ "$output" != *"already-installed"* ]]
}
