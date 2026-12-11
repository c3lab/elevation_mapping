# Makefile


ROS_DISTRO := jazzy
IMAGE_NAME  := elevation_mapping:$(ROS_DISTRO)

DOCKERFILE  := docker_ws/Dockerfile

CONTAINER   := elevation_mapping


WORKDIR     := $(shell pwd)

.PHONY: help
help:
	@echo "TODO: add targets"


build:
	@echo "Building $(IMAGE_NAME)..."
	docker build --build-arg ROS_DISTRO=$(ROS_DISTRO) -t $(IMAGE_NAME) -f $(DOCKERFILE) .

run-dev:
	@xhost +local:root 2>/dev/null || true
	docker run --rm -it \
		--gpus all \
		--runtime=nvidia \
		--privileged \
		--network host \
		--ipc host \
		--name $(CONTAINER) \
		-e DISPLAY=$(DISPLAY) \
		-e NVIDIA_DRIVER_CAPABILITIES=all \
		-v /tmp/.X11-unix:/tmp/.X11-unix \
		-v /dev:/dev \
		-v /dev/shm:/dev/shm \
		-v $(WORKDIR)/ros_ws:/ros_ws \
		-v $(WORKDIR)/config:/ros_ws/config \
		-w /ros_ws \
		$(IMAGE_NAME) bash