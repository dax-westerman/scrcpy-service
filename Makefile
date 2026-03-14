# Makefile for scrcpy.d system scripts

.PHONY: test_debian test_arch test_all clean

test_debian:
	chmod +x .scripts/bash_session.sh
	.scripts/bash_session.sh debian

test_arch:
	chmod +x .scripts/bash_session.sh
	.scripts/bash_session.sh arch

test_all:
	$(MAKE) test_debian
	$(MAKE) test_arch

clean:
	chmod +x .scripts/clean_docker.sh
	.scripts/clean_docker.sh
