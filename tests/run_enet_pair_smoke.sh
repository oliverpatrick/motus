#!/usr/bin/env bash
set -u

test_temp_dir="$(mktemp -d /tmp/adhoc-enet-pair.XXXXXX)"
trap 'rm -rf -- "$test_temp_dir"' EXIT

env XDG_DATA_HOME="$test_temp_dir/host-data" XDG_CONFIG_HOME="$test_temp_dir/host-config" \
	timeout 15s godot --headless --path . --script res://tests/run_enet_pair_smoke.gd -- host \
	>"$test_temp_dir/host.log" 2>&1 &
host_pid=$!

sleep 1

env XDG_DATA_HOME="$test_temp_dir/client-data" XDG_CONFIG_HOME="$test_temp_dir/client-config" \
	timeout 15s godot --headless --path . --script res://tests/run_enet_pair_smoke.gd -- client \
	>"$test_temp_dir/client.log" 2>&1
client_status=$?

wait "$host_pid"
host_status=$?

printf '%s\n' '--- host ---'
sed -n '1,240p' "$test_temp_dir/host.log"
printf '%s\n' '--- client ---'
sed -n '1,240p' "$test_temp_dir/client.log"

if [[ $host_status -ne 0 || $client_status -ne 0 ]]; then
	exit 1
fi
