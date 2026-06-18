import argparse
import time
import cv2
import numpy as np
import firebase_admin
from firebase_admin import credentials, firestore
from ultralytics import YOLO

# ==============================
# 1) POLYGONS (edit if needed)
# ==============================
# These are for 1280x720 frames
SLOTS_POLYGONS_BASE = {
    "slot_1": [{"x": 60,  "y": 300}, {"x": 260, "y": 300}, {"x": 260, "y": 520}, {"x": 60,  "y": 520}],
    "slot_2": [{"x": 260, "y": 300}, {"x": 460, "y": 300}, {"x": 460, "y": 520}, {"x": 260, "y": 520}],
    "slot_3": [{"x": 460, "y": 300}, {"x": 660, "y": 300}, {"x": 660, "y": 520}, {"x": 460, "y": 520}],
    "slot_4": [{"x": 660, "y": 300}, {"x": 860, "y": 300}, {"x": 860, "y": 520}, {"x": 660, "y": 520}],
    "slot_5": [{"x": 860, "y": 300}, {"x": 1060,"y": 300}, {"x": 1060,"y": 520}, {"x": 860, "y": 520}],
    "slot_6": [{"x": 1060,"y": 300}, {"x": 1260,"y": 300}, {"x": 1260,"y": 520}, {"x": 1060,"y": 520}],
}

BASE_WIDTH = 1280
BASE_HEIGHT = 720

def init_firestore(sa_path: str):
    if not firebase_admin._apps:
        cred = credentials.Certificate(sa_path)
        firebase_admin.initialize_app(cred)
    return firestore.client()

def scale_polygons(polygons_dict, target_width, target_height):
    """Scale polygons from base size to target video size"""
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
    """
    Ray casting algorithm to check if a point is inside a polygon.
    Returns True if point is inside polygon, False otherwise.
    
    Args:
        point: tuple (x, y)
        polygon: list of dicts [{"x": int, "y": int}, ...]
    """
    x, y = point
    inside = False
    j = len(polygon) - 1
    
    for i in range(len(polygon)):
        xi, yi = polygon[i]['x'], polygon[i]['y']
        xj, yj = polygon[j]['x'], polygon[j]['y']
        
        # Check if ray crosses edge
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

def update_all_polygons(db, org_id, area_id, polygons_dict):
    slots_ref = db.collection("organizations").document(org_id) \
        .collection("parking_area").document(area_id) \
        .collection("slots")

    batch = db.batch()
    now = firestore.SERVER_TIMESTAMP

    for slot_id, poly in polygons_dict.items():
        doc_ref = slots_ref.document(slot_id)
        batch.set(doc_ref, {
            "polygon": poly,
            "is_active": True,
            "updated_at": now
        }, merge=True)
        print(f"✅ Polygon prepared for {slot_id}")

    batch.commit()
    print("✅ All polygons updated in Firestore (one go).")

def set_area_summary(db, org_id, area_id, total_slots, free_slots, occupied_slots):
    area_ref = db.collection("organizations").document(org_id) \
        .collection("parking_area").document(area_id)

    area_ref.set({
        "total_slots": int(total_slots),
        "free_slots": int(free_slots),
        "occupied_slots": int(occupied_slots),
        "updated_at": firestore.SERVER_TIMESTAMP,
        "is_active": True
    }, merge=True)

