from pygrabber.dshow_graph import FilterGraph

graph = FilterGraph()

print(graph.get_input_devices())# list of camera device 

try:
    device = graph.get_input_devices().index("HD USB Camera", 1)

except ValueError as e:
    device = graph.get_input_devices().index("Integrated Webcam") # use default camera if the name of the camera that I want to use is not in my list

print(device)