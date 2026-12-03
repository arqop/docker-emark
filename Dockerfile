# syntax=docker/dockerfile:1
FROM debian:bullseye-slim@sha256:70509c95d1857a3704c0a5d92ee2e0adac95f612a9386889d70760bfd7c1ebba AS build
ARG SOURCE_COMMIT=86ce52719380aba352536a6a56948e929a3354a2
ARG SOURCE_ARCHIVE_SHA256=496a9ae8e513113f50ab6ef9ca30d644da9fa64fd54439a23735eafd66e0a276
ARG MAKE_JOBS=2
ENV DEBIAN_FRONTEND=noninteractive
RUN rm -f /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources \
 && printf '%s\n' 'deb [check-valid-until=no] http://archive.debian.org/debian bullseye main' 'deb [check-valid-until=no] http://archive.debian.org/debian-security bullseye-security main' > /etc/apt/sources.list \
 && apt-get -o Acquire::Check-Valid-Until=false update \
 && apt-get install -y --no-install-recommends ca-certificates curl binutils build-essential python3 pkg-config zlib1g-dev libssl-dev libboost-system-dev libboost-filesystem-dev libboost-program-options-dev libboost-thread-dev libboost-chrono-dev libdb++-dev \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /tmp
RUN curl --fail --show-error --location --retry 3 "https://codeload.github.com/arqop/eMark/tar.gz/$SOURCE_COMMIT" -o source.tar.gz \
 && printf '%s  source.tar.gz\n' "$SOURCE_ARCHIVE_SHA256" | tr -d '\r' | sha256sum --check --strict \
 && mkdir source && tar -xzf source.tar.gz -C source --strip-components=1
WORKDIR /tmp/source/src
RUN sed -i \
    -e 's/^ARCH:=.*/ARCH:=$(shell uname -m)/' \
    -e '/BOOST_INCLUDE_PATH=/d' -e '/BOOST_LIB_PATH=/d' \
    -e '/BDB_INCLUDE_PATH=/d' -e '/BDB_LIB_PATH=/d' \
    -e '/OPENSSL_INCLUDE_PATH=/d' -e '/OPENSSL_LIB_PATH=/d' \
    -e 's/-l boost_system/-lboost_system/g' \
    -e 's/-l boost_filesystem/-lboost_filesystem/g' \
    -e 's/-l boost_program_options/-lboost_program_options/g' \
    -e 's/-l boost_thread/-lboost_thread/g' \
    -e 's/-l boost_chrono/-lboost_chrono/g' \
    -e 's/-l db_cxx/-ldb_cxx/g' makefile.unix \
 && make -f makefile.unix -j"$MAKE_JOBS" USE_UPNP=- \
 && install -d /out/bin && install -m 0755 eMarkd /out/bin/eMarkd && strip --strip-unneeded /out/bin/eMarkd

FROM debian:bullseye-slim@sha256:70509c95d1857a3704c0a5d92ee2e0adac95f612a9386889d70760bfd7c1ebba
ARG SOURCE_COMMIT=86ce52719380aba352536a6a56948e929a3354a2
ARG EMARK_VERSION=2.1.2.0
LABEL org.opencontainers.image.title="eMark daemon" org.opencontainers.image.source="https://github.com/arqop/docker-emark" org.opencontainers.image.revision="$SOURCE_COMMIT" org.opencontainers.image.version="$EMARK_VERSION"
ENV DEBIAN_FRONTEND=noninteractive HOME=/home/emark
RUN rm -f /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources \
 && printf '%s\n' 'deb [check-valid-until=no] http://archive.debian.org/debian bullseye main' 'deb [check-valid-until=no] http://archive.debian.org/debian-security bullseye-security main' > /etc/apt/sources.list \
 && apt-get -o Acquire::Check-Valid-Until=false update \
 && apt-get install -y --no-install-recommends ca-certificates libssl1.1 libdb5.3++ libboost-system1.74.0 libboost-filesystem1.74.0 libboost-thread1.74.0 libboost-program-options1.74.0 libboost-chrono1.74.0 \
 && rm -rf /var/lib/apt/lists/* \
 && groupadd --system --gid 10001 emark \
 && useradd --system --uid 10001 --gid 10001 --create-home --home-dir /home/emark --shell /usr/sbin/nologin emark \
 && install -d -o 10001 -g 10001 /home/emark/.eMark /usr/share/doc/emark
COPY --from=build /out/bin/eMarkd /usr/local/bin/eMarkd
COPY --from=build /tmp/source/COPYING /usr/share/doc/emark/COPYING
RUN ldd /usr/local/bin/eMarkd > /tmp/ldd && cat /tmp/ldd && ! grep -F 'not found' /tmp/ldd \
 && /usr/local/bin/eMarkd --version 2>&1 | grep -F "$EMARK_VERSION" && rm /tmp/ldd
WORKDIR /home/emark
USER 10001:10001
VOLUME ["/home/emark/.eMark"]
EXPOSE 4555/tcp
ENTRYPOINT ["eMarkd"]
