# ROS_DISTRO and ROS_DOMAIN_ID come from .env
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
#     make run-dev SKIP_BUILD=1
SKIP_BUILD    ?=
# X authority of the desktop session, mounted at the same path so rviz2 can open
# a window. On Wayland (Xwayland) it is a per-session file, hence $XAUTHORITY.
XAUTH         ?= $(if $(XAUTHORITY),$(XAUTHORITY),$(HOME)/.Xauthority)

.PHONY: help build run-dev enter-dev clean

help:
	@echo "make build      build the image"
	@echo "make run-dev    shell in the container, workspace built and sourced"
	@echo "make enter-dev  another shell in the running container"
	@echo "make clean      delete .cache (build, install, log)"

# kindr_ros is a private repository, cloned in the image over the host's
# ssh-agent: start one first (ssh-add -l must list a key that can read it).
build:
	DOCKER_BUILDKIT=1 docker build --ssh default \
		--build-arg ROS_DISTRO=$(ROS_DISTRO) \
		-t $(IMAGE_NAME) -f $(DOCKER_DIR)/Dockerfile $(DOCKER_DIR)

# A shell with the package built and sourced, with the desktop session's X display
# (privileged, DISPLAY and XAUTHORITY) so rviz2 can open a window. The container
# stays up while this shell does; `make enter-dev` from another terminal joins it.
run-dev:
	mkdir -p $(CACHE_DIR)/build $(CACHE_DIR)/install $(CACHE_DIR)/log
	docker run -it --rm \
		--name $(CONTAINER_NAME) \
		--privileged \
		--net host \
		--ipc=host \
		--env-file .env \
		--env="DISPLAY" \
		--env="XAUTHORITY=$(XAUTH)" \
		--env="QT_X11_NO_MITSHM=1" \
		--env="SKIP_BUILD=$(SKIP_BUILD)" \
		--volume="/tmp/.X11-unix:/tmp/.X11-unix:rw" \
		--volume="$(XAUTH):$(XAUTH):ro" \
		--volume="$(WORKSPACE_DIR)/ros_ws:/ros_ws" \
		--volume="$(CACHE_DIR)/build:/ros_ws/build" \
		--volume="$(CACHE_DIR)/install:/ros_ws/install" \
		--volume="$(CACHE_DIR)/log:/ros_ws/log" \
		--workdir="/ros_ws" \
		$(IMAGE_NAME) bash

# Another shell in the running container. ROS and the workspace are sourced by
# /root/.bashrc, since exec does not go through the entrypoint.
enter-dev:
	docker exec -it $(CONTAINER_NAME) bash

# The cache belongs to root (written by the container): delete it from there.
clean:
	@if [ -d $(CACHE_DIR) ]; then \
		docker run --rm --volume="$(CACHE_DIR):/cache" $(IMAGE_NAME) \
			bash -c 'rm -rf /cache/* /cache/.[!.]*'; \
	fi
