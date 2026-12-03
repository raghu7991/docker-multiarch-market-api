# docker-multiarch-market-api

A small Flask market API packaged as a **multi-architecture Docker image**
(`linux/amd64` + `linux/arm64`), built to practise the real problems teams hit
when developers build on Apple Silicon Macs and deploy to mixed fleets of
Intel/AMD and AWS Graviton (ARM) servers.

## What the API exposes

| Endpoint  | Returns |
|-----------|---------|
| `/health` | `{"status": "ok"}`, used by health checks |
| `/info`   | The container's CPU architecture, its hostname and the app version |
| `/tools`  | The container's CPU vs the CPU of the bundled `yq` binary, and whether they **match** |

`/tools` reads the CPU type from the binary's ELF header (bytes 18-19:
`0x3E` = x86_64, `0xB7` = aarch64), so it detects a wrong-architecture binary
even when QEMU emulation would let it run.

## Step 1: the bug this project starts from (intentional)

The current `Dockerfile` hard-codes the **amd64** download of `yq`:

```dockerfile
ADD --chmod=755 https://github.com/mikefarah/yq/releases/download/v4.44.3/yq_linux_amd64 /usr/local/bin/yq
```

Built for ARM, the image contains an x86_64 tool:

```json
{"container_arch": "aarch64", "yq_binary_arch": "x86_64", "match": false}
```

- On an Apple Silicon Mac with QEMU/binfmt installed, `yq` **still runs** through
  emulation, which hides the bug.
- On a real ARM server (no emulator), it fails with **`Exec format error`**.

### Second issue found along the way

`ADD <url>` saves downloaded files with mode `600` (root-only). With
`RUN chmod +x` the file became `711` (execute but no read), and the app, which
runs as a non-root user, got `PermissionError` when reading the binary.
Fixed with `ADD --chmod=755`.

## Run it (Step 1, single architecture)

```bash
# Build for the local CPU and load it into the local image store
docker buildx build --platform linux/arm64 -t multiarch-api:buggy --load .

docker run -d --name api-buggy -p 5060:5000 multiarch-api:buggy
curl -s localhost:5060/tools
```

## Roadmap

- [x] Step 1: reproduce the hidden wrong-architecture binary bug
- [x] Step 2: fix with `TARGETARCH` + checksum verification, build and push both architectures
- [x] Step 3: speed up emulated builds with a registry build cache
- [ ] Step 4: run a mixed fleet (amd64 + arm64 replicas) behind nginx
- [ ] Step 5: incident drills and recap

## Skills demonstrated

Docker multi-stage concepts, `docker buildx`, multi-platform images and OCI
image indexes, QEMU/binfmt emulation, `TARGETARCH`/`TARGETPLATFORM` build args,
non-root containers, file permissions in images, debugging with ELF headers.
