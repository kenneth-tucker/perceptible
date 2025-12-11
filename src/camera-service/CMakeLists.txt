# Camera Service - Captures and processes images on Raspberry Pi

# Find required packages
# Note: Add camera libraries here when implementing (e.g., libcamera, OpenCV)
# find_package(OpenCV REQUIRED)

# Define the executable
add_executable(camera-service
    main.cpp
)

# Link libraries
# target_link_libraries(camera-service PRIVATE ${OpenCV_LIBS})

# Include directories
# target_include_directories(camera-service PRIVATE ${OpenCV_INCLUDE_DIRS})

# Installation
install(TARGETS camera-service
    RUNTIME DESTINATION bin
)

# For Raspberry Pi, we might want to install as a systemd service
if(UNIX AND NOT APPLE)
    # TODO: Add systemd service file installation
endif()
