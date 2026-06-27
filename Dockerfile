FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
	&& apt-get install -y --no-install-recommends \
		fpga-icestorm \
		fpga-icestorm-chipdb \
		git \
		libusb-1.0-0 \
		make \
		nextpnr-ice40 \
		nextpnr-ice40-chipdb \
		python3-pip \
		python3-venv \
		yosys \
	&& rm -rf /var/lib/apt/lists/*

COPY requirements-programming.txt /tmp/
RUN python3 -m venv /opt/venv \
	&& /opt/venv/bin/pip install --no-cache-dir -r /tmp/requirements-programming.txt \
	&& rm /tmp/requirements-programming.txt

ENV PATH=/opt/venv/bin:$PATH

WORKDIR /work
