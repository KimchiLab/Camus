# Camus
# Hardware and software solution for Camera recordings within lab mouse home cages
# This will save in a sub folder Movies in the current working directory, make sure you are in the right one

import cv2
from datetime import datetime
import time
import platform # To check windwos specific settings
import os.path

# Check platform/OS
current_platform = platform.system()
target_platform = "Windows"
assert current_platform == target_platform, "Only %s platform currently supported, not %s" % (target_platform, current_platform)

# Set Filename/Participant name
filename_default = "Test"
filename_prefix = input("Enter the filename prefix (default=%s): " % (filename_default))
if filename_prefix == "":
    filename_prefix = filename_default
print("Using filename prefix = %s" % (filename_prefix))

# Choose webcam: This will return video from the nth webcam on your computer (but 0 indexed, i.e. 0=first)
idx_default = 0
str_cam = input("Enter the camera index (default=%d): " % (idx_default))
if str_cam == "":
    idx_cam = idx_default
else:
    idx_cam = int(str_cam) # integer input
print("Using camera index = %d" % (idx_cam))

# Camera settings: store/compare using dictionary vs. eval?
# for ELP-USBFHD05MT : 1/2.7" OV2710: valid resolutions (need wide) = 320x240=1.33, 640x480=1.33, 800x600=1.33, 1024x768=1.33, 1280x720=1.78, 1280x1024=1.25, 1920x1080=1.78
cap_width = 1920
cap_height = 1080
cap_fps = 30.0 # Frames per second: Should be a float. Setting to 30.0 requires MJPG rather than YUY2, and yield ~19.97 fps
cap_sharpness = 2.0 # Min 0.0, Max 6.0, default 2.0
cap_codec = "MJPG" # Codec for camera capture, not saving. Need MJPEG for faster frame rates than YUY2. Needs to be set last after all other settings. Does not support 1280x720 full field of view?!
# Settings to change for brightness adjustments
cap_exposure = -8.0 # Range -1.0 to -13.0; Default -6.0; EXP_TIME=2^(-EXP_VAL), so -6=15.6ms, -7=7.8ms, -8=3.9ms
cap_brightness = 20.0 # Min -64.0, Max 64.0, default 0.0
cap_contrast = 32.0 # Min 0.0, Max 64.0, default 32.0
cap_gamma = 100.0 # Range 72.0 to 500.0, Default0 100.0
cap_gain = 0.0 # Range 0.0 to 100.0; Default 0.0
cap_backlight = 1.0 # Range 0.0 to 2.0; Default 1.0
# Not needed or supported:
# cap_saturation = 60.0 # Min 0.0, Max 64.0, default 60.0 # Doesn't do much for monochrome images
# cap_hue = 0.0 # ??? Min -64.0, Max 64.0, default 0.0 # Doesn't do much for monochrome images
# cap_white_balance = # Default CAP_PROP_WHITE_BALANCE_BLUE_U 4600.0, but not same

# Change filename if needed
dt = datetime.now()
filename = "%s_%s_Cam%02d" % (filename_prefix, dt.strftime("%Y%m%d-%H%M%S"), idx_cam)
save_path = 'Movies/'
if not os.path.exists(save_path): # Make sure path exists
    save_path = ''
path_filename = os.path.join(save_path, filename)

# Initialize webcam
cap = cv2.VideoCapture(idx_cam, cv2.CAP_DSHOW) # Need to use this for windows compatibility in order to change settings correctly (vs CAP_MSMF? )
assert cap.isOpened(), "Could not open camera index %d" % (idx_cam) # Ensure capture index device has been opened
cap.set(cv2.CAP_PROP_FPS, cap_fps)
cap.set(cv2.CAP_PROP_BRIGHTNESS, cap_brightness)
cap.set(cv2.CAP_PROP_CONTRAST, cap_contrast)
cap.set(cv2.CAP_PROP_SHARPNESS, cap_sharpness)
cap.set(cv2.CAP_PROP_GAMMA, cap_gamma)
cap.set(cv2.CAP_PROP_EXPOSURE, cap_exposure)
cap.set(cv2.CAP_PROP_GAIN, cap_gain)
cap.set(cv2.CAP_PROP_BACKLIGHT, cap_backlight)
cap.set(cv2.CAP_PROP_FRAME_WIDTH, cap_width)
cap.set(cv2.CAP_PROP_FRAME_HEIGHT, cap_height)
cap.set(cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*cap_codec)) 

