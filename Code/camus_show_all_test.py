"""
Camus: Camera for Mus musculus
TEST recording script.

Opens every camera currently plugged in to the computer (like camus_show_all.py)
and records video from each one using the CamusSplit LED settings (like camus_ledsplit).

Use this to test different settings (exposure, brightness, etc.) on a new camera/LED
setup. The actual exposure, brightness, and camera number are:
  - printed to the console at startup
  - overlaid on each live preview window
  - written to a *_settings.txt file alongside the .avi

Output: Data/show_all test videos/TEST_<timestamp>_cam<N>_<device>.avi

Press 'q' or 'Q' in any preview window to stop all recordings.
"""

import os
import os.path
import datetime
import cv2  # OpenCV
from multiprocessing import Process
from camus_util import (
    check_platform,
    camus_capture_settings,
    camus_window_pos,
    get_all_camera_status,
)


# ---- TEST CONFIG: change these while testing ----------------------------
LED_TYPE = "CamusSplit"   # Pulls exposure=-8.0, brightness=32.0 from camus_util
OUTPUT_FOLDER = os.path.join("Data", "show_all test videos")
FILE_PREFIX = "TEST"
DISPLAY_SCALE = 3         # Preview window = 1/DISPLAY_SCALE of full-res capture
# -------------------------------------------------------------------------


def process_camera(assigned_cam_num, idx_cam, device_name,
                   num_first_valid_camera, session_timestamp):
    # --- Capture settings (same call ledsplit makes) ---
    cap_set, CAP_CODEC = camus_capture_settings(device_name, LED_TYPE)

    # --- Open camera ---
    cap = cv2.VideoCapture(idx_cam, cv2.CAP_DSHOW)  # DSHOW needed on Windows to actually apply settings
    if not cap.isOpened():
        print(f'*** Could not open Cam {assigned_cam_num} '
              f'(OpenCV idx {idx_cam}, device {device_name}) ***')
        return

    # Apply all properties from cap_set
    for prop in cap_set:
        temp_prop = 'CAP_PROP_' + prop.upper()
        cap.set(getattr(cv2, temp_prop), cap_set[prop])
    # Codec must be set LAST per camus_util note
    cap.set(cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*CAP_CODEC))

    # --- Read back the values the camera actually accepted ---
    actual_width  = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
    actual_height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
    actual_fps    = cap.get(cv2.CAP_PROP_FPS)
    actual_exp    = cap.get(cv2.CAP_PROP_EXPOSURE)
    actual_bright = cap.get(cv2.CAP_PROP_BRIGHTNESS)

    # Report to console
    print(f'--- Cam {assigned_cam_num}: {device_name} (OpenCV idx {idx_cam}) ---')
    print(f'    Resolution : {actual_width} x {actual_height} @ {actual_fps:.2f} fps')
    print(f'    Exposure   : {actual_exp:.1f}   (target {cap_set.get("exposure", "n/a")})')
    print(f'    Brightness : {actual_bright:.1f}   (target {cap_set.get("brightness", "n/a")})')

    # --- Set up output video file ---
    safe_device = device_name.replace(' ', '_').replace('/', '_')
    file_base = f'{FILE_PREFIX}_{session_timestamp}_cam{assigned_cam_num}_{safe_device}'
    file_vid_path = os.path.join(OUTPUT_FOLDER, f'{file_base}.avi')

    # Save with MJPG to match the capture codec (no transcoding)
    fourcc = cv2.VideoWriter_fourcc(*'MJPG')
    save_fps = float(cap_set.get('fps', actual_fps if actual_fps > 0 else 30.0))
    file_vid = cv2.VideoWriter(file_vid_path, fourcc, save_fps,
                               (actual_width, actual_height))
    if not file_vid.isOpened():
        print(f'*** Could not open video writer for {file_vid_path} ***')
        cap.release()
        return

    # --- Drop a sidecar settings file so we know what was used for this recording ---
    file_meta_path = os.path.join(OUTPUT_FOLDER, f'{file_base}_settings.txt')
    with open(file_meta_path, 'w') as f:
        f.write(f'Camera Number     : {assigned_cam_num}\n')
        f.write(f'OpenCV Index      : {idx_cam}\n')
        f.write(f'Device Name       : {device_name}\n')
        f.write(f'LED Type          : {LED_TYPE}\n')
        f.write(f'Resolution        : {actual_width} x {actual_height}\n')
        f.write(f'FPS (target/read) : {cap_set.get("fps", "n/a")} / {actual_fps:.2f}\n')
        f.write(f'Exposure (target/read)   : {cap_set.get("exposure", "n/a")} / {actual_exp:.1f}\n')
        f.write(f'Brightness (target/read) : {cap_set.get("brightness", "n/a")} / {actual_bright:.1f}\n')
        f.write(f'Session timestamp : {session_timestamp}\n')
        f.write('\n--- Full target cap_set ---\n')
        for prop, val in cap_set.items():
            f.write(f'  {prop}: {val}\n')

    # --- Preview window ---
    VID_WIDTH  = int(actual_width  / DISPLAY_SCALE)
    VID_HEIGHT = int(actual_height / DISPLAY_SCALE)

    font       = cv2.FONT_HERSHEY_SIMPLEX
    fontScale  = 0.6
    color      = (0, 0, 255)   # Red in BGR
    thickness  = 1

    window_name = f'Camus TEST: Cam {assigned_cam_num}, idx {idx_cam}: {device_name}'
    window_x, window_y = camus_window_pos(assigned_cam_num, VID_WIDTH, VID_HEIGHT,
                                          num_first_valid_camera)
    cv2.namedWindow(window_name)
    cv2.moveWindow(window_name, window_x, window_y)

    num_frame_in_file = 0
    num_frame_skip_show = 1  # Show every frame; raise this if preview is too heavy

    while True:
        ret, frame = cap.read()
        if ret:
            num_frame_in_file += 1

            # Save the FULL-RES, CLEAN frame to disk (no overlay)
            file_vid.write(frame)

            # Show a downscaled copy with overlay info
            if (0 == (num_frame_in_file % num_frame_skip_show)):
                disp = cv2.resize(frame, (VID_WIDTH, VID_HEIGHT))
                overlay_lines = [
                    f'Cam {assigned_cam_num} (idx {idx_cam}): {device_name}',
                    f'Exp: {actual_exp:.1f}   Bright: {actual_bright:.1f}',
                    f'LED: {LED_TYPE}   Frames: {num_frame_in_file}',
                ]
                y = 25
                for line in overlay_lines:
                    disp = cv2.putText(disp, line, (10, y), font, fontScale,
                                       color, thickness, cv2.LINE_AA)
                    y += 22
                cv2.imshow(window_name, disp)

        temp_char = cv2.waitKey(1) & 0xFF
        if temp_char == ord('q') or temp_char == ord('Q'):
            cap.release()
            file_vid.release()
            cv2.destroyAllWindows()
            print(f'Done Cam {assigned_cam_num} ({device_name}): '
                  f'{num_frame_in_file} frames -> {file_vid_path}')
            return


