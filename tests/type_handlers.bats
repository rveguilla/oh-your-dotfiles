#!/usr/bin/env bats

load test_helper

@test "dotfiles_find excludes files inside dotfiles-type-handlers.d" {
  create_files "normal.zsh"
  create_files_in "dotfiles-type-handlers.d" "dnf.zsh"
  run_dotfiles_fn dotfiles_find "'*.zsh'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"topic/normal.zsh"* ]]
  [[ "$output" != *"dnf.zsh"* ]]
}

@test "dotfiles_type_handlers_find returns empty when no handler dirs exist" {
  create_files "normal.zsh"
  run_dotfiles_fn dotfiles_type_handlers_find "'*.zsh'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "dotfiles_type_handlers_find finds universal and matching platform handlers" {
  create_files_in "dotfiles-type-handlers.d" \
    "common.zsh" \
    "dnf.zsh.linux" \
    "dnf.zsh.linux-x86_64" \
    "brew.zsh.darwin" \
    "arm.zsh.linux-arm64"
  run_dotfiles_fn_with_platform x86_64 Linux false dotfiles_type_handlers_find "'*.zsh'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"common.zsh"* ]]
  [[ "$output" == *"dnf.zsh.linux"* ]]
  [[ "$output" == *"dnf.zsh.linux-x86_64"* ]]
  [[ "$output" != *"brew.zsh.darwin"* ]]
  [[ "$output" != *"arm.zsh.linux-arm64"* ]]
}

@test "dotfiles_type_handlers_find prevents double-execution on translated arch" {
  create_files_in "dotfiles-type-handlers.d" \
    "common.zsh" \
    "mac.zsh.darwin" \
    "intel.zsh.darwin-x86_64" \
    "intel-native.zsh.darwin-x86_64-native"
  run_dotfiles_fn_with_platform x86_64 Darwin true dotfiles_type_handlers_find "'*.zsh'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"intel.zsh.darwin-x86_64"* ]]
  [[ "$output" != *"common.zsh"* ]]
  [[ "$output" != *"mac.zsh.darwin"* ]]
  [[ "$output" != *"intel-native.zsh.darwin-x86_64-native"* ]]
}

@test "run_installers sources matching type handlers from dotfiles-type-handlers.d" {
  mkdir -p "$TEST_DIR/dotfiles-type-handlers.d" "$TEST_DIR/lib"
  cat > "$TEST_DIR/dotfiles-type-handlers.d/custom.zsh" <<'EOF'
echo "HANDLER_RAN:custom"
EOF
  cat > "$TEST_DIR/dotfiles-type-handlers.d/linux_only.zsh.linux" <<'EOF'
echo "HANDLER_RAN:linux_only"
EOF
  cat > "$TEST_DIR/dotfiles-type-handlers.d/darwin_only.zsh.darwin" <<'EOF'
echo "HANDLER_RAN:darwin_only"
EOF
  cp "$BATS_TEST_DIRNAME/../lib/"*.zsh "$TEST_DIR/lib/"
  sed '$d' "$BATS_TEST_DIRNAME/../lib/install-arch.zsh" > "$TEST_DIR/lib/install-arch.zsh"

  run zsh -c '
    source "$1/lib/install-arch.zsh"
    function uname() {
      case "$1" in
        -m) echo x86_64 ;;
        *) echo Linux ;;
      esac
    }
    function dotfiles() { echo "$test_dir"; }
    test_dir="$1"
    function apt_install_upgrade() { :; }
    function brew_install_upgrade_formulas() { :; }
    function npm_install_upgrade_formulas() { :; }
    run_installers
  ' -- "$TEST_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"HANDLER_RAN:custom"* ]]
  [[ "$output" == *"HANDLER_RAN:linux_only"* ]]
  [[ "$output" != *"HANDLER_RAN:darwin_only"* ]]
}
