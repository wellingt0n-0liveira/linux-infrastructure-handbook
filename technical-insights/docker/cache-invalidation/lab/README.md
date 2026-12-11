# Reproduction / Reprodução

Run on an isolated Linux Docker Rootless environment with BuildKit, Bash, network access to Docker Hub and Alpine repositories, and sufficient disk space.

```bash
bash validate.sh
```

The script creates a private temporary evidence directory and four uniquely tagged images. It removes only its own image tags on exit, without pruning shared caches. Build cache remains. The script checks timestamp reuse and RUN cache indicators; package equality is reported, not required because repositories are mutable. The script is a new reproduction candidate, not the original executed script. It has not yet been executed against Docker. The historical base is Alpine 3.20; repository availability is not guaranteed. Do not publish raw logs without review.
