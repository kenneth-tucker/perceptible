#!/bin/bash
# Deploy script for syncing camera-service to Raspberry Pi
# Usage: ./scripts/deploy.sh [pi-hostname-or-ip]
# Environment variables: PI_USER, PI_HOST, PI_DEPLOY_DIR, BUILD_TYPE, USE_PASSWORD, SSHPASS

set -e  # Exit on error

# Configuration
PI_USER="${PI_USER:-pi}"
PI_HOST="${1:-${PI_HOST:-raspberrypi.local}}"
PI_DEPLOY_DIR="${PI_DEPLOY_DIR:-/home/$PI_USER/perceptible}"
BUILD_TYPE="${BUILD_TYPE:-Release}"

# Set up SSH/SCP commands with optional password authentication
if [ "$USE_PASSWORD" = "true" ] && [ -n "$SSHPASS" ]; then
    SSH_CMD="sshpass -e ssh -o StrictHostKeyChecking=no"
    SCP_CMD="sshpass -e scp -o StrictHostKeyChecking=no"
else
    SSH_CMD="ssh"
    SCP_CMD="scp"
fi

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Perceptible Deployment Script ===${NC}"
echo "Target: ${PI_USER}@${PI_HOST}"
echo "Build Type: ${BUILD_TYPE}"
echo ""

# Check if cross-compiler is available (using aarch64 for 64-bit ARM)
if ! command -v aarch64-linux-gnu-gcc &> /dev/null; then
    echo -e "${RED}Error: ARM 64-bit cross-compiler not found${NC}"
    echo "Install with: sudo apt-get install gcc-aarch64-linux-gnu g++-aarch64-linux-gnu"
    exit 1
fi

# Create build directory
BUILD_DIR="build-arm"
echo -e "${BLUE}Building for ARM...${NC}"
mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

# Configure with toolchain
cmake -DCMAKE_TOOLCHAIN_FILE=../cmake/toolchain-arm.cmake \
      -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
      ..

# Build
cmake --build . -j$(nproc)
cd ..

echo -e "${GREEN}✓ Build complete${NC}"
echo ""

# Test SSH connection
echo -e "${BLUE}Testing connection to Raspberry Pi...${NC}"
if ! $SSH_CMD -o ConnectTimeout=5 "${PI_USER}@${PI_HOST}" "exit" 2>/dev/null; then
    echo -e "${RED}Error: Cannot connect to ${PI_USER}@${PI_HOST}${NC}"
    echo "Make sure:"
    echo "  1. The Raspberry Pi is powered on and connected to network"
    echo "  2. SSH is enabled on the Pi"
    if [ "$USE_PASSWORD" != "true" ]; then
        echo "  3. You can SSH without password (use ssh-copy-id)"
    fi
    exit 1
fi
echo -e "${GREEN}✓ Connection successful${NC}"
echo ""

# Create remote directories
echo -e "${BLUE}Creating remote directories...${NC}"
$SSH_CMD "${PI_USER}@${PI_HOST}" "mkdir -p ${PI_DEPLOY_DIR}/bin ${PI_DEPLOY_DIR}/web-service ${PI_DEPLOY_DIR}/images"

# Sync camera service binary
echo -e "${BLUE}Syncing camera service...${NC}"
$SCP_CMD "$BUILD_DIR/src/camera-service/camera-service" "${PI_USER}@${PI_HOST}:${PI_DEPLOY_DIR}/bin/"

# Sync web service files
echo -e "${BLUE}Syncing web service...${NC}"
$SCP_CMD src/web-service/main.py "${PI_USER}@${PI_HOST}:${PI_DEPLOY_DIR}/web-service/"
$SCP_CMD src/web-service/requirements.txt "${PI_USER}@${PI_HOST}:${PI_DEPLOY_DIR}/web-service/"
if [ -f src/web-service/.env.example ]; then
    $SCP_CMD src/web-service/.env.example "${PI_USER}@${PI_HOST}:${PI_DEPLOY_DIR}/web-service/"
fi

# Set up Python virtual environment and install dependencies
echo -e "${BLUE}Setting up Python virtual environment...${NC}"
$SSH_CMD "${PI_USER}@${PI_HOST}" "cd ${PI_DEPLOY_DIR}/web-service && python3 -m venv venv" || {
    echo -e "${YELLOW}Note: If venv creation fails, install python3-venv: sudo apt install python3-venv${NC}"
}

echo -e "${BLUE}Installing Python dependencies...${NC}"
$SSH_CMD "${PI_USER}@${PI_HOST}" "cd ${PI_DEPLOY_DIR}/web-service && source venv/bin/activate && pip install -r requirements.txt" || \
    echo -e "${RED}Warning: Failed to install Python dependencies. You may need to install them manually.${NC}"

echo -e "${GREEN}✓ Deployment complete${NC}"
echo ""
echo "Services deployed to ${PI_DEPLOY_DIR}"
echo ""
echo "To run camera service:"
echo "  ssh ${PI_USER}@${PI_HOST}"
echo "  cd ${PI_DEPLOY_DIR}/bin"
echo "  ./camera-service"
echo ""
echo "To run web service:"
echo "  ssh ${PI_USER}@${PI_HOST}"
echo "  cd ${PI_DEPLOY_DIR}/web-service"
echo "  source venv/bin/activate && python3 main.py"
