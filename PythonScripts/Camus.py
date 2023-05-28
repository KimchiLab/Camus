# import numpy as np
import cv2
  
# This will return video from the first webcam on your computer.
cap = cv2.VideoCapture(0)  

# Identify dimensions of incoming frames
videoWidth = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
videoHeight = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
print("width: ",videoWidth)
print("height: ",videoHeight)
print(videoWidth, videoHeight)

# cap.set(cv2.CAP_PROP_FRAME_WIDTH, 1280)
# cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 720)
# width = cap.get(cv2.CAP_PROP_FRAME_WIDTH)
# height = cap.get(cv2.CAP_PROP_FRAME_HEIGHT)
# print(width, height)

# Define the codec and create VideoWriter object
# https://www.brid.tv/best-video-codecs-to-use-and-how-to-choose-the-right-one/
# fourcc = -1 # to display all available codecs
# fourcc = cv2.VideoWriter_fourcc(*'XVID')
# out = cv2.VideoWriter('output.avi', fourcc, 20.0, (videoWidth, videoHeight))

# For H264, need to place get the correct openh264-1.8.0-win64.dll version from 
# https://github.com/cisco/openh264/releases
# And place in the same dir as the .py python script
fourcc = cv2.VideoWriter_fourcc(*'H264')
# fourcc = cv2.VideoWriter_fourcc(*'avc1')
# fourcc = cv2.VideoWriter_fourcc(*'MP4V')
fps = 10.0
out = cv2.VideoWriter('output.mp4', fourcc, fps, (videoWidth, videoHeight))
out_gray = cv2.VideoWriter('output_gray.mp4', fourcc, fps, (videoWidth, videoHeight), 0) # Only about 5-10% smaller?

# loop runs if capturing has been initialized. 
while(True):
    # reads frames from a camera 
    # ret checks return at each frame
    ret, frame = cap.read() 
  
    # output the frame
    out.write(frame) 
    
    # Convert the frame to grayscale: need to add "0" flag at end of VideoWriter call above
    gray_frame = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
    
    # output the frame
    out_gray.write(gray_frame) 
      
    # The original input frame is shown in the window 
    cv2.imshow('frame', frame)
      
    # Wait for 'q' key to stop the program 
    if cv2.waitKey(1) & 0xFF == ord('q'):
        break
  
# Close the window / Release webcam
cap.release()
  
# After we release our webcam, we also release the output
out.release() 
out_gray.release() 
  
# De-allocate any associated memory usage 
cv2.destroyAllWindows()


# while(True):
#     ret, frame = cap.read()
#     out.write(frame)
#     cv2.imshow('frame', frame)
#     c = cv2.waitKey(1)
#     if c & 0xFF == ord('q'):
#         break
