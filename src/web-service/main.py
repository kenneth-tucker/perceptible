#!/usr/bin/env python3
"""
Web Service - REST API for managing and querying image data
"""
import os
from flask import Flask, jsonify, request
from flask_cors import CORS

app = Flask(__name__)
CORS(app)

# Configuration
IMAGE_STORAGE_PATH = os.getenv("IMAGE_STORAGE_PATH", "/home/pi/perceptible/images")
CAMERA_SERVICE_HOST = os.getenv("CAMERA_SERVICE_HOST", "localhost")


@app.route("/")
def index():
    """Health check endpoint"""
    return jsonify({
        "service": "perceptible-web-service",
        "status": "running",
        "version": "0.1.0"
    })


@app.route("/api/images", methods=["GET"])
def list_images():
    """List all captured images"""
    # TODO: Implement image listing from storage
    return jsonify({
        "images": [],
        "count": 0
    })


@app.route("/api/images/request", methods=["POST"])
def request_image():
    """Request camera service to capture a new image"""
    # TODO: Implement communication with camera service
    return jsonify({
        "status": "requested",
        "message": "Image capture request sent to camera service"
    }), 202


@app.route("/api/images/<image_id>", methods=["GET"])
def get_image(image_id):
    """Retrieve a specific image by ID"""
    # TODO: Implement image retrieval
    return jsonify({
        "error": "Not implemented"
    }), 501


if __name__ == "__main__":
    port = int(os.getenv("PORT", 5000))
    debug = os.getenv("DEBUG", "false").lower() == "true"
    
    print(f"Starting web service on port {port}")
    print(f"Image storage: {IMAGE_STORAGE_PATH}")
    
    app.run(host="0.0.0.0", port=port, debug=debug)