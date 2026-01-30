
import torch
import numpy as np
import cv2
from fastapi import FastAPI, UploadFile, File, Form
from fastapi.middleware.cors import CORSMiddleware
from PIL import Image, ImageDraw, ImageFilter
from io import BytesIO
from transformers import DetrImageProcessor, DetrForObjectDetection
from diffusers import StableDiffusionInpaintPipeline
import json

app = FastAPI()

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

# Device configuration
device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
print(f"Main device: {device}")

# Load DETR model
print("Loading DETR model...")
processor = DetrImageProcessor.from_pretrained("facebook/detr-resnet-50")
model = DetrForObjectDetection.from_pretrained("facebook/detr-resnet-50")
model.to(device)
print(f"DETR model loaded on: {device}")

# Load Inpainting Model (Lazy loading or global)
# Using Run-way ml equivalent or similar small inpainting model
print("Loading Inpainting model...")
try:
    inpaint_pipe = StableDiffusionInpaintPipeline.from_pretrained(
        "runwayml/stable-diffusion-inpainting",
        torch_dtype=torch.float16 if torch.cuda.is_available() else torch.float32,
        low_cpu_mem_usage=True
    )
    # Enable CPU offload for low VRAM (Critical for MX 110)
    if torch.cuda.is_available():
        inpaint_pipe.enable_sequential_cpu_offload()
    else:
        inpaint_pipe.to("cpu")
        
    print("Inpainting model loaded.")
except Exception as e:
    print(f"Failed to load Inpainting model: {e}")
    inpaint_pipe = None

def map_label_to_waste_type(label: str) -> str:
    label = label.lower()
    mapping = {
        # Organic
        "apple": "organic",
        "banana": "organic",
        "orange": "organic",
        "broccoli": "organic",
        "carrot": "organic",
        "sandwich": "organic",
        "hot dog": "organic",
        "pizza": "organic",
        "donut": "organic",
        "cake": "organic",
        "potted plant": "organic",
        
        # Plastic / Containers
        "bottle": "bottle",
        "cup": "glass",
        "toothbrush": "plastic",
        
        # Bags
        "handbag": "bag",
        "backpack": "bag",
        "suitcase": "bag",
        "umbrella": "bag", # Plastic bags sometimes look like umbrellas to DETR
        
        # Paper
        "book": "paper",
        "newspaper": "paper",
        
        # Glass
        "wine glass": "glass",
        
        # Metal
        "fork": "metal",
        "knife": "metal",
        "spoon": "metal",
        "bowl": "plastic",
    }
    
    return mapping.get(label, "bottle") # Default to bottle

@app.post("/segment")
async def segment_image(file: UploadFile = File(...)):
    try:
        image_data = await file.read()
        image = Image.open(BytesIO(image_data)).convert("RGB")
        w, h = image.size

        inputs = processor(images=image, return_tensors="pt").to(device)
        
        with torch.no_grad():
            outputs = model(**inputs)

        # Lower threshold to 0.4 to catch more items
        target_sizes = torch.tensor([image.size[::-1]]).to(device)
        results = processor.post_process_object_detection(outputs, target_sizes=target_sizes, threshold=0.4)[0]

        boxes_list = []
        
        for score, label, box in zip(results["scores"], results["labels"], results["boxes"]):
            box = [round(i, 2) for i in box.tolist()]
            label_name = model.config.id2label[label.item()]
            
            print(f"DEBUG: Detected {label_name} with score {score:.2f}")

            # Filter for items likely to be trash
            waste_type = map_label_to_waste_type(label_name)
            
            allowed_labels = [
                "bottle", "cup", "wine glass", "bowl", "banana", "apple", "sandwich", "orange", "broccoli", 
                "carrot", "hot dog", "pizza", "donut", "cake", "book", "toothbrush", "fork", "knife", "spoon",
                "handbag", "backpack", "suitcase", "potted plant", "umbrella"
            ]
            
            if label_name in allowed_labels: 
                x, y, x2, y2 = box
                width = x2 - x
                height = y2 - y
                
                boxes_list.append({
                    "x": int(x),
                    "y": int(y),
                    "width": int(width),
                    "height": int(height),
                    "type": waste_type,
                    "label": label_name,
                    "score": float(score)
                })

        return {"boxes": boxes_list}

    except Exception as e:
        import traceback
        traceback.print_exc()
        return {"boxes": []}

@app.get("/test")
async def test_endpoint():
    return {"message": "DETR server running", "device": str(device)}

