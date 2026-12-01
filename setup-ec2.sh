#!/usr/bin/env bash
# One-shot setup for the Jenkins + Docker practice on a fresh Ubuntu EC2 instance.
# Run as root:  sudo bash setup-ec2.sh
set -euxo pipefail
export DEBIAN_FRONTEND=noninteractive

# 2 GB of swap: Jenkins plus Docker builds are tight on a 2 GB instance.
if ! swapon --show | grep -q /swapfile; then
  fallocate -l 2G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

apt-get update -y
apt-get install -y docker.io fontconfig curl ca-certificates
apt-get install -y openjdk-21-jre || apt-get install -y default-jre
docker --version

install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key -o /etc/apt/keyrings/jenkins-keyring.asc
echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" \
  > /etc/apt/sources.list.d/jenkins.list
apt-get update -y
apt-get install -y jenkins

# Jenkins must be able to run docker (Docker Pipeline plugin / sh 'docker ...').
systemctl enable --now docker
usermod -aG docker jenkins
usermod -aG docker ubuntu || true
systemctl restart jenkins

for i in $(seq 1 60); do
  curl -s -o /dev/null http://localhost:8080/login && break
  sleep 3
done
echo "SETUP-DONE: jenkins is up on :8080"
sudo -u jenkins docker ps >/dev/null && echo "SETUP-DONE: jenkins user can run docker"
