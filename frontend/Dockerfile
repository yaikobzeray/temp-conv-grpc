# ---------------------------------------------------------------
# Stage 1: Build Flutter web app
# We use the pre-built output from `flutter build web --release`
# OR we can build inside Docker (slower but fully reproducible).
# Here we build inside Docker for a self-contained CI/CD pipeline.
# ---------------------------------------------------------------
FROM --platform=linux/amd64 ghcr.io/cirruslabs/flutter:stable AS builder

WORKDIR /app

# Copy dependency manifests first for layer caching
COPY pubspec.yaml pubspec.lock ./
# Also copy generated protobuf Dart files (checked in to repo)
COPY lib/generated ./lib/generated/

RUN flutter pub get

# Copy the rest of the source code
COPY . .

# Build Flutter web in release mode.
# --dart-define allows us to inject the backend URL at build time.
# The ARG/ENV pattern lets docker build --build-arg override it.
ARG BACKEND_HOST=tempconv-backend
ARG BACKEND_PORT=8080
RUN flutter build web --release --no-tree-shake-icons \
    --dart-define=BACKEND_HOST=${BACKEND_HOST} \
    --dart-define=BACKEND_PORT=${BACKEND_PORT}

# ---------------------------------------------------------------
# Stage 2: Serve with nginx
# Production-grade web server for static files.
# Final image size: ~50 MB (vs ~2 GB for the Flutter build image).
# ---------------------------------------------------------------
FROM --platform=linux/amd64 nginx:1.27-alpine AS runtime

# Copy our custom nginx config
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copy the built Flutter app from stage 1
COPY --from=builder /app/build/web /usr/share/nginx/html

# Port 80 serves the Flutter app
EXPOSE 80

# nginx is the foreground process; Docker gets signals properly.
CMD ["nginx", "-g", "daemon off;"]
