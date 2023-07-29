# Camus: Camera for Mus musculus
# Hardware and software for camera video recordings within mouse lab home cages
# This script will try to connect to the camera, change settings, 
# and record video to a sub folder Data in the current working directory
# Make sure you are in the correct working directory

import cv2 # OpenCV
from datetime import datetime
import time
import platform # To check the platform given windwos specific settings
import os.path # To navigate paths within the OS
import re # Regular Expressions
import pandas as pd # To load csv files using pandas
from pygrabber.dshow_graph import FilterGraph # To get Windows DevicePath info for each camera


def get_camera_index():
    idx_return = -1 # Default error return value
    
    # first find what cameras are registered with Windows
    # Get camera info using Windows DSHOW API from pygrabber
    graph = FilterGraph()
    device_names = graph.get_input_devices() # Get device default friendly names, may have more than 1 with same name
    device_paths = graph.get_input_device_paths() # Get DevicePath for each device, unique even if same Friendly names
    
    # Strip device paths to unique part for matching with device details
    format_device_paths = []
    for temp_path in device_paths:
        temp_format = re.findall("\\\\\\\\\\?\\\(.*)#{", temp_path)
        temp_format = temp_format[0]
        temp_format = temp_format.replace("#", "\\")
        format_device_paths.append(temp_format) # Diff is lowercase vs uppercase, and # -> \
    
    # Check if there is saved Camera and Device Path Info
    file_info = r'CamusInfo.csv'
    flag_file_info_found = os.path.isfile(file_info)
    if flag_file_info_found:
        print(f'Camera Selection: file {file_info} found')
        # print("Camera Selection: file %s found" % (file_info))
        df = pd.read_csv(file_info)
        for (count, device_path) in enumerate(df['DevicePath']):
            # print("%2d: %s (%s)" % (df["CameraNum"][count], df["Notes"][count], device_path))
            print(f'{df["CameraNum"][count]:2d}: {df["Notes"][count]} ({device_path})')
            
        # Choose camera from list
        idx_default = df["CameraNum"][0]
        str_cam = input("Enter the camera index (default=%d): " % (idx_default))
        if str_cam == "":
            idx_cam = idx_default
        else:
            idx_cam = int(str_cam) # integer input
        if 0 <= idx_cam and idx_cam <= count:
            # print("Trying camera index = %d, %s: %s" % (idx_cam, df["Notes"][idx_cam], df["DevicePath"][idx_cam]))
            print(f'Trying camera index = {idx_cam}, {df["Notes"][idx_cam]}: {df["DevicePath"][idx_cam]}')
        else:
            # print("Camera index %d vot valid" % (idx_cam))
            print(f'Camera index {idx_cam} vot valid')
            return idx_return, idx_cam
        
        # Make sure camera selected from info file is currently registered
        # Find intended target camera number and translate to devicepath (unique Windows info)
        mask = df["CameraNum"] == idx_cam
        # Make sure camera is in the csv info file
        if sum(mask) == 0:
            # print("Target camera %d not found in Camus info file %s from %s" % (idx_cam, file_info, os.getcwd()))
            print(f'Target camera {idx_cam} not found in Camus info file {file_info} from {os.getcwd()}')
            return idx_return, idx_cam
        # If found, identify target_devicepath for the selected camera
        target_devicepath = df["DevicePath"][mask]
        target_devicepath = target_devicepath.to_string(index = False) # convert to string
        
        # Find the target device path info among the currently registered device paths
        for i, temp_path in enumerate(format_device_paths):
            if temp_path.upper() == target_devicepath.upper():
                idx_return = i
        if idx_return == -1:
            # print("Target camera %d not found (%s: %s)" % (idx_cam, df["Notes"][idx_cam], df["DevicePath"][idx_cam]))
            print(f'Target camera {idx_cam} not found ({df["Notes"][idx_cam]}: {df["DevicePath"][idx_cam]})')
        else:
            # print("Target camera %d found at registered index %d (%s: %s)" % (idx_cam, idx_return, df["Notes"][idx_cam], df["DevicePath"][idx_cam]))
            print(f'Target camera {idx_cam} found at registered index {idx_return} ({df["Notes"][idx_cam]}: {df["DevicePath"][idx_cam]})')
    else:
        # print("Camera Selection: Camus info file %s was not found in %s" % (file_info, os.getcwd()))
        print(f'Camera Selection: Camus info file {file_info} was not found in {os.getcwd()}')
        print('Choose from currently registered cameras:')
        for (count, device_name) in enumerate(device_names):
            # print("%2d: %s" % (count, device_name))
            print(f'{count:2d}: {device_name}')
        idx_default = 0
        # str_cam = input("Enter the camera index (default=%d): " % (idx_default))
        str_cam = input(f'Enter the camera index (default={idx_default}): ')
        if str_cam == "":
            idx_cam = idx_default
        else:
            idx_cam = int(str_cam) # integer input
        # print("Using camera index = %d, %s" % (idx_cam, device_names[idx_cam]))
        print(f'Using camera index = {idx_cam}, {device_names[idx_cam]}')
        idx_return = idx_cam
    return idx_return, idx_cam

    # # Choose webcam: This will return video from the nth webcam on your computer (but 0 indexed, i.e. 0=first)
    # idx_default = 0
    # str_cam = input("Enter the camera index (default=%d): " % (idx_default))
    # if str_cam == "":
    #     idx_cam = idx_default
    # else:
    #     idx_cam = int(str_cam) # integer input
    # print("Using camera index = %d" % (idx_cam))


