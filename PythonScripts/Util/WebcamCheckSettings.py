# Camus
# Hardware and software solution for Camera recordings within lab mouse home cages

import cv2
from datetime import datetime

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
print(cap.get(cv2.CAP_PROP_FOURCC))
print(cv2.VideoWriter_fourcc(*"MJPG"))
print(cv2.VideoWriter_fourcc(*"YUY2"))
cap.set(cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*"MJPG"))
print(cap.get(cv2.CAP_PROP_FOURCC))
print(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
print(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))



print(cv2.CAP_PROP_FRAME_HEIGHT)




# Identify dimensions of incoming frames: 
# for ELP-USBFHD05MT : valid resolutions (need wide) = 320x240=1.33, 640x480=1.33, 800x600=1.33, 1024x768=1.33, 1280x720=1.78, 1280x1024=1.25, 1920x1080=1.78
target_width = 1280
target_height = 720
cap.set(cv2.CAP_PROP_FRAME_WIDTH, target_width)
cap.set(cv2.CAP_PROP_FRAME_HEIGHT, target_height)
vid_width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
vid_height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
print(" Width: Target=%4d, Video=%4d" % (target_width, vid_width))
print("Height: Target=%4d, Video=%4d" % (target_height, vid_height))


# Close the window / Release webcam
cap.release()
  
# De-allocate any associated memory usage 
cv2.destroyAllWindows()