### MAIN ###
if __name__ == '__main__':
    check_platform()

    # Make sure output folder exists
    os.makedirs(OUTPUT_FOLDER, exist_ok=True)

    # One timestamp for the whole session so all cameras' files group together
    session_timestamp = datetime.datetime.now().strftime('%Y%m%d_%H%M%S')

    print('===== Camus SHOW_ALL TEST recording =====')
    print(f'LED type        : {LED_TYPE}')
    print(f'Output folder   : {os.path.abspath(OUTPUT_FOLDER)}')
    print(f'Session stamp   : {session_timestamp}')
    print(f'File prefix     : {FILE_PREFIX}')
    print('Press "q" in any preview window to stop all cameras.\n')

    # Find all currently connected cameras
    df, file_info = get_all_camera_status()
    df_row_default = df.where(
        (df.Status == "Found") | (df.Status == "Plugged in, Not in file")
    ).first_valid_index()
    if df_row_default is None:
        print("No cameras currently plugged in. Quitting.")
        raise SystemExit
    num_first_valid_camera = int(df.loc[df_row_default, "CameraNum"])

    processes = []
    for idx_cam, temp_path in enumerate(df['DevicePath']):
        if df["Status"][idx_cam] == 'Not found':
            continue
        p = Process(
            target=process_camera,
            args=(
                df['CameraNum'][idx_cam],
                df['IndexCV2'][idx_cam],
                df['DeviceName'][idx_cam],
                num_first_valid_camera,
                session_timestamp,
            ),
        )
        p.start()
        processes.append(p)

    if not processes:
        print("No active cameras to record from. Quitting.")
        raise SystemExit

    print(f'Started {len(processes)} camera process(es).\n')

    # If any one process exits, terminate all the others (same pattern as show_all)
    done = False
    while not done:
        for p_check in processes:
            if not p_check.is_alive():
                for p_end in processes:
                    p_end.terminate()
                done = True
                break
    for p in processes:
        p.join()

    print('All cameras stopped. Done.')
