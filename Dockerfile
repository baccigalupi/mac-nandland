FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
	&& apt-get install -y --no-install-recommends \
		fpga-icestorm \
		fpga-icestorm-chipdb \
		make \
		nextpnr-ice40 \
		nextpnr-ice40-chipdb \
		yosys \
	&& rm -rf /var/lib/apt/lists/*

WORKDIR /mac-nandland-go-learning/designs