@app.post("/remove-waste")
async def remove_waste(file: UploadFile = File(...), box: str = Form(...)):
    """
    Remove an object from the image based on the bounding box using Inpainting.
    box: JSON string [x, y, w, h]
    """
    if inpaint_pipe is None:
        return {"error": "Inpainting model not loaded"}

    try:
        # 1. Load Image
        image_data = await file.read()
        image = Image.open(BytesIO(image_data)).convert("RGB")
        w, h = image.size

        # 2. Parse Box
        x, y, bw, bh = json.loads(box)
        
        # 3. Create Mask
        mask = Image.new("L", (w, h), 0)
        # Add slight padding to the box to ensure full removal
        # Add padding to the box to ensure full removal (dynamic based on size)
        padding_x = max(20, int(bw * 0.15))
        padding_y = max(20, int(bh * 0.15))
        
        x1 = max(0, x - padding_x)
        y1 = max(0, y - padding_y)
        x2 = min(w, x + bw + padding_x)
        y2 = min(h, y + bh + padding_y)
        
        # Draw white rectangle on black mask
        mask_img = Image.new("L", (w, h), 0)
        # FIX: Use the PADDED coordinates calculated above
        mask_img.paste(255, (int(x1), int(y1), int(x2), int(y2)))
        
        # Convert to numpy for OpenCV processing
        mask_np = np.array(mask_img)
        
        # Dilate the mask heavily
        dilation_size = max(25, int(min(bw, bh) * 0.2)) 
        kernel = np.ones((dilation_size, dilation_size), np.uint8)
        mask_np = cv2.dilate(mask_np, kernel, iterations=1)
        
        # Convert image to numpy for analysis
        img_np = np.array(image)

        # 4. Smart Decision: OpenCV vs Diffusion
        # Analyze the complexity of the border area to decide method
        # If it's a simple flat background, Diffusion is overkill/unstable.
        # Construct a ring mask around the object
        kernel_ring = np.ones((10, 10), np.uint8)
        dilated_mask = cv2.dilate(mask_np, kernel_ring, iterations=3)
        ring_mask = cv2.subtract(dilated_mask, mask_np)
        
        # Get variance of pixels in the ring
        mean, std_dev = cv2.meanStdDev(img_np, mask=ring_mask)
        avg_std_dev = np.mean(std_dev)
        
        print(f"DEBUG: Background Complexity (StdDev): {avg_std_dev}")

        # If background is simple (low variance), use OpenCV Telea (fast, reliable for solids)
        if avg_std_dev < 15.0:
            print("Using OpenCV Inpainting (Simple Background)")
            # Use OpenCV inpainting
            # Telea method is good for smooth filling
            res = cv2.inpaint(img_np, mask_np, 3, cv2.INPAINT_TELEA)
            output = Image.fromarray(res)
            
            # Save debug
            output.save("debug_output_cv2.png")
            
        else:
            print("Using Stable Diffusion Inpainting (Complex Background)")
            # Convert mask back to PIL
            mask = Image.fromarray(mask_np)
            mask = mask.filter(ImageFilter.GaussianBlur(15))

            # Resize loop same as before
            new_w = (w // 8) * 8
            new_h = (h // 8) * 8
            orig_img_resized = image
            orig_mask_resized = mask
            
            if new_w != w or new_h != h:
                orig_img_resized = image.resize((new_w, new_h))
                orig_mask_resized = mask.resize((new_w, new_h))

            # Save debug images
            mask.save("debug_mask.png")
            image.save("debug_input.png")

            output_sd = inpaint_pipe(
                prompt="background, clean, empty", 
                negative_prompt="object, bottle, glass, shadow, reflection, watermark, text, structure, artifact, darkness",
                image=orig_img_resized, 
                mask_image=orig_mask_resized,
                num_inference_steps=40, 
                guidance_scale=9.0, 
                strength=1.0 
            ).images[0]
            
            # Resize back if needed
            if new_w != w or new_h != h:
                output = output_sd.resize((w, h))
            else:
                output = output_sd



        output.save("debug_output.png")

        # 5. Return Image
        img_byte_arr = BytesIO()
        output.save(img_byte_arr, format='PNG')
        img_byte_arr.seek(0)
        
        from fastapi.responses import Response
        return Response(content=img_byte_arr.getvalue(), media_type="image/png")

    except Exception as e:
        import traceback
        traceback.print_exc()
        from fastapi.responses import JSONResponse
        return JSONResponse(status_code=500, content={"error": str(e)})
