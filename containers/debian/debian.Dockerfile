FROM scrcpy-builder AS builder

RUN echo "Builder stage..."

FROM debian:stable-slim

COPY --from=builder /tmp/scrcpy_files.tar.gz /tmp/scrcpy_files.tar.gz
RUN tar -xzf /tmp/scrcpy_files.tar.gz -C / && rm /tmp/scrcpy_files.tar.gz

RUN echo "Testing the scrcpy installation in the final image..."
ENTRYPOINT [ "/usr/share/scrcpy.d/coverage_test.sh" ]
