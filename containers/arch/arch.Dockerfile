FROM scrcpy-builder AS builder

RUN echo "Builder stage..."

FROM archlinux:latest

COPY --from=builder /usr/share/scrcpy.d /usr/share/scrcpy.d
COPY --from=builder /usr/bin/sudo /usr/bin/sudo

RUN echo 'echo -e "Run\n\n/usr/share/scrcpy.d/connect_scrcpy.sh --register --device xyz\n\n to register the test device."' | tee /etc/profile.d/custom.sh >> /etc/bash.bashrc