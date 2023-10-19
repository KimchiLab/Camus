"""
Camus: Camera for Mus musculus
Hardware and software for camera video recordings within mouse lab home cages
This script will try to connect to the camera, change settings,
and record video to a sub folder Data in the current working directory
Make sure you are in the correct working directory

This version checks any potential ID against a spreadsheet 
to find the appropriate camera number
Unfortunately this works on absolute paths for the moment

"""

import time
from datetime import datetime
import os.path  # To navigate paths within the OS
import cv2  # OpenCV
from camus_util import get_camera_index, camus_error, check_platform  # Utility file for camus
import pandas as pd
import subprocess

check_platform()

# Load any planned mouse/camera assignments for this day
dir_user = r'C:\Users\ekimc'
dir_colony = r'OneDrive - Northwestern University\Animal Research'
file_colony_orig = 'MouseColony.xlsx'
file_colony_temp = 'temp_colony.xlsx'
sheet_colony = 'Injections'
# Can not load spreadsheet directly if the file is a OneDrive file open in Excel, copy to a temp file then open
# https://stackoverflow.com/questions/35743905/pd-read-excel-throws-permissionerror-if-file-is-open-in-excel
# Other solutions tried: default engine = xlrd, openpyxl also doesn't work when open; xlwings also doesn't work for active OneDrive files
str_copy = r'copy "C:\Users\ekimc\OneDrive - Northwestern University\Animal Research\MouseColony.xlsx" "C:\Users\ekimc\OneDrive - Northwestern University\Animal Research\temp_colony.xlsx"'
### EK to here, make str_copy programmable
p = subprocess.call(['powershell.exe', str_copy])
df_colony = pd.read_excel(io=os.path.join(dir_user, dir_colony, file_colony_temp), sheet_name=sheet_colony)  # default engine = xlrd, openpyxl also doesn't work when open


# Define save path
SAVE_PATH = 'Data/'
if not os.path.exists(SAVE_PATH):  # Make sure path exists
    SAVE_PATH = ''

# Set Filename/Participant name
FILENAME_DEFAULT = "Test"
filename_prefix = input(f'Enter the filename prefix, typically the participant ID (default={FILENAME_DEFAULT})\nif recording more than one, put dashes between each, e.g. 01-02-04: ') or FILENAME_DEFAULT
print(f'Using filename prefix = {filename_prefix}\n')

# Choose appropriately indexed camera: not straightforward using cv2 and Windows
idx_cam, num_cam_target = get_camera_index()
if idx_cam < 0:
    camus_error('No valid camera chosen, check active valid camera and info file')

# Camera/Capture settings:
# for ELP-USBFHD05MT : 1/2.7" OV2710: valid resolutions (need wide) = 320x240=1.33, 640x480=1.33, 800x600=1.33, 1024x768=1.33, 1280x720=1.78, 1280x1024=1.25, 1920x1080=1.78
cap_set = {
    "frame_width": 1920,
    "frame_height": 1080,
    "fps": 30.0,  # Frames per second: Should be a float. Setting to 30.0 requires MJPG rather than YUY2, and yield ~19.97 fps
    "sharpness": 2.0,  # Min 0.0, Max 6.0, default 2.0
    # Settings to change for brightness adjustments
    "exposure": -8.0,  # Range -1.0 to -13.0; Default -6.0; EXP_TIME=2^(-EXP_VAL), so -6=15.6ms, -7=7.8ms, -8=3.9ms
    "brightness": 20.0,  # Min -64.0, Max 64.0, default 0.0
    "contrast": 32.0,  # Min 0.0, Max 64.0, default 32.0
    "gamma": 100.0,  # Range 72.0 to 500.0, Default0 100.0
    "gain": 0.0,  # Range 0.0 to 100.0; Default 0.0
    "backlight": 1.0,  # Range 0.0 to 2.0; Default 1.0
    # Not needed or supported:
    # "saturation": 32.0,  # Min 0.0, Max 64.0, default 60.0 # Doesn't do much for monochrome images
    # "hue": 0.0, # ??? Min -64.0, Max 64.0, default 0.0 # Doesn't do much for monochrome images
    # cap_white_balance =  # Default CAP_PROP_WHITE_BALANCE_BLUE_U 4600.0, but not same
}
# Folloiwng settings need to be formatted differently
CAP_CODEC = "MJPG" # Codec for camera capture, not saving. Need MJPEG for faster frame rates than YUY2. Needs to be set last after all other settings. Does not support 1280x720 full field of view?!

# Initialize webcam & check settings
print("Opening camera...")
cap = cv2.VideoCapture(idx_cam, cv2.CAP_DSHOW)  # Need to use this for windows compatibility in order to change settings correctly (vs CAP_MSMF? )
if not cap.isOpened():
    camus_error(f'Could not open camera number {num_cam_target}, index {idx_cam}, intended camera number {num_cam_target}')  # Ensure capture index device has been opened
for prop in cap_set:
    temp_prop = 'CAP_PROP_' + prop.upper()
    ret = cap.set(getattr(cv2, temp_prop), cap_set[prop])
    if not ret:
        print(f'Could not adjust camera/capture setting for {prop}')
ret = cap.set(cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*CAP_CODEC))
if not ret:
    print("Could not adjust camera/capture setting for codec")

# Check camera settings applied as expected
for prop in cap_set:
    temp_prop = 'CAP_PROP_' + prop.upper()
    if cap_set[prop] != cap.get(getattr(cv2, temp_prop)):
        print(f'FYI: {prop}: Target= {cap_set[prop]:.1f}, Set= {cap.get(getattr(cv2, temp_prop)):.1f}')
if cv2.VideoWriter_fourcc(*CAP_CODEC) != cap.get(cv2.CAP_PROP_FOURCC):
    print(f'FYI: codec: Target= {cv2.VideoWriter_fourcc(*CAP_CODEC):.1f}, Set= {cap.get(cv2.CAP_PROP_FOURCC)}')


# Video settings for saving, not set by camera settings
VID_COLOR = False  # True=Color, False=black&white/monochrome/graySCALE, filesize only about 5-10% smaller?
SCALE = 3  # How much smaller to make the image, e.g. 3=1/3 of original size
VID_WIDTH = int(cap_set["frame_width"]/SCALE)
VID_HEIGHT = int(cap_set["frame_height"]/SCALE)
# Video Settings: Define the outpt codec and then create VideoWriter object
# fourcc = -1 # to display all available codecs: only for windows and doesn't always work?
# codec=XVID/DIVX/FMP4 -> container=avi. This is about 1/2 the size of open H264/AVC1, at least with default settings.
# Also used by https://github.com/AdaptiveMotorControlLab/Camera_Control/blob/master/camera_control_GUI.py
VID_CODEC = 'XVID'
VID_EXT = 'avi'
# For H264, need to place get the correct openh264-1.8.0-win64.dll version from
# https://github.com/cisco/openh264/releases
# And place in the same dir as the .py python script
# fourcc = cv2.VideoWriter_fourcc(*'H264')  # Same output as x264 & avc1
# VID_EXT = 'mp4'
fourcc = cv2.VideoWriter_fourcc(*VID_CODEC)  # Same output as x264 & avc1


# Setup dummy vars
out = ''
file_csv = ''

# Start counters (frames & time)
print("Starting recording...")
idx_file = 0
num_frame_in_file = [0]  # keep as list
MAX_FRAME_IN_FILE = 2 * 60 * 60 * cap_set['fps']  # hr * min * sec * fps = Guessing at how much time is less than 2GB file, need to confirm
# MAX_FRAME_IN_FILE = 10 * cap_set['fps']  # Guessing at how much time is less than 2GB file, need to confirm
ts_start = time.perf_counter()
window_name = f"{filename_prefix}_Cam{num_cam_target:02d}"

# LOOP runs if capturing has been initialized.
while True:
    # Check if need to setup new files: has the "odometer" rolled over?
    if num_frame_in_file[idx_file] > MAX_FRAME_IN_FILE:
        # Close/release prior output/files
        out.release()  # Video output
        file_csv.close()  # Close csv file
        num_frame_in_file.append(0)  # reset file/frame counter
        idx_file += 1

    if num_frame_in_file[idx_file] == 0:
        # Format filenames and open output files for saving: video out + csv
        filename = f'{filename_prefix}_{datetime.now().strftime("%Y%m%d-%H%M%S")}_Cam{num_cam_target:02d}'
        path_filename = os.path.join(SAVE_PATH, filename)
        out = cv2.VideoWriter(path_filename + "." + VID_EXT, fourcc, cap_set["fps"], (VID_WIDTH, VID_HEIGHT), VID_COLOR)
        # Frame time text file output: this is based on the computer clock, not necessarily the camera clock (which is likely not precise for a webcam regardless)
        file_csv = open(path_filename + ".csv", "w", encoding="utf8")
        # To convert to a datetime number, can use the following formula in excel for cell C1:
        # =VALUE(CONCAT(LEFT(B1,4),"/",MID(B1,5,2),"/",MID(B1,7,2)," ", MID(B1,10,2),":", MID(B1,12,2),":", MID(B1,14,9)))
        # This number is in the units of days, to convert to seconds in cell D1: =24*60*60*C1
        print(f'  Video file {idx_file:3d}: {path_filename}')

    # reads frames from a camera, ret checks return at each frame
    ret, frame = cap.read()
    if ret:
        num_frame_in_file[idx_file] += 1

    # output current frame count/timestamp info (nearest to when obtained), using file counter
    file_csv.write(f'{num_frame_in_file[idx_file]},{datetime.now().strftime("%Y%m%d-%H%M%S.%f")}\n')

    # Convert the frame to graySCALE: need to add False flag at end of VideoWriter call above
    if not VID_COLOR:
        frame = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)

    # Resize frame (if needed?)
    frame = cv2.resize(frame, (VID_WIDTH, VID_HEIGHT))

    # output the frame after converting if necessary
    out.write(frame)

    # Show frame in window
    cv2.imshow(window_name, frame)

    # Quick wait/check for 'q' key to stop the program
    if (cv2.waitKey(1) & 0xFF) == ord('q'):
        break

# Display number of frames collected & fps
ts_end = time.perf_counter()
dur = ts_end - ts_start
print(f'num total frames: {sum(num_frame_in_file)}')
print(f'duration (sec): {dur}')
print(f'fps actual: {sum(num_frame_in_file) / dur}')

# When completely done, close windows/release webcam
cap.release()  # Release webcam
cv2.destroyAllWindows()  # De-allocate any associated memory usage
print("Done!")



