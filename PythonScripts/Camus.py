# Camus
# Hardware and software solution for Camera recordings within lab mouse home cages

import cv2
from datetime import datetime
import time

# Determine filename
# filename_prefix = 'Test'
filename_prefix = 'Spinel_Black_Channels2_Pipes2_Mice0_RevPlacePushedIn'

# Choose webcam  
idx_cam = 0 # This will return video from the nth webcam on your computer (but 0 indexed, i.e. 0=first)

# Change filename if needed
dt = datetime.now()
filename = "%s_%s_Cam%02d" % (filename_prefix, dt.strftime("%Y%m%d-%H%M%S"), idx_cam)

# Initialize webcam
cap = cv2.VideoCapture(idx_cam)
# Identify dimensions of incoming frames: 
# for ELP-USBFHD05MT : valid resolutions (need wide) = 320x240=1.33, 640x480=1.33, 800x600=1.33, 1024x768=1.33, 1280x720=1.78, 1280x1024=1.25, 1920x1080=1.78
target_width = 1280
target_height = 720
# Try to set camera to the target width & height
cap.set(cv2.CAP_PROP_FRAME_WIDTH, target_width)
cap.set(cv2.CAP_PROP_FRAME_HEIGHT, target_height)
# Check what is actually the current settings
vid_width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
vid_height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
print(" Width: Target=%4d, Video=%4d" % (target_width, vid_width))
print("Height: Target=%4d, Video=%4d" % (target_height, vid_height))
print("fps initial: ", cap.get(cv2.CAP_PROP_FPS))

# Camera settings
flag_color = False # True=Color, False=black&white/monochrome/grayscale, filesize only about 5-10% smaller?
fps = 10.0 # Frames per second: Should be a float

# Define the codec and then create VideoWriter object
# fourcc = -1 # to display all available codecs: only for windows and doesn't always work?
# codec=XVID/DIVX/FMP4 -> container=avi. This is about 1/2 the size of open H264/AVC1, at least with default settings. Also used by https://github.com/AdaptiveMotorControlLab/Camera_Control/blob/master/camera_control_GUI.py
fourcc = cv2.VideoWriter_fourcc(*'XVID')
ext = 'avi'
# For H264, need to place get the correct openh264-1.8.0-win64.dll version from 
# https://github.com/cisco/openh264/releases
# And place in the same dir as the .py python script
# fourcc = cv2.VideoWriter_fourcc(*'H264') # Same output as x264 & avc1
# ext = 'mp4'
out = cv2.VideoWriter(filename + "." + ext, fourcc, fps, (vid_width, vid_height), flag_color)

# Start counters (frames & time)
num_frame = 0
ts_start = time.perf_counter()

# loop runs if capturing has been initialized. 
while (True):
    # reads frames from a camera, ret checks return at each frame
    ret, frame = cap.read() 
    if ret == True:
        num_frame = num_frame + 1
  
    # Convert the frame to grayscale: need to add False flag at end of VideoWriter call above
    if flag_color == False:
        frame = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
      
    # output the frame after converting if necessary
    out.write(frame) 
    
    # The frame is shown in the window 
    cv2.imshow(filename, frame)
      
    # Wait for 'q' key to stop the program 
    if cv2.waitKey(1) & 0xFF == ord('q'):
        break
  
# Display number of frames collected & fps
ts_end = time.perf_counter()
dur = ts_end - ts_start
print(num_frame)
print(dur)
print("fps actual: ", (num_frame / dur))

# Close the window / Release webcam
cap.release()
  
# After we release our webcam, we also release the output
out.release() 

# De-allocate any associated memory usage 
cv2.destroyAllWindows()
