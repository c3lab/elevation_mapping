# ROS_DISTRO, ROS_DOMAIN_ID, CONFIG_FILES and the Zenoh settings come from .env.
# .env is local (gitignored): it is created from .env.example the first time.
.env:
	cp .env.example .env
include .env
export

IMAGE_NAME     = elevation_mapping:$(ROS_DISTRO)
CONTAINER_NAME = elevation_mapping_container
DOCKER_DIR     = docker_ws
WORKSPACE_DIR  = $(shell pwd)
# build/, install/ and log/ of the workspace. Host dir, gitignored, reused at
# every start. Written by the container (root): clean it with `make clean`.
CACHE_DIR      = $(WORKSPACE_DIR)/.cache
# Set to anything to skip the entrypoint's colcon build:
#     make run SKIP_BUILD=1
SKIP_BUILD    ?=
# X authority of the desktop session, mounted at the same path so rviz2 can open
# a window. On Wayland (Xwayland) it is a per-session file, hence $XAUTHORITY.
XAUTH         ?= $(if $(XAUTHORITY),$(XAUTHORITY),$(HOME)/.Xauthority)

# What every container gets: the sources, the cache (build/install/log over
# /ros_ws), the config, and the settings of .env.
DOCKER_COMMON = \
	--net host \
	--ipc=host \
	--env-file .env \
	--env="SKIP_BUILD=$(SKIP_BUILD)" \
	--volume="$(WORKSPACE_DIR)/ros_ws:/ros_ws" \
	--volume="$(CACHE_DIR)/build:/ros_ws/build" \
	--volume="$(CACHE_DIR)/install:/ros_ws/install" \
	--volume="$(CACHE_DIR)/log:/ros_ws/log" \
	--volume="$(WORKSPACE_DIR)/config:/config:ro" \
	--workdir="/ros_ws"

# The desktop session's X display, for rviz2.
DOCKER_X11 = \
	--privileged \
	--env="DISPLAY" \
	--env="XAUTHORITY=$(XAUTH)" \
	--env="QT_X11_NO_MITSHM=1" \
	--volume="/tmp/.X11-unix:/tmp/.X11-unix:rw" \
	--volume="$(XAUTH):$(XAUTH):ro"

# `--params-file /config/<file>` for each file of CONFIG_FILES.
PARAMS = $(foreach f,$(CONFIG_FILES),--params-file /config/$(f))

.PHONY: help build run run-dev enter-dev clean cache-dirs

help:
	@echo "make build      build the image"
	@echo "make run        build the workspace, start elevation_mapping with CONFIG_FILES"
	@echo "make run-dev    shell in the container, workspace built and sourced (with X11)"
	@echo "make enter-dev  another shell in the running dev container"
	@echo "make clean      delete .cache (build, install, log)"

build:
	docker build \
		--build-arg ROS_DISTRO=$(ROS_DISTRO) \
		-t $(IMAGE_NAME) -f $(DOCKER_DIR)/Dockerfile $(DOCKER_DIR)

# elevation_mapping with the parameter files of CONFIG_FILES. Needs a Zenoh
# router on this machine (or found by multicast), started elsewhere.
run: cache-dirs
	docker run -it --rm \
		--name $(CONTAINER_NAME)_run \
		$(DOCKER_COMMON) \
		$(IMAGE_NAME) \
		ros2 run elevation_mapping elevation_mapping --ros-args $(PARAMS)

# A shell with the package built and sourced and X11 (rviz2). The container
# stays up while this shell does; `make enter-dev` from another terminal joins it.
run-dev: cache-dirs
	docker run -it --rm \
		--name $(CONTAINER_NAME) \
		$(DOCKER_COMMON) \
		$(DOCKER_X11) \
		$(IMAGE_NAME) bash

# Another shell in the running container. ROS and the workspace are sourced by
# /root/.bashrc, since exec does not go through the entrypoint.
enter-dev:
	docker exec -it $(CONTAINER_NAME) bash

# Mount points: the container's build/, install/ and log/.
cache-dirs:
	mkdir -p $(CACHE_DIR)/build $(CACHE_DIR)/install $(CACHE_DIR)/log

# The cache belongs to root (written by the container): delete it from there.
clean:
	@if [ -d $(CACHE_DIR) ]; then \
		docker run --rm --entrypoint bash --volume="$(CACHE_DIR):/cache" $(IMAGE_NAME) \
			-c 'rm -rf /cache/* /cache/.[!.]*'; \
	fi
