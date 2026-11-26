#!/usr/bin/env bats

load test_helper

@test "apt_install_upgrade skips when apt is not in PATH" {
  run zsh -c '
    source "$1/lib/apt.zsh"
    function uname() { echo Linux; }
    function run() { echo "CALLED:$1"; }
    mkdir -p "$2/empty_bin"
    PATH="$2/empty_bin"
    apt_install_upgrade
  ' -- "$BATS_TEST_DIRNAME/.." "$TEST_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "apt_install_upgrade skips on non-Linux" {
  run zsh -c '
    source "$1/lib/apt.zsh"
    function uname() { echo Darwin; }
    function run() { echo "CALLED:$1"; }
    apt_install_upgrade
  ' -- "$BATS_TEST_DIRNAME/.." "$TEST_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}
