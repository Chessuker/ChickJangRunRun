from PIL import Image

def convert_gif_bw_resize_reduce(
    input_path,
    output_path,
    resize_factor=0.5,      # ลดขนาด เช่น 0.5 = 50%
    frame_step=2,           # เก็บทุกๆ n เฟรม เช่น 2 = เก็บเฉพาะเฟรม 0,2,4,...
    threshold=128           # ความเข้มในการตัด B/W
):
    with Image.open(input_path) as img:
        frames = []
        durations = []

        for frame_index in range(img.n_frames):
            img.seek(frame_index)

            # skip frame เพื่อลดจำนวน frame
            if frame_index % frame_step != 0:
                continue

            # -> grayscale
            gray = img.convert("L")

            # -> binary
            bw = gray.point(lambda x: 255 if x > threshold else 0, '1')

            # resize
            w, h = bw.size
            new_size = (int(w * resize_factor), int(h * resize_factor))
            bw = bw.resize(new_size, Image.NEAREST)

            frames.append(bw)
            durations.append(img.info.get("duration", 100) * frame_step)

        # save output GIF
        frames[0].save(
            output_path,
            save_all=True,
            append_images=frames[1:],
            optimize=False,
            loop=0,
            duration=durations
        )


# Example Usage
convert_gif_bw_resize_reduce(
    "C:\\Users\\Lenovo\\Pictures\\GameOver.gif",
    "C:\\Users\\Lenovo\\Pictures\\GameOver_bw.gif",
    resize_factor=0.5,   
    frame_step=1,        # 
    threshold=128
)
