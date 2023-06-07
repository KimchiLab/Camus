# -*- coding: utf-8 -*-
"""
Created on Sat May 27 08:43:28 2023

@author: ekimc
"""

import pandas as pd # also need to install lxml
import cv2

idx_cam = 0

url = "https://en.wikipedia.org/wiki/List_of_common_resolutions"
table = pd.read_html(url)[0]
table.columns = table.columns.droplevel()

cap = cv2.VideoCapture(idx_cam)
resolutions = {}
for index, row in table[["W", "H"]].iterrows():
    print(index, "/", table.shape[0])
    cap.set(cv2.CAP_PROP_FRAME_WIDTH, row["W"])
    cap.set(cv2.CAP_PROP_FRAME_HEIGHT, row["H"])
    width = cap.get(cv2.CAP_PROP_FRAME_WIDTH)
    height = cap.get(cv2.CAP_PROP_FRAME_HEIGHT)
    resolutions[str(width)+"x"+str(height)] = "OK"
print(resolutions)
