#!/bin/bash
set -e

# -----------------------------
# Function to check and kill process using a port
# -----------------------------
function free_port() {
    # Kill any process using port 8080
    if lsof -i :8080 &> /dev/null; then
        echo "⚠️ Port 8080 busy. Killing process..."
        sudo kill -9 $(lsof -t -i :8080)
        echo "✅ Port 8080 freed"
    fi

}

# -----------------------------
# Function to recreate Docker container
# -----------------------------
function recreate_container() {
    local name=$1
    local image=$2
    local ports=$3
    local volumes=$4

    # Extract host ports from "-p host:container" string
    for port_mapping in $ports; do
        if [[ $port_mapping == -p* ]]; then
            HOST_PORT=${port_mapping#-p }    # remove '-p '
            HOST_PORT=${HOST_PORT%%:*}       # get host port
            free_port $HOST_PORT
        fi
    done

    # Remove old container if exists
    if [ "$(docker ps -aq -f name=^${name}$)" ]; then
        echo "⚠️ Container '$name' already exists. Removing..."
        docker rm -f $name
        echo "✅ Removed old container '$name'"
    fi

    # Run new container
    echo "🚀 Creating new container '$name'..."
    docker run -d $ports $volumes --name $name $image
    echo "✅ Container '$name' is running"
}


# -----------------------------
# Step 1: Internet check
# -----------------------------
echo "=== Step 1: Checking internet connectivity ==="
if ! ping -c 2 google.com &> /dev/null; then
    echo "❌ No internet connection. Fix network and rerun."
    exit 1
fi
echo "✅ Internet OK"

# -----------------------------
# Step 2: Docker check
# -----------------------------
echo "=== Step 2: Checking Docker ==="
if ! command -v docker &> /dev/null; then
    echo "❌ Docker not found. Please install Docker Desktop and enable WSL integration."
    exit 1
fi
echo "✅ Docker found: $(docker --version)"

# -----------------------------
# Step 3: Jenkins setup
# -----------------------------
echo "=== Step 3: Jenkins setup ==="
JENKINS_PORTS="-p 8080:8080 -p 50000:50000"
JENKINS_VOLUMES="-v jenkins_home:/var/jenkins_home -v /var/run/docker.sock:/var/run/docker.sock"
recreate_container "jenkins-container" "jenkins/jenkins:lts" "$JENKINS_PORTS" "$JENKINS_VOLUMES"

# -----------------------------
# Step 4: Flask Docker image
# -----------------------------
echo "=== Step 4: Build Flask Docker image ==="
docker build -t devops-app -f docker/Dockerfile .
echo "✅ Docker image built"

# -----------------------------
# Step 5: Flask app container
# -----------------------------
echo "=== Step 5: Run Flask app container ==="
FLASK_PORTS="-p 5000:5000"
FLASK_VOLUMES=""
recreate_container "devops-container" "devops-app" "$FLASK_PORTS" "$FLASK_VOLUMES"

# -----------------------------
# Step 6: Health check
# -----------------------------
echo "=== Step 6: Health check ==="
sleep 5
if python3 scripts/health_check.py &> /dev/null; then
    echo "✅ Flask health check passed"
else
    echo "❌ Flask health check failed"
fi

echo "=== All steps completed successfully! ==="
