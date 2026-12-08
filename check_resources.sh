#!/bin/bash

# Clear screen once at start
clear

while true; do
    # Move cursor to top-left to refresh cleanly without scrolling
    printf "\033[H"

    echo "=== MAC RESOURCE MONITOR (Press Ctrl+C to Exit) ==="
    echo "Time: $(date '+%Y-%m-%d %H:%M:%S')"
    echo "------------------------------------------------"

    # CPU Usage
    cpu_idle=$(top -l 1 | grep "CPU usage" | awk '{print $7}' | sed 's/%//')
    cpu_use=$(echo "100 - $cpu_idle" | bc)
    echo "CPU Usage:    $cpu_use%"

    # Memory Usage
    page_size=$(vm_stat | grep "page size" | awk '{print $8}')
    active_pages=$(vm_stat | grep "Pages active" | awk '{print $3}' | sed 's/\.//')
    speculative_pages=$(vm_stat | grep "Pages speculative" | awk '{print $3}' | sed 's/\.//')
    wired_pages=$(vm_stat | grep "Pages wired down" | awk '{print $4}' | sed 's/\.//')
    compressed_pages=$(vm_stat | grep "Pages occupied by compressor" | awk '{print $5}' | sed 's/\.//')

    used_mem=$(( (active_pages + speculative_pages + wired_pages + compressed_pages) * page_size / 1024 / 1024 / 1024 ))
    total_mem=$(sysctl -n hw.memsize | awk '{print $1 / 1024 / 1024 / 1024}')
    echo "RAM Usage:    ${used_mem}GB / ${total_mem}GB"

    # Disk Storage Usage
    echo "Disk Usage:   $(df -h / | awk 'NR==2 {print $5 " used (" $4 " free)"}')"

    # Battery Level
    echo "Battery:      $(pmset -g batt | awk 'NR==2 {print $3}' | sed 's/;//')"
    echo "------------------------------------------------"

    # Heavy Processes Tracking
    echo "Top 3 Heavy Processes:"
    ps -eo pcpu,pmem,comm | sort -k 1 -nr | head -n 3 | awk '{print "  - CPU: " $1 "%, RAM: " $2 "%, App: " $3}' | sed 's|.*/||'
    
    echo "================================================"
    
    sleep 3
done
