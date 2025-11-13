# Nginx Reverse Proxy Setup

This configuration serves the React build through Nginx with SSL enabled.
The `nginx.conf` file routes requests to the frontend (port 3000) and backend API (port 8000).
SSL certificates are placed under `/ssl` for secure communication.
