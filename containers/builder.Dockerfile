FROM debian:stable-slim AS stage_1

RUN echo > /tmp/file-list.txt

RUN apt-get update && apt-get install -y curl vim

FROM stage_1 AS stage_2

#--------------- vi ------------------------------------

RUN echo /usr/bin/vi >> /tmp/file-list.txt

#--------------- mock sudo -----------------------------

RUN echo '#!/bin/sh' > /usr/bin/sudo && \
    echo 'exec "$@"' >> /usr/bin/sudo && \
    chmod +x /usr/bin/sudo

RUN echo /usr/bin/sudo >> /tmp/file-list.txt

#---------------- scrcpy service------------------------


RUN mkdir -p /usr/share/scrcpy.d
COPY connect_scrcpy.sh /usr/share/scrcpy.d/

RUN chmod +x /usr/share/scrcpy.d/connect_scrcpy.sh

RUN if [ -f /usr/share/scrcpy.d/connect_scrcpy.sh ]; then \
    echo "Test passed: connect_scrcpy.sh exists"; \
    else \
    echo "Test failed: connect_scrcpy.sh missing" && \
    exit 1; \
    fi

RUN ln -s /usr/share/scrcpy.d/connect_scrcpy.sh /usr/bin/connect_scrcpy.sh
RUN echo /usr/share/scrcpy.d/connect_scrcpy.sh >> /tmp/file-list.txt
RUN echo /usr/bin/connect_scrcpy.sh >> /tmp/file-list.txt

#---------------- scrcpy binary -----------------------

RUN curl -LO https://github.com/Genymobile/scrcpy/releases/download/v3.3.4/scrcpy-linux-x86_64-v3.3.4.tar.gz && \
    tar -xzf scrcpy-linux-x86_64-v3.3.4.tar.gz -C /usr/share/scrcpy.d/ --strip-components=1 && \
    rm scrcpy-linux-x86_64-v3.3.4.tar.gz

RUN find /usr/share/scrcpy.d/ -type f >> /tmp/file-list.txt
RUN ln -s /usr/share/scrcpy.d/scrcpy /usr/bin/scrcpy
RUN echo /usr/bin/scrcpy >> /tmp/file-list.txt


#---------------- .bashrc additions -------------------
RUN for cmd in \
    'alias test_register="/usr/share/scrcpy.d/connect_scrcpy.sh --register --device xyz --packages"' \
    'alias ll="ls -alF"' \
    'export PATH="/usr/share/scrcpy.d:${PATH}"'; do \
    echo "$cmd" >> /etc/profile.d/custom.sh; \
    echo "$cmd" >> /etc/bash.bashrc; \
    done

RUN echo /etc/profile.d/custom.sh >> /tmp/file-list.txt
RUN echo /etc/bash.bashrc >> /tmp/file-list.txt

#---------------- coverage test script ----------------

COPY ./.scripts/coverage_test.sh /usr/share/scrcpy.d/coverage_test.sh
RUN chmod +x /usr/share/scrcpy.d/coverage_test.sh
RUN ln -s /usr/share/scrcpy.d/coverage_test.sh /usr/bin/coverage_test.sh
RUN echo /usr/share/scrcpy.d/coverage_test.sh >> /tmp/file-list.txt
RUN echo /usr/bin/coverage_test.sh >> /tmp/file-list.txt

#---------------- file bundle to copy downstream ------

RUN tar -czf /tmp/scrcpy_files.tar.gz -T /tmp/file-list.txt

FROM stage_2 AS builder

RUN echo "builder completed"
