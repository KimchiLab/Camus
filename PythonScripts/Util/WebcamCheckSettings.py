# Camus
# Hardware and software solution for Camera recordings within lab mouse home cages

import cv2
import time

# Choose webcam  
idx_cam = 0 # This will return video from the nth webcam on your computer (but 0 indexed, i.e. 0=first)

# Initialize webcam
cap = cv2.VideoCapture(idx_cam, cv2.CAP_DSHOW) # Need to use this for windows compatibility in order to change settings correctly

print("CAP_PROP_FOURCC: '{}'".format(cap.get(cv2.CAP_PROP_FOURCC)))
cap.set(cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*"MJPG"))
print("CAP_PROP_FOURCC: '{}'".format(cap.get(cv2.CAP_PROP_FOURCC)))
cap.set(cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*"YUY2"))
print("CAP_PROP_FOURCC: '{}'".format(cap.get(cv2.CAP_PROP_FOURCC)))
cap.set(cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*"MJPG"))
print("CAP_PROP_FOURCC: '{}'".format(cap.get(cv2.CAP_PROP_FOURCC)))


# showing values of the properties: https://docs.opencv.org/4.7.0/d4/d15/group__videoio__flags__base.html
print("CAP_PROP_POS_MSEC : '{}'".format(cap.get(cv2.CAP_PROP_POS_MSEC)))
print("CAP_PROP_POS_FRAMES : '{}'".format(cap.get(cv2.CAP_PROP_POS_FRAMES)))
print("CAP_PROP_POS_AVI_RATIO : '{}'".format(cap.get(cv2.CAP_PROP_POS_AVI_RATIO)))
print("CAP_PROP_FRAME_WIDTH: '{}'".format(cap.get(cv2.CAP_PROP_FRAME_WIDTH)))
print("CAP_PROP_FRAME_HEIGHT : '{}'".format(cap.get(cv2.CAP_PROP_FRAME_HEIGHT)))
print("CAP_PROP_FPS : '{}'".format(cap.get(cv2.CAP_PROP_FPS)))
print("CAP_PROP_FOURCC: '{}'".format(cap.get(cv2.CAP_PROP_FOURCC)))
print("CAP_PROP_FRAME_COUNT  : '{}'".format(cap.get(cv2.CAP_PROP_FRAME_COUNT)))
print("CAP_PROP_FORMAT : '{}'".format(cap.get(cv2.CAP_PROP_FORMAT)))
print("CAP_PROP_MODE : '{}'".format(cap.get(cv2.CAP_PROP_MODE)))
print("CAP_PROP_BRIGHTNESS : '{}'".format(cap.get(cv2.CAP_PROP_BRIGHTNESS)))
print("CAP_PROP_CONTRAST : '{}'".format(cap.get(cv2.CAP_PROP_CONTRAST)))
print("CAP_PROP_SATURATION : '{}'".format(cap.get(cv2.CAP_PROP_SATURATION)))
print("CAP_PROP_HUE : '{}'".format(cap.get(cv2.CAP_PROP_HUE)))
print("CAP_PROP_GAIN  : '{}'".format(cap.get(cv2.CAP_PROP_GAIN)))
print("CAP_PROP_EXPOSURE : '{}'".format(cap.get(cv2.CAP_PROP_EXPOSURE)))
print("CAP_PROP_CONVERT_RGB : '{}'".format(cap.get(cv2.CAP_PROP_CONVERT_RGB)))

print("CAP_PROP_EXPOSURE : '{}'".format(cap.get(cv2.CAP_PROP_EXPOSURE)))
print("CAP_PROP_WHITE_BALANCE_BLUE_U : '{}'".format(cap.get(cv2.CAP_PROP_WHITE_BALANCE_BLUE_U)))
print("CAP_PROP_RECTIFICATION : '{}'".format(cap.get(cv2.CAP_PROP_RECTIFICATION)))
print("CAP_PROP_MONOCRHOME: '{}'".format(cap.get(cv2.CAP_PROP_MONOCHROME)))
print("CAP_PROP_SHARPNESS: '{}'".format(cap.get(cv2.CAP_PROP_SHARPNESS)))


print("CAP_PROP_AUTO_EXPOSURE : '{}'".format(cap.get(cv2.CAP_PROP_AUTO_EXPOSURE )))


ret_val , cap_for_exposure = cap.read()
time.sleep(2) # Between some set calls?
cap.set(cv2.CAP_PROP_AUTO_EXPOSURE, 0.75) # Doesn't work to set, even after read
cap.set(cv2.CAP_PROP_EXPOSURE, -7.0) # Doesn't work to set, even after read

time.sleep(2) # Between some set calls?
cap.set(cv2.CAP_PROP_AUTO_EXPOSURE, 3) # auto mode
time.sleep(2) # Between some set calls?
cap.set(cv2.CAP_PROP_AUTO_EXPOSURE, 1) # manual mode
time.sleep(2) # Between some set calls?
cap.set(cv2.CAP_PROP_EXPOSURE, -7.0)

time.sleep(2) # Between some set calls?
print("CAP_PROP_AUTO_EXPOSURE : '{}'".format(cap.get(cv2.CAP_PROP_AUTO_EXPOSURE)))
print("CAP_PROP_EXPOSURE : '{}'".format(cap.get(cv2.CAP_PROP_EXPOSURE)))



# # Identify dimensions of incoming frames: 
# # for ELP-USBFHD05MT : valid resolutions (need wide) = 320x240=1.33, 640x480=1.33, 800x600=1.33, 1024x768=1.33, 1280x720=1.78, 1280x1024=1.25, 1920x1080=1.78
# target_width = 1280
# target_height = 720
# # Try to set camera to the target width & height
# cap.set(cv2.CAP_PROP_FRAME_WIDTH, target_width)
# cap.set(cv2.CAP_PROP_FRAME_HEIGHT, target_height)
# # Check what is actually the current settings
# vid_width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
# vid_height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
# print("width: ", vid_width)
# print("height: ", vid_height)
# print("fps initial: ", cap.get(cv2.CAP_PROP_FPS))

# # Camera settings
# flag_color = False # True=Color, False=black&white/monochrome/grayscale, filesize only about 5-10% smaller?
# fps = 10.0 # Frames per second: Should be a float

# # Verify fps settings
# print("fps target: ", fps)
# print("fps set: ", cap.get(cv2.CAP_PROP_FPS))

# Close the window / Release webcam
cap.release()
  
# De-allocate any associated memory usage 
cv2.destroyAllWindows()


