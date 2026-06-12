#!/bin/bash
# Run this ONCE on your EC2 instance to prepare it for deployments
# Usage: ssh ubuntu@<EC2-IP> 'bash -s' < scripts/ec2-setup.sh

set -e

echo "🔧 Updating system packages..."
sudo apt-get update -y
sudo apt-get upgrade -y

echo "🐳 Installing Docker..."
sudo apt-get install -y \
    ca-certificates curl gnupg lsb-release

sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg

echo "deb [arch=$(dpkg --print-architecture) \
    signed-by=/etc/apt/keyrings/docker.gpg] \
    https://download.docker.com/linux/ubuntu \
    $(lsb_release -cs) stable" \
    | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

sudo apt-get update -y
sudo apt-get install -y docker-ce docker-ce-cli containerd.io

echo "👤 Adding ubuntu user to docker group..."
sudo usermod -aG docker ubuntu

echo "🚀 Starting Docker service..."
sudo systemctl enable docker
sudo systemctl start docker

echo "✅ EC2 setup complete! Re-login for group changes to take effect."
docker --version
