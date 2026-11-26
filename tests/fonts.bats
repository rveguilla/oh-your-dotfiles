#!/usr/bin/env bats

load test_helper

run_fonts_install() {
  local os="$1"
  mkdir -p "$TEST_DIR/lib" "$TEST_DIR/bin"
  cp "$BATS_TEST_DIRNAME/../lib/"*.zsh "$TEST_DIR/lib/"
  sed '$d' "$BATS_TEST_DIRNAME/../lib/install.zsh" > "$TEST_DIR/lib/install.zsh"
  cat > "$TEST_DIR/bin/fc-cache" <<'EOF'
#!/usr/bin/env sh
exit 0
EOF
  chmod +x "$TEST_DIR/bin/fc-cache"
  run zsh -c '
    source "$1/lib/install.zsh"
    HOME="$1/home"
    PATH="$1/bin:$PATH"
    function uname() {
      case "$1" in
        -m) echo x86_64 ;;
        *) echo "$sim_os" ;;
      esac
    }
    sim_os="$2"
    function dotfiles() { echo "$test_dir/topic"; }
    test_dir="$1"
    function install_file() { print -r -- "INSTALL:$1:$3"; }
    function run() { print -r -- "RUN:$2"; }
    dotfiles_install
  ' -- "$TEST_DIR" "$os"
}

@test "installs fonts to ~/.local/share/fonts and runs fc-cache on Linux" {
  create_files "a.otf" "b.ttf" "c.ttc"
  run_fonts_install Linux
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"INSTALL:copy:$TEST_DIR/home/.local/share/fonts/a.otf"* ]]
  [[ "$output" == *"INSTALL:copy:$TEST_DIR/home/.local/share/fonts/b.ttf"* ]]
  [[ "$output" == *"INSTALL:copy:$TEST_DIR/home/.local/share/fonts/c.ttc"* ]]
  [[ "$output" == *"RUN:fc-cache --force"* ]]
}

@test "does not run fc-cache on Linux when no fonts are found" {
  run_fonts_install Linux
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"fc-cache"* ]]
}

@test "installs fonts to ~/Library/Fonts without fc-cache on Darwin" {
  create_files "a.otf" "b.ttf"
  run_fonts_install Darwin
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"INSTALL:copy:$TEST_DIR/home/Library/Fonts/a.otf"* ]]
  [[ "$output" == *"INSTALL:copy:$TEST_DIR/home/Library/Fonts/b.ttf"* ]]
  [[ "$output" != *"fc-cache"* ]]
}
