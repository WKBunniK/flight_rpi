#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"
docker compose up -d dev foxglove mediamtx

t() { docker compose exec -T dev tmux "$@"; }
t new-session -d -s pipeline -n camera -c /workspaces/flight_rpi
t send-keys -t pipeline:camera 'cam=$(realpath -e /dev/v4l/by-id/usb-Global_Shutter_Camera_Global_Shutter_Camera_01.00.00-video-index0) && v4l2-ctl -d "$cam" --set-ctrl=focus_automatic_continuous=0 && ros2 run usb_cam usb_cam_node_exe --ros-args -r __ns:=/usb_cam -r __node:=camera --params-file ros2_ws/src/flight_bringup/config/camera.yaml -p video_device:="$cam"' Enter

t new-window -d -t pipeline: -n mavros -c /workspaces/flight_rpi
t send-keys -t pipeline:mavros 'fcu=$(realpath -e /dev/serial/by-id/usb-ArduPilot_Pixhawk6X_*-if00) && ros2 launch mavros apm.launch "fcu_url:=serial://${fcu}:115200"' Enter

t new-window -d -t pipeline: -n imu-rtsp -c /workspaces/flight_rpi
t send-keys -t pipeline:imu-rtsp 'ros2 run flight_bridge set_message_interval --ros-args -p message_id:=27 -p message_rate:=200.0 && python3 scripts/ros_image_to_rtsp.py' Enter

t new-window -d -t pipeline: -n vins -c /workspaces/flight_rpi
t send-keys -t pipeline:vins 'mkdir -p ros2_ws/log/vins_rpi5 && ros2 run vins vins_node "$PWD/ros2_ws/src/flight_bringup/config/vins_mono_imu.yaml"' Enter

exec docker compose exec dev tmux attach -t pipeline
