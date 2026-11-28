#!/usr/bin/env bash

function add_host_dependencies__oranju_docker_dns() {
	:
}

function host_pre_docker_launch__oranju_docker_dns() {
	local dns="${ORANJU_DOCKER_DNS:-1.1.1.1}"
	DOCKER_EXTRA_ARGS+=("--dns" "${dns}" "--dns" "1.0.0.1")
}
