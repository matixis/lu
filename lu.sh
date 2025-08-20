#!/bin/bash

rate=2
filter_iface=""

# Converts bytes per second into human-readable format
format_rate() {
	local bytes_per_sec=$1
	local unit="kB/s"
	local rate_kb=$((bytes_per_sec / 1024))

	if (( rate_kb >= 1024 * 1024 )); then
		printf "%6.2f GB/s" "$(bc -l <<< "$rate_kb / 1024 / 1024")"
	elif (( rate_kb >= 1024 )); then
		printf "%6.2f MB/s" "$(bc -l <<< "$rate_kb / 1024")"
	else
		printf "%6.2f kB/s" "$rate_kb"
	fi
}

# Read /proc/net/dev and extract interface name, RX, TX
get_net_data() {
	tail -n +3 /proc/net/dev | while read -r line; do
		iface=$(echo "$line" | cut -d: -f1 | tr -d ' ')
		rx=$(echo "$line" | awk '{print $2}')
		tx=$(echo "$line" | awk '{print $10}')
		if [[ -z "$filter_iface" || "$iface" == "$filter_iface" ]]; then
			echo "$iface $rx $tx"
		fi
	done
}

# Parse args
while [[ $# -gt 0 ]]; do
	case "$1" in
		--rate)
			rate=$2
			shift 2
			;;
		*)
			filter_iface="$1"
			shift
			;;
	esac
done

# Init interface stats
declare -A rx0 tx0
while read -r iface r t; do
	rx0["$iface"]=$r
	tx0["$iface"]=$t
done < <(get_net_data)

clear

while true; do
	sleep "$rate"
	clear
	echo "Network Utilization - $(date)  (Rate: ${rate}s)"
	echo ""
	printf "%-15s %15s %15s\n" "Interface" "Receive" "Transmit"
	echo "----------------------------------------------------------"

	while read -r iface r t; do
		r0=${rx0["$iface"]}
		t0=${tx0["$iface"]}

		if [[ -n "$r0" && -n "$t0" ]]; then
			delta_r=$(( (r - r0) / rate ))
			delta_t=$(( (t - t0) / rate ))
			printf "%-15s %15s %15s\n" "$iface" "$(format_rate "$delta_r")" "$(format_rate "$delta_t")"
		fi

		rx0["$iface"]=$r
		tx0["$iface"]=$t
	done < <(get_net_data)
done
