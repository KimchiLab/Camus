# Camus
# Hardware and software solution for Camera recordings within lab mouse home cages

import cv2

# Determine filename
filename = 'test'

# Choose and initialize webcam  
idx_cam = 0 # This will return video from the first webcam on your computer (0 indexed).
cap = cv2.VideoCapture(idx_cam)

# Identify dimensions of incoming frames
videoWidth = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
videoHeight = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
# cap.set(cv2.CAP_PROP_FRAME_WIDTH, 1280)
# cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 720)
print("width: ",videoWidth)
print("height: ",videoHeight)

# Camera settings
flag_color = False # True=Color, False=black and white/grayscale, filesize only about 5-10% smaller?
fps = 20.0 # Frames per second: Should be a float

# Define the codec and then create VideoWriter object
# For H264, need to place get the correct openh264-1.8.0-win64.dll version from 
# https://github.com/cisco/openh264/releases
# And place in the same dir as the .py python script
fourcc = cv2.VideoWriter_fourcc(*'H264')
# fourcc = cv2.VideoWriter_fourcc(*'avc1')
# fourcc = cv2.VideoWriter_fourcc(*'MP4V')
# fourcc = -1 # to display all available codecs
ext = 'mp4'
# Alternative codec=XVID -> container=avi
# fourcc = cv2.VideoWriter_fourcc(*'XVID')
# ext = 'avi'
out = cv2.VideoWriter(filename + "." + ext, fourcc, fps, (videoWidth, videoHeight), flag_color)

# loop runs if capturing has been initialized. 
while (True):
    # reads frames from a camera, ret checks return at each frame
    ret, frame = cap.read() 
  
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
  
# Close the window / Release webcam
cap.release()
  
# After we release our webcam, we also release the output
out.release() 

# De-allocate any associated memory usage 
cv2.destroyAllWindows()
