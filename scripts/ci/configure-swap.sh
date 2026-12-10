#!/usr/bin/env bash
set -euo pipefail
sudo swapoff -a || true
sudo rm -f /swapfile
sudo fallocate -l 6G /swapfile || sudo dd if=/dev/zero of=/swapfile bs=1M count=6144
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
free -h