def update_slot_status(db, org_id, area_id, slot_id, status, conf):
    slot_ref = db.collection("organizations").document(org_id) \
        .collection("parking_area").document(area_id) \
        .collection("slots").document(slot_id)

    slot_ref.set({
        "status": status,
        "confidence": float(conf),
        "last_changed_at": firestore.SERVER_TIMESTAMP,
        "updated_at": firestore.SERVER_TIMESTAMP
    }, merge=True)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--orgId", required=True)
    parser.add_argument("--areaId", required=True)
    parser.add_argument("--video", required=True)
    parser.add_argument("--modelPath", default="cnr_best.pt", help="Path to YOLO model")
    parser.add_argument("--usePretrained", action="store_true", help="Use pretrained yolov8n.pt for vehicle detection")
    parser.add_argument("--serviceAccount", default="serviceAccountKey.json")
    parser.add_argument("--conf", type=float, default=0.25)
    parser.add_argument("--fps", type=float, default=2.0)
    parser.add_argument("--debug", action="store_true")
    args = parser.parse_args()

    # Firestore
    db = init_firestore(args.serviceAccount)

    # Load YOLO model
    if args.usePretrained:
        model_path = "yolov8n.pt"  # Will download automatically if not present
        print(f"📦 Loading PRETRAINED YOLO model: {model_path} (for vehicle detection)...")
    else:
        model_path = args.modelPath
        print(f"📦 Loading CUSTOM model: {model_path}...")
    
    model = YOLO(model_path)
    
    # Print model info
    if hasattr(model, 'names'):
        print(f"📋 Model classes: {model.names}")
        print(f"📋 Number of classes: {len(model.names)}")
        
        # Get vehicle class IDs for filtering
        vehicle_class_ids = get_vehicle_class_ids(model)
        if vehicle_class_ids:
            vehicle_names = {vid: model.names[vid] for vid in vehicle_class_ids}
            print(f"🚗 Vehicle classes detected: {vehicle_names}")
            print(f"🚗 Filtering detections to classes: {vehicle_class_ids}")
        else:
            print(f"⚠️  No vehicle classes found in model. Using ALL classes.")
            vehicle_class_ids = None
    else:
        vehicle_class_ids = None
        print("⚠️  Model has no class names. Using all detections.")

    # Video
    cap = cv2.VideoCapture(args.video)
    if not cap.isOpened():
        raise RuntimeError(f"Cannot open video: {args.video}")

    # Get actual video dimensions
    video_width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
    video_height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
    fps = cap.get(cv2.CAP_PROP_FPS) or 30.0
    
    print(f"🎥 Video dimensions: {video_width}x{video_height}")
    print(f"🎥 Video FPS: {fps:.2f}")
    
    # Scale polygons to match video size
    if video_width != BASE_WIDTH or video_height != BASE_HEIGHT:
        print(f"⚠️  Video size ({video_width}x{video_height}) differs from base ({BASE_WIDTH}x{BASE_HEIGHT})")
        print(f"📐 Scaling polygons to match video dimensions...")
        SLOTS_POLYGONS = scale_polygons(SLOTS_POLYGONS_BASE, video_width, video_height)
    else:
        SLOTS_POLYGONS = SLOTS_POLYGONS_BASE
    
    # Update polygons in Firestore with scaled coordinates
    update_all_polygons(db, args.orgId, args.areaId, SLOTS_POLYGONS)

    frame_skip = max(1, int(round(fps / args.fps)))
    print(f"🎥 Processing every {frame_skip} frames (~{args.fps} fps)")
    print(f"✅ Using CENTER-POINT detection (industry standard for angled cameras)")

    total_slots = len(SLOTS_POLYGONS)
    
    if args.debug:
        print(f"\n📊 Slot polygon info:")
        for sid, poly in SLOTS_POLYGONS.items():
            min_x = min(p["x"] for p in poly)
            max_x = max(p["x"] for p in poly)
            min_y = min(p["y"] for p in poly)
            max_y = max(p["y"] for p in poly)
            print(f"  {sid}: bounds=({min_x},{min_y})->({max_x},{max_y})")

    # Loop video
    frame_idx = 0
    last_states = {sid: "free" for sid in SLOTS_POLYGONS.keys()}

    while True:
        ok, frame = cap.read()
        if not ok:
            cap.set(cv2.CAP_PROP_POS_FRAMES, 0)
            frame_idx = 0
            print("🔁 Video looped, restarting...")
            continue

        if frame_idx % frame_skip != 0:
            frame_idx += 1
            continue

        # YOLO inference with class filtering
        if vehicle_class_ids:
            results = model.predict(frame, conf=args.conf, classes=vehicle_class_ids, verbose=False)
        else:
            results = model.predict(frame, conf=args.conf, verbose=False)
        
        boxes = results[0].boxes

        detections = []
        if boxes is not None and len(boxes) > 0:
            for b in boxes:
                x1, y1, x2, y2 = map(int, b.xyxy[0].tolist())
                conf = float(b.conf[0].item()) if b.conf is not None else 0.0
                cls = int(b.cls[0].item()) if b.cls is not None else -1
                cls_name = model.names[cls] if hasattr(model, 'names') and cls >= 0 else "unknown"
                
                # Calculate center point of bounding box
                center_x = int((x1 + x2) / 2)
                center_y = int((y1 + y2) / 2)
                
                detections.append((center_x, center_y, x1, y1, x2, y2, conf, cls_name))
        
        if args.debug:
            print(f"\n🖼️ Frame {frame_idx}: detected {len(detections)} vehicles")
            if len(detections) == 0:
                print("  ⚠️  No vehicle detections! Check model and confidence threshold.")
            for idx, (cx, cy, x1, y1, x2, y2, conf, cls) in enumerate(detections):
                print(f"    Vehicle {idx+1}: {cls} center=({cx},{cy}) bbox=({x1},{y1})->({x2},{y2}), conf={conf:.2f}")

        # Decide occupancy per slot using CENTER-POINT detection
        slot_occupied = {sid: False for sid in SLOTS_POLYGONS.keys()}
        slot_best_conf = {sid: 0.0 for sid in SLOTS_POLYGONS.keys()}
        slot_detection_info = {sid: None for sid in SLOTS_POLYGONS.keys()}

        for (center_x, center_y, x1, y1, x2, y2, conf, cls_name) in detections:
            # Check if center point is inside any slot polygon
            for sid, polygon in SLOTS_POLYGONS.items():
                if point_in_polygon((center_x, center_y), polygon):
                    slot_occupied[sid] = True
                    if conf > slot_best_conf[sid]:
                        slot_best_conf[sid] = conf
                        slot_detection_info[sid] = {
                            'center': (center_x, center_y),
                            'bbox': (x1, y1, x2, y2),
                            'class': cls_name
                        }
                    if args.debug:
                        print(f"  ✔ {sid} occupied (center ({center_x},{center_y}) inside polygon)")

        occupied = 0
        for sid in SLOTS_POLYGONS.keys():
            new_status = "occupied" if slot_occupied[sid] else "free"
            if new_status == "occupied":
                occupied += 1

            if args.debug:
                info = slot_detection_info[sid]
                if slot_occupied[sid] and info:
                    print(f"  - {sid}: OCCUPIED (center=({info['center'][0]},{info['center'][1]}), "
                          f"conf={slot_best_conf[sid]:.2f}, class={info['class']})")
                else:
                    print(f"  - {sid}: FREE (no center point inside)")

            # Update Firestore only if changed
            if new_status != last_states[sid]:
                print(f"🔄 {sid}: {last_states[sid]} -> {new_status} (conf={slot_best_conf[sid]:.2f})")
                update_slot_status(db, args.orgId, args.areaId, sid, new_status, slot_best_conf[sid])
                last_states[sid] = new_status

        free = total_slots - occupied
        set_area_summary(db, args.orgId, args.areaId, total_slots, free, occupied)
        
        if args.debug:
            print(f"📊 Summary: {occupied} occupied, {free} free")

        frame_idx += 1
        time.sleep(0.1)

if __name__ == "__main__":
    main()
