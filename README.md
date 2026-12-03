# ARQOP eMark image

[![Image build](https://github.com/arqop/docker-emark/actions/workflows/publish.yml/badge.svg)](https://github.com/arqop/docker-emark/actions/workflows/publish.yml)

This repository builds the eMark daemon for `linux/amd64` from the upstream `emarkproject/eMark` source forked to [`arqop/eMark`](https://github.com/arqop/eMark). Image tag `v2.1.2.0` is pinned to commit `86ce52719380aba352536a6a56948e929a3354a2`; the codeload archive SHA-256 is `496a9ae8e513113f50ab6ef9ca30d644da9fa64fd54439a23735eafd66e0a276`.

The Dockerfile applies the existing Linux makefile adjustments needed by eMark's legacy build, then verifies the runtime libraries and daemon version. It runs as UID/GID 10001 with `/home/emark` as its home and launches `eMarkd` directly. The image materials use MIT; the upstream `COPYING` notice is retained in the image under `/usr/share/doc/emark/`.

## Compose

`compose.yaml` publishes only P2P TCP 4555. RPC TCP 4444 is not published. Create a private config in the persistent data directory before starting:

```sh
mkdir -p emark-data
cp eMark.conf.example emark-data/eMark.conf
chmod 600 emark-data/eMark.conf
chown -R 10001:10001 emark-data
docker compose up -d
```

Replace both RPC credential placeholders with private values. Keep wallet and chain data in `emark-data`; do not include that directory in an image build. The sample sets the usual 0.75 CPU and 1 GiB memory limits used on Elias. For migrations, retain the node's existing `eMark.conf` and datadir unchanged.

The published image is `ghcr.io/arqop/emark:v2.1.2.0`.