# __________________________________________________________________________
# ### Start main function in script form for debugging
# Check platform/OS
current_platform = platform.system()
target_platform = "Windows"
# assert current_platform == target_platform, "Only %s platform currently supported, not %s" % (target_platform, current_platform)
assert current_platform == target_platform, f'Only {target_platform} platform currently supported, not {current_platform}'
save_path = 'Data/'
if not os.path.exists(save_path): # Make sure path exists
    save_path = ''

# Set Filename/Participant name
filename_default = "Test"
# filename_prefix = input("Enter the filename prefix, typically the participant ID (default=%s): " % (filename_default))
filename_prefix = input(f'Enter the filename prefix, typically the participant ID (default={filename_default}): ')
if filename_prefix == "":
    filename_prefix = filename_default
# print("Using filename prefix = %s\n" % (filename_prefix))
print(f'Using filename prefix = {filename_prefix}\n')

# Choose appropriately indexed camera: not straightforward using cv2 and Windows
idx_cam, idx_intent = get_camera_index()
assert idx_cam >= 0, "No valid camera chosen, check active valid camera and info file, quitting"

# Camera/Capture settings: 
# for ELP-USBFHD05MT : 1/2.7" OV2710: valid resolutions (need wide) = 320x240=1.33, 640x480=1.33, 800x600=1.33, 1024x768=1.33, 1280x720=1.78, 1280x1024=1.25, 1920x1080=1.78
cap_set = {
    "frame_width": 1920,
    "frame_height": 1080,
    "fps": 30.0, # Frames per second: Should be a float. Setting to 30.0 requires MJPG rather than YUY2, and yield ~19.97 fps
    "sharpness": 2.0, # Min 0.0, Max 6.0, default 2.0
    # Settings to change for brightness adjustments
    "exposure": -8.0, # Range -1.0 to -13.0; Default -6.0; EXP_TIME=2^(-EXP_VAL), so -6=15.6ms, -7=7.8ms, -8=3.9ms
    "brightness": 20.0, # Min -64.0, Max 64.0, default 0.0
    "contrast": 32.0, # Min 0.0, Max 64.0, default 32.0
    "gamma": 100.0, # Range 72.0 to 500.0, Default0 100.0
    "gain": 0.0, # Range 0.0 to 100.0; Default 0.0
    "backlight": 1.0, # Range 0.0 to 2.0; Default 1.0
    # Not needed or supported:
    # cap_saturation = 60.0 # Min 0.0, Max 64.0, default 60.0 # Doesn't do much for monochrome images
    # cap_hue = 0.0 # ??? Min -64.0, Max 64.0, default 0.0 # Doesn't do much for monochrome images
    # cap_white_balance = # Default CAP_PROP_WHITE_BALANCE_BLUE_U 4600.0, but not same
}
# Folloiwng settings need to be formatted differently
cap_codec = "MJPG" # Codec for camera capture, not saving. Need MJPEG for faster frame rates than YUY2. Needs to be set last after all other settings. Does not support 1280x720 full field of view?!

# Initialize webcam & check settings
print("Opening camera...")
cap = cv2.VideoCapture(idx_cam, cv2.CAP_DSHOW) # Need to use this for windows compatibility in order to change settings correctly (vs CAP_MSMF? )
assert cap.isOpened(), "Could not open camera index %d, intended index %d" % (idx_cam, idx_intent) # Ensure capture index device has been opened
for prop in cap_set:
    temp_prop = 'CAP_PROP_' + prop.upper()
    ret = cap.set(getattr(cv2, temp_prop), cap_set[prop])
    if not ret:
        print(f'Could not adjust camera/capture setting for {prop}')
ret = cap.set(cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*cap_codec)) 
if not ret:
    print("Could not adjust camera/capture setting for codec")

# Check camera settings applied as expected
for prop in cap_set:
    temp_prop = 'CAP_PROP_' + prop.upper()
    if cap_set[prop] != cap.get(getattr(cv2, temp_prop)):
        # print("FYI: %s: Target= %.1f, Set= %.1f" % (prop, cap_set[prop], cap.get(getattr(cv2, temp_prop))))
        print(f'FYI: {prop}: Target= {cap_set[prop]:.1f}, Set= {cap.get(getattr(cv2, temp_prop)):.1f}')
if cv2.VideoWriter_fourcc(*cap_codec) != cap.get(cv2.CAP_PROP_FOURCC):
    # print("FYI: codec: Target= %.1f, Set= %.1f" % (cv2.VideoWriter_fourcc(*cap_codec), cap.get(cv2.CAP_PROP_FOURCC)))
    print(f'FYI: codec: Target= {cv2.VideoWriter_fourcc(*cap_codec):.1f}, Set= {cap.get(cv2.CAP_PROP_FOURCC)}')


