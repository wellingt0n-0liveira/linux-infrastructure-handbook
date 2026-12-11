FROM alpine:3.20

RUN apk upgrade --no-cache \
    && date -u +%Y-%m-%dT%H:%M:%SZ \
        > /build-timestamp.txt
