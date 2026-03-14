FROM scrcpy-builder AS builder

RUN echo "Builder stage..."

FROM debian:stable-slim

COPY --from=builder /tmp/scrcpy_files.tar.gz /tmp/scrcpy_files.tar.gz
RUN tar -xzf /tmp/scrcpy_files.tar.gz -C / && rm /tmp/scrcpy_files.tar.gz && \
    rm -rf /var/lib/apt/lists/* && \
    apt-get clean && \
    rm -rf /tmp/* /var/tmp/* /usr/share/doc/* /usr/share/man/* /usr/share/info/* /usr/share/lintian/* /usr/share/locale/* /usr/share/localization/* /var/cache/* /var/log/*

RUN 




