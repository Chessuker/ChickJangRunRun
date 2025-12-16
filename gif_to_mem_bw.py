from PIL import Image, ImageSequence

# ===== User config =====
GIF_FILE = "C:\\Users\\Lenovo\Pictures\\GameOver_bw.gif"
MEM_FILE = "GameOver_bw.mem"

# แปลง threshold (0-255) น้อยกว่า = 0 มากกว่า = 1
THRESHOLD = 128


def convert():
    gif = Image.open(GIF_FILE)

    with open(MEM_FILE, "w") as f:

        for frame_index, frame in enumerate(ImageSequence.Iterator(gif)):

            # grayscale
            img = frame.convert("L")

            # loop pixels
            width, height = img.size

            for y in range(height):
                for x in range(width):
                    pixel = img.getpixel((x, y))

                    bit = 1 if pixel > THRESHOLD else 0
                    f.write(f"{bit}\n")

            print(f"Frame {frame_index} done.")

    print("Finished!")
    print(f"Saved to {MEM_FILE}")


if __name__ == "__main__":
    convert()
