# Use lightweight nginx image
FROM nginx:alpine

# Copy our custom index.html into nginx html directory
COPY index.html /usr/share/nginx/html/index.html

# Expose port 80 for web traffic
EXPOSE 80