# Video settings for saving, not set by camera settings
vid_color = False # True=Color, False=black&white/monochrome/grayscale, filesize only about 5-10% smaller?
scale = 3; # How much smaller to make the image, e.g. 3=1/3 of original size
vid_width = int(cap_set["frame_width"]/scale)
vid_height = int(cap_set["frame_height"]/scale)
# Video Settings: Define the outpt codec and then create VideoWriter object
# fourcc = -1 # to display all available codecs: only for windows and doesn't always work?
# codec=XVID/DIVX/FMP4 -> container=avi. This is about 1/2 the size of open H264/AVC1, at least with default settings. Also used by https://github.com/AdaptiveMotorControlLab/Camera_Control/blob/master/camera_control_GUI.py
vid_codec = 'XVID'
vid_ext = 'avi'
# For H264, need to place get the correct openh264-1.8.0-win64.dll version from 
# https://github.com/cisco/openh264/releases
# And place in the same dir as the .py python script
# fourcc = cv2.VideoWriter_fourcc(*'H264') # Same output as x264 & avc1
# vid_ext = 'mp4'
fourcc = cv2.VideoWriter_fourcc(*vid_codec) # Same output as x264 & avc1


# Setup dummy vars
out = ''
file_csv = ''

# Start counters (frames & time)
print("Starting recording...")
idx_file = 0
num_frame_in_file = [0] # keep as list
max_frame_in_file = 1 * 60 * 60 * cap_set['fps'] # hr * min * sec * fps = Guessing at how much time is less than 2GB file, need to confirm
# max_frame_in_file = 10 * cap_set['fps'] # Guessing at how much time is less than 2GB file, need to confirm
ts_start = time.perf_counter()
window_name = "%s_Cam%02d" % (filename_prefix, idx_intent)

# LOOP runs if capturing has been initialized. 
while (True):
    # Check if need to setup new files: has the "odometer" rolled over?
    if num_frame_in_file[idx_file] > max_frame_in_file:
        # Close/release prior output/files
        out.release() # Video output
        file_csv.close() # Close csv file
        num_frame_in_file.append(0) # reset file/frame counter
        idx_file += 1
        
    if num_frame_in_file[idx_file] == 0:
        # Format filenames and open output files for saving: video out + csv
        # filename = "%s_%s_Cam%02d" % (filename_prefix, datetime.now().strftime("%Y%m%d-%H%M%S"), idx_cam)
        filename = f'{filename_prefix}_{datetime.now().strftime("%Y%m%d-%H%M%S")}_Cam{idx_cam:%02d}'
        path_filename = os.path.join(save_path, filename)
        out = cv2.VideoWriter(path_filename + "." + vid_ext, fourcc, cap_set["fps"], (vid_width, vid_height), vid_color)
        # Frame time text file output: this is based on the computer clock, not necessarily the camera clock (which is likely not precise for a webcam regardless)
        file_csv = open(path_filename + ".csv", "w")
        # To convert to a datetime number, can use the following formula in excel for cell C1:
        # =VALUE(CONCAT(LEFT(B1,4),"/",MID(B1,5,2),"/",MID(B1,7,2)," ", MID(B1,10,2),":", MID(B1,12,2),":", MID(B1,14,9)))
        # This number is in the units of days, to convert to seconds in cell D1: =24*60*60*C1
        print(f'{idx_file:3d}: {path_filename}')
    
    # reads frames from a camera, ret checks return at each frame
    ret, frame = cap.read() 
    if ret == True:
        num_frame_in_file[idx_file] += 1
  
    # output current frame count/timestamp info (nearest to when obtained), using file counter
    # file_csv.write("%d,%s\n" % (num_frame_in_file[idx_file], datetime.now().strftime("%Y%m%d-%H%M%S.%f")))
    file_csv.write(f'{num_frame_in_file[idx_file]},{datetime.now().strftime("%Y%m%d-%H%M%S.%f")}\n')
    
    # Convert the frame to grayscale: need to add False flag at end of VideoWriter call above
    if vid_color == False:
        frame = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
      
    # Resize frame (if needed?)
    frame = cv2.resize(frame, (vid_width, vid_height))
      
    # output the frame after converting if necessary
    out.write(frame)
    
    # Show frame in window 
    cv2.imshow(window_name, frame)
      
    # Quick wait/check for 'q' key to stop the program 
    if cv2.waitKey(1) & 0xFF == ord('q'):
        break
    

# Display number of frames collected & fps
ts_end = time.perf_counter()
dur = ts_end - ts_start
# print("num total frames: ", sum(num_frame_in_file))
# print("duration (sec): ", dur)
# print("fps actual: ", (sum(num_frame_in_file) / dur))
print(f'num total frames: {sum(num_frame_in_file)}')
print(f'duration (sec): {dur}')
print(f'fps actual: {sum(num_frame_in_file) / dur}')

# When completely done, close windows/release webcam
cap.release() # Release webcam
cv2.destroyAllWindows() # De-allocate any associated memory usage 
print("Done!")

