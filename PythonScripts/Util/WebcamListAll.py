from pygrabber.dshow_graph import FilterGraph
import cv2

graph = FilterGraph()

devices = graph.get_input_devices()
print(devices) # list of camera device 
device_paths = graph.get_input_device_paths()
print(device_paths) # list of camera device paths (unique info)

device = graph.get_input_devices().index(devices[1])
device
device = graph.get_input_device_paths().index(device_paths[2])
device

device = graph.get_input_devices().index("HD USB Camera", 2)

device = graph.get_input_devices().index("HD USB Camera", 2)

try:
    device = graph.get_input_devices().index("HD USB Camera", 2)

except ValueError as e:
    device = graph.get_input_devices().index("Integrated Webcam") # use default camera if the name of the camera that I want to use is not in my list

print(device)

from pygrabber.dshow_graph import FilterGraph

vid=cv2.VideoCapture(device)