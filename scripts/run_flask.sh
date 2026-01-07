#!/bin/bash

# Network check
echo "Checking internet connectivity..."
if ! ping -c 2 google.com &> /dev/null; then
  echo "❌ ERROR: No internet connection."
  exit 1
fi

# Build Docker image
echo "Building Flask Docker image..."
docker build -t devops-app -f docker/Dockerfile .

# Stop any running container
docker rm -f devops-container || true

# Run container
echo "Running Flask app container..."
docker run -d -p 5000:5000 --name devops-container devops-app

echo "✅ Flask app is running at http://localhost:5000"
