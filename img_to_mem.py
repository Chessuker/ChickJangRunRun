from PIL import Image
import sys

def convert_image_to_mem(input_filename, output_filename, target_width, target_height):
    try:
        # 1. เปิดไฟล์รูปภาพ
        img = Image.open(input_filename)
        
        # 2. ปรับขนาดให้ตรงตามสเปค (Resize)
        # ใช้ ANTIALIAS เพื่อให้ภาพย่อแล้วยังดูนวลตา (หรือใช้ Image.NEAREST ถ้าอยากได้แบบ Pixel Art คมๆ)
        img = img.resize((target_width, target_height), Image.Resampling.NEAREST)
        
        # 3. แปลงโหมดสีเป็น RGB (เผื่อไฟล์ต้นฉบับเป็น CMYK หรือ RGBA)
        img = img.convert('RGB')
        
        width, height = img.size
        print(f"Processing {input_filename} -> Size: {width}x{height}")

        with open(output_filename, 'w') as f:
            # 4. วนลูปอ่านค่าสีทีละ Pixel
            # ลำดับสำคัญมาก: ต้องอ่านทีละแถว (Row) ไล่จากซ้ายไปขวา
            for y in range(height):
                for x in range(width):
                    r, g, b = img.getpixel((x, y))
                    
                    # 5. ลดทอนความละเอียดสีจาก 8-bit (0-255) เหลือ 4-bit (0-15)
                    # สูตรง่ายๆ คือหารด้วย 16 หรือ Shift Right 4 bit
                    r_4bit = r >> 4
                    g_4bit = g >> 4
                    b_4bit = b >> 4
                    
                    # 6. รวมเป็นค่า Hex 12-bit (เช่น F0A)
                    # Format: R (ตัวแรก), G (ตัวกลาง), B (ตัวท้าย)
                    hex_val = f"{r_4bit:X}{g_4bit:X}{b_4bit:X}"
                    
                    # 7. เขียนลงไฟล์
                    f.write(hex_val + '\n')
                    
        print(f"Success! Saved to {output_filename}\n")

    except FileNotFoundError:
        print(f"Error: File '{input_filename}' not found.")
    except Exception as e:
        print(f"An error occurred: {e}")

# --- Main Configuration ---
if __name__ == "__main__":
    # รายชื่อไฟล์ที่ต้องการแปลง (ชื่อไฟล์เข้า, ชื่อไฟล์ออก, กว้าง, สูง)
    tasks = [
        ("Chic_Jang_f0f.png",    "Chic_Jang_f0f.mem",    30, 30),
        ("Blue_Car_f0f.png",   "Blue_Car_f0f.mem",   60, 30),
        ("Purple_Car_f0f.png", "Purple_Car_f0f.mem", 60, 30)
    ]

    print("--- Starting Conversion ---")
    for task in tasks:
        convert_image_to_mem(task[0], task[1], task[2], task[3])
    print("--- Conversion Complete ---")