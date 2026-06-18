import argparse
import cv2
import numpy as np
import firebase_admin
from firebase_admin import credentials, firestore
from ultralytics import YOLO

BASE_WIDTH = 1280
BASE_HEIGHT = 720

SLOTS_POLYGONS_BASE = {
    "slot_1": [{"x": 60,  "y": 300}, {"x": 260, "y": 300}, {"x": 260, "y": 520}, {"x": 60,  "y": 520}],
    "slot_2": [{"x": 260, "y": 300}, {"x": 460, "y": 300}, {"x": 460, "y": 520}, {"x": 260, "y": 520}],
    "slot_3": [{"x": 460, "y": 300}, {"x": 660, "y": 300}, {"x": 660, "y": 520}, {"x": 460, "y": 520}],
    "slot_4": [{"x": 660, "y": 300}, {"x": 860, "y": 300}, {"x": 860, "y": 520}, {"x": 660, "y": 520}],
    "slot_5": [{"x": 860, "y": 300}, {"x": 1060,"y": 300}, {"x": 1060,"y": 520}, {"x": 860, "y": 520}],
    "slot_6": [{"x": 1060,"y": 300}, {"x": 1260,"y": 300}, {"x": 1260,"y": 520}, {"x": 1060,"y": 520}],
}

def init_firestore(sa_path: str):
    if not firebase_admin._apps:
        cred = credentials.Certificate(sa_path)
        firebase_admin.initialize_app(cred)
    return firestore.client()

def scale_polygons(polygons_dict, target_width, target_height):
    scale_x = target_width / BASE_WIDTH
    scale_y = target_height / BASE_HEIGHT
    scaled = {}
    for slot_id, poly in polygons_dict.items():
        scaled[slot_id] = [
            {"x": int(p["x"] * scale_x), "y": int(p["y"] * scale_y)}
            for p in poly
        ]
    return scaled

def point_in_polygon(point, polygon):
    """Check if point is inside polygon using ray casting"""
    x, y = point
    inside = False
    j = len(polygon) - 1
    
    for i in range(len(polygon)):
        xi, yi = polygon[i]['x'], polygon[i]['y']
        xj, yj = polygon[j]['x'], polygon[j]['y']
        
        intersect = ((yi > y) != (yj > y)) and \
                    (x < (xj - xi) * (y - yi) / (yj - yi + 1e-9) + xi)
        if intersect:
            inside = not inside
        j = i
    
    return inside

def get_vehicle_class_ids(model):
    """Get vehicle class IDs based on model type"""
    if not hasattr(model, 'names'):
        return None
    
    model_names = model.names
    vehicle_ids = []
    
    for class_id, class_name in model_names.items():
        class_name_lower = class_name.lower()
        if any(vehicle in class_name_lower for vehicle in ['car', 'truck', 'bus', 'motorcycle', 'motorbike']):
            vehicle_ids.append(class_id)
    
    return vehicle_ids if vehicle_ids else None

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--orgId", required=True)
    parser.add_argument("--areaId", required=True)
    parser.add_argument("--video", required=True, help="Video file path")
    parser.add_argument("--frameIndex", type=int, default=0, help="Frame index to extract")
    parser.add_argument("--modelPath", default="cnr_best.pt")
    parser.add_argument("--usePretrained", action="store_true")
    parser.add_argument("--conf", type=float, default=0.25)
    parser.add_argument("--serviceAccount", default="serviceAccountKey.json")
    args = parser.parse_args()

    # Firestore
    db = init_firestore(args.serviceAccount)
    
    # Load polygons from Firestore
    slots_ref = db.collection("organizations").document(args.orgId) \
        .collection("parking_area").document(args.areaId) \
        .collection("slots")
    
    slots_docs = slots_ref.stream()
    firestore_polygons = {}
    for doc in slots_docs:
        slot_id = doc.id
        data = doc.to_dict()
        if 'polygon' in data:
            firestore_polygons[slot_id] = data['polygon']
    
    if not firestore_polygons:
        print("⚠️  No polygons in Firestore, using hardcoded polygons")
        firestore_polygons = SLOTS_POLYGONS_BASE
    
    # Load YOLO model
    if args.usePretrained:
        model_path = "yolov8n.pt"
        print(f"📦 Loading PRETRAINED YOLO: {model_path}")
    else:
        model_path = args.modelPath
        print(f"📦 Loading CUSTOM model: {model_path}")
    
    model = YOLO(model_path)
    
    if hasattr(model, 'names'):
        print(f"📋 Model classes: {model.names}")
        vehicle_class_ids = get_vehicle_class_ids(model)
        if vehicle_class_ids:
            vehicle_names = {vid: model.names[vid] for vid in vehicle_class_ids}
            print(f"🚗 Vehicle classes: {vehicle_names}")
        else:
            print("⚠️  No vehicle classes found, using all classes")
            vehicle_class_ids = None
    else:
        vehicle_class_ids = None
    
    # Load video
    cap = cv2.VideoCapture(args.video)
    if not cap.isOpened():
        raise RuntimeError(f"Cannot open video: {args.video}")
    
    video_width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
    video_height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
    total_frames = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
    
    print(f"🎥 Video: {video_width}x{video_height}, {total_frames} frames")
    
    # Scale polygons
    if video_width != BASE_WIDTH or video_height != BASE_HEIGHT:
        polygons = scale_polygons(firestore_polygons, video_width, video_height)
    else:
        polygons = firestore_polygons
    
    # Seek to frame
    cap.set(cv2.CAP_PROP_POS_FRAMES, args.frameIndex)
    ret, frame = cap.read()
    if not ret:
        raise RuntimeError(f"Cannot read frame {args.frameIndex}")
    
    print(f"📸 Extracted frame {args.frameIndex}")
    
    # Run YOLO
    if vehicle_class_ids:
        results = model.predict(frame, conf=args.conf, classes=vehicle_class_ids, verbose=False)
    else:
        results = model.predict(frame, conf=args.conf, verbose=False)
    
    boxes = results[0].boxes
    
    # Draw polygons (green) and center points
    overlay = frame.copy()
    for slot_id, poly in polygons.items():
        pts = np.array([[p["x"], p["y"]] for p in poly], dtype=np.int32)
        cv2.polylines(overlay, [pts], True, (0, 255, 0), 2)
        # Draw slot ID
        center_x = int(sum(p["x"] for p in poly) / len(poly))
        center_y = int(sum(p["y"] for p in poly) / len(poly))
        cv2.putText(overlay, slot_id, (center_x - 20, center_y), 
                   cv2.FONT_HERSHEY_SIMPLEX, 0.6, (0, 255, 0), 2)
    
    # Draw detections (red) with center points (blue)
    occupied_slots = set()
    if boxes is not None and len(boxes) > 0:
        for b in boxes:
            x1, y1, x2, y2 = map(int, b.xyxy[0].tolist())
            conf = float(b.conf[0].item()) if b.conf is not None else 0.0
            cls = int(b.cls[0].item()) if b.cls is not None else -1
            cls_name = model.names[cls] if hasattr(model, 'names') and cls >= 0 else "unknown"
            
            # Calculate center point
            center_x = int((x1 + x2) / 2)
            center_y = int((y1 + y2) / 2)
            
            # Draw bounding box (red)
            cv2.rectangle(overlay, (x1, y1), (x2, y2), (0, 0, 255), 2)
            
            # Draw center point (blue circle)
            cv2.circle(overlay, (center_x, center_y), 5, (255, 0, 0), -1)
            
            # Label
            label = f"{cls_name} {conf:.2f}"
            cv2.putText(overlay, label, (x1, y1 - 10),
                       cv2.FONT_HERSHEY_SIMPLEX, 0.5, (0, 0, 255), 2)
            
            # Check which slot this center point is in
            for slot_id, polygon in polygons.items():
                if point_in_polygon((center_x, center_y), polygon):
                    occupied_slots.add(slot_id)
                    # Draw line from center to slot center
                    slot_center_x = int(sum(p["x"] for p in polygon) / len(polygon))
                    slot_center_y = int(sum(p["y"] for p in polygon) / len(polygon))
                    cv2.line(overlay, (center_x, center_y), (slot_center_x, slot_center_y), 
                            (255, 255, 0), 1)
                    cv2.putText(overlay, f"-> {slot_id}", (center_x + 10, center_y),
                               cv2.FONT_HERSHEY_SIMPLEX, 0.4, (255, 255, 0), 1)
        
        print(f"✅ Detected {len(boxes)} vehicles")
        print(f"✅ Occupied slots: {sorted(occupied_slots)}")
    else:
        print("⚠️  No detections!")
    
    # Save
    output_path = "debug_overlay.jpg"
    cv2.imwrite(output_path, overlay)
    print(f"💾 Saved overlay to: {output_path}")
    print(f"📊 Frame {args.frameIndex}: {len(boxes) if boxes is not None else 0} detections, {len(polygons)} slots")
    print(f"📊 Occupied: {len(occupied_slots)}, Free: {len(polygons) - len(occupied_slots)}")
    
    cap.release()

if __name__ == "__main__":
    main()