# Video settings, not set by camera settings
vid_color = False # True=Color, False=black&white/monochrome/grayscale, filesize only about 5-10% smaller?
scale = 3;
vid_width = int(cap_width/scale)
vid_height = int(cap_height/scale)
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
out = cv2.VideoWriter(path_filename + "." + vid_ext, fourcc, cap_fps, (vid_width, vid_height), vid_color)

# Frame time text file output: this is based on the computer clock, not necessarily the camera clock (which is unlikely unprecise for a webcam regardless)
file_csv = open(path_filename + ".csv", "w")
# To convert to a datetime number, can use the following formula in excel for cell C1:
# =VALUE(CONCAT(LEFT(B1,4),"/",MID(B1,5,2),"/",MID(B1,7,2)," ", MID(B1,10,2),":", MID(B1,12,2),":", MID(B1,14,9)))
# This number is in the units of days, to convert to seconds in cell D1:
# =24*60*60*C1

# Start counters (frames & time)
num_frame = 0
ts_start = time.perf_counter()

# Check camera settings applied as expected just before running recording loop
print("width: Target= %.1f, Set= %.1f" % (cap_width, cap.get(cv2.CAP_PROP_FRAME_WIDTH)))
print("height: Target= %.1f, Set= %.1f" % (cap_height, cap.get(cv2.CAP_PROP_FRAME_HEIGHT)))
print("fps: Target= %.1f, Set= %.1f" % (cap_fps, cap.get(cv2.CAP_PROP_FPS)))
print("brightness: Target= %.1f, Set= %.1f" % (cap_brightness, cap.get(cv2.CAP_PROP_BRIGHTNESS)))
print("contrast: Target= %.1f, Set= %.1f" % (cap_contrast, cap.get(cv2.CAP_PROP_CONTRAST)))
print("sharpness: Target= %.1f, Set= %.1f" % (cap_sharpness, cap.get(cv2.CAP_PROP_SHARPNESS)))
print("gamma: Target= %.1f, Set= %.1f" % (cap_gamma, cap.get(cv2.CAP_PROP_GAMMA)))
print("cap_exposure: Target= %.1f, Set= %.1f" % (cap_exposure, cap.get(cv2.CAP_PROP_EXPOSURE)))
print("cap_gain: Target= %.1f, Set= %.1f" % (cap_gain, cap.get(cv2.CAP_PROP_GAIN)))
print("cap_backlight: Target= %.1f, Set= %.1f" % (cap_backlight, cap.get(cv2.CAP_PROP_BACKLIGHT)))
print("codec: Target= %.1f, Set= %.1f" % (cv2.VideoWriter_fourcc(*cap_codec), cap.get(cv2.CAP_PROP_FOURCC)))
# print("Vid width: Target= %.1f, Set= %.1f" % (vid_width, out.get(cv2.CAP_PROP_FRAME_WIDTH)))
# print("Vid height: Target= %.1f, Set= %.1f" % (vid_height, out.get(cv2.CAP_PROP_FRAME_HEIGHT)))


# LOOP runs if capturing has been initialized. 
while (True):
    # reads frames from a camera, ret checks return at each frame
    ret, frame = cap.read() 
    if ret == True:
        num_frame = num_frame + 1
  
    # output current frame count/timestamp info (nearest to when obtained)
    file_csv.write("%d,%s\n" % (num_frame, datetime.now().strftime("%Y%m%d-%H%M%S.%f")))
    
    # Convert the frame to grayscale: need to add False flag at end of VideoWriter call above
    if vid_color == False:
        frame = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
      
    # Resize frame (if needed?)
    frame = cv2.resize(frame, (vid_width, vid_height))
      
    # output the frame after converting if necessary
    out.write(frame) 
    
    # Show frame in window 
    cv2.imshow(filename, frame)
      
    # Quick wait/check for 'q' key to stop the program 
    if cv2.waitKey(1) & 0xFF == ord('q'):
        break

# Display number of frames collected & fps
ts_end = time.perf_counter()
dur = ts_end - ts_start
print("num frames: ", num_frame)
print("duration (sec): ", dur)
print("fps actual: ", (num_frame / dur))

# Close the window / Release webcam
cap.release()
  
# After we release our webcam, we also release the output
out.release() 

# Close csv file
file_csv.close()    

# De-allocate any associated memory usage 
cv2.destroyAllWindows()
