# perceptible
An AI application for identifying and searching image content

## Architecture

- **camera-service**: C++ application running on Raspberry Pi for capturing and processing images
- **web-service**: Python Flask REST API for managing and querying image data
  - Endpoint for requesting image captures
  - API for listing and retrieving images
  - Communicates with camera-service

## Development Setup

### Prerequisites

**For Local Development:**
- CMake 3.16+
- C++17 compatible compiler
- Python 3.8+
- pip (Python package manager)

**For Raspberry Pi Deployment:**
- Linux/WSL with ARM cross-compilation toolchain:
  ```bash
  # On Ubuntu/Debian
  sudo apt-get install gcc-arm-linux-gnueabihf g++-arm-linux-gnueabihf
  # For 64-bit Pi (3B+, 4, 5)
  sudo apt-get install gcc-aarch64-linux-gnu g++-aarch64-linux-gnu
  ```
- SSH access to Raspberry Pi
- rsync (Linux) or scp (Windows)

### Building

**Native Build (x86_64):**
```bash
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build -j$(nproc)
```

**Cross-Compile for Raspberry Pi:**
```bash
# 32-bit ARM (Pi 1, 2, 3)
cmake -B build-arm -DCMAKE_TOOLCHAIN_FILE=cmake/toolchain-arm.cmake -DCMAKE_BUILD_TYPE=Release
cmake --build build-arm -j$(nproc)

# For 64-bit, modify cmake/toolchain-arm.cmake to use aarch64-linux-gnu compilers
```
### Deployment to Raspberry Pi

**Automated Deployment:**

Linux/macOS:
```bash
chmod +x scripts/deploy.sh
PI_USER=pi ./scripts/deploy.sh raspberrypi.local
```

Windows (PowerShell):
```powershell
.\scripts\deploy.ps1 -PiHost raspberrypi.local -PiUser pi
```

The script will:
1. Cross-compile the camera-service for ARM
2. Test SSH connection to your Pi
3. Create necessary directories
4. Sync both camera-service binary and web-service Python files
5. Install Python dependencies (Flask, etc.) on the Pi
6. Display instructions for running both services
5. Display instructions for running

**Manual Deployment:**
```bash
# Build first
cmake -B build-arm -DCMAKE_TOOLCHAIN_FILE=cmake/toolchain-arm.cmake
cmake --build build-arm

# Copy to Pi
scp build-arm/src/camera-service/camera-service pi@raspberrypi.local:/home/pi/perceptible/bin/

# Run on Pi
ssh pi@raspberrypi.local
cd perceptible/bin
./camera-service
```

### SSH Setup (Recommended)

For passwordless deployment:
```bash
ssh-keygen -t ed25519
ssh-copy-id pi@raspberrypi.local
```

## CI/CD

GitHub Actions automatically:
- Builds for both x86_64 and ARM architectures
- Runs tests and static analysis
- Creates downloadable build artifacts
- Validates PRs before merge

See `.github/workflows/build.yml` for pipeline details.

## Project Structure

```
perceptible/
├── src/
│   ├── camera-service/          # C++ camera capture service
│   │   ├── main.cpp
│   │   └── CMakeLists.txt
│   └── web-service/             # Python Flask REST API
│       ├── main.py
│       ├── requirements.txt
│       └── .env.example
├── scripts/
│   ├── deploy.sh               # Linux/macOS deployment
│   └── deploy.ps1              # Windows deployment
├── cmake/
│   └── toolchain-arm.cmake     # ARM cross-compilation config
└── .github/workflows/          # CI/CD pipelines
```

## Contributing

1. Create a feature branch
2. Make changes and test locally
3. Push to GitHub - CI will validate
4. Create PR for review
