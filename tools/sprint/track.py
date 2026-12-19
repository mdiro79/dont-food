"""Extract [frame, camera, landmark, x/y/depth/visibility] from the paired clip."""
import sys
import cv2
import mediapipe as mp
import numpy as np

cap = cv2.VideoCapture(sys.argv[1])
if not cap.isOpened() or abs(cap.get(cv2.CAP_PROP_FPS)-24) > .01:
    raise ValueError("Expected the 24 fps paired sprint clip")
poses = [mp.solutions.pose.Pose(smooth_landmarks=False,min_detection_confidence=.35,
                                min_tracking_confidence=.4) for _ in range(2)]
out = []
while True:
    ok, image = cap.read()
    if not ok:
        break
    if image.shape[:2] != (720,1280):
        raise ValueError("Expected a 1280 by 720 profile/front pair")
    row = []
    for i, detector in enumerate(poses):
        crop = image[:,640*i:640*(1+i)]
        response = detector.process(cv2.cvtColor(crop,cv2.COLOR_BGR2RGB))
        marks = response.pose_landmarks
        row.append([[v.x*640,v.y*720,v.z*640,v.visibility] for v in marks.landmark]
                   if marks else np.full((33,4),np.nan))
    out.append(row)
cap.release()
for detector in poses:
    detector.close()
if len(out) != 96:
    raise ValueError("Expected 96 frames")
np.save(sys.argv[2],out)
