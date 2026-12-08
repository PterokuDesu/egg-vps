FROM alpine:3.23 AS build

RUN apk add --no-cache build-base git linux-headers talloc-dev libarchive-dev pkgconf \
        autoconf automake zlib-dev

ARG PROOT_REF=25dc6a3134891f98a79f57ce1c2c1b23ff15cad1
ARG DROPBEAR_REF=28216cd9af822732a1549b78621c2ea9a76a0fe5

RUN git clone --recurse-submodules https://github.com/proot-me/proot /src/proot \
 && cd /src/proot && git checkout "$PROOT_REF" && git submodule update --init --recursive \
 && test -f lib/uthash/include/uthash.h \
 && make -C src loader.elf build.h WITHOUT_PYTHON=1 \
 && CFLAGS="-std=gnu17" make -C src proot WITHOUT_PYTHON=1 \
 && install -D src/proot /out/bin/proot \
 && /out/bin/proot --version

RUN git clone https://github.com/mkj/dropbear /src/dropbear \
 && cd /src/dropbear && git checkout "$DROPBEAR_REF" \
 && printf '%s\n' \
        '#define DROPBEAR_SVR_PAM_AUTH 0' \
        '#define DROPBEAR_SVR_PASSWORD_AUTH 1' \
        '#define DEFAULT_ROOT_PATH "/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"' \
        '#define DEFAULT_PATH "/usr/local/bin:/usr/bin:/bin"' \
        > localoptions.h \
 && autoconf && autoheader \
 && ./configure --enable-static --disable-zlib --disable-pam --disable-lastlog \
        --disable-utmp --disable-utmpx --disable-wtmp --disable-wtmpx --disable-pututline --disable-pututxline \
 && make PROGRAMS="dropbear dropbearkey" -j"$(nproc)" \
 && install -D dropbear /out/dropbear/dropbear \
 && install -D dropbearkey /out/dropbear/dropbearkey \
 && test "$(readelf -d /out/dropbear/dropbear | grep -c NEEDED)" = "0"

FROM alpine:3.23

RUN apk add --no-cache bash curl ca-certificates tar xz coreutils openssl tini tzdata \
        talloc libarchive procps

COPY --from=build /out/bin/proot /usr/local/bin/proot
COPY --from=build /out/dropbear /opt/vps/dropbear
COPY docker/bin/vps-start /usr/local/bin/vps-start
COPY docker/entrypoint.sh /entrypoint.sh
RUN chmod 755 /usr/local/bin/vps-start /entrypoint.sh \
 && adduser -D -h /home/container -s /bin/bash container

ENV USER=container HOME=/home/container

LABEL org.opencontainers.image.source="https://github.com/PterokuDesu/egg-vps" \
      org.opencontainers.image.description="VPS Container (SSH, Linux): shell Linux lengkap lewat SSH untuk Pterodactyl/Pelican"

USER container
WORKDIR /home/container

ENTRYPOINT ["/sbin/tini","-g","--"]
CMD ["/bin/bash","/entrypoint.sh"]
