from pathlib import Path

from PIL import Image

src = Path(r"C:\Users\HP\.cursor\projects\c-Users-HP-voice-tasks\assets\patientcare-logo-v11.jpg")
root = Path(r"c:\Users\HP\voice_tasks\patientcare")
img = Image.open(src).convert("RGBA")
bg = Image.new("RGBA", img.size, (15, 92, 92, 255))
bg.alpha_composite(img)
icon = bg.convert("RGB")
(root / "assets").mkdir(exist_ok=True)
icon.save(root / "assets" / "icon.png", "PNG")


def save(path: Path, size: int) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    icon.resize((size, size), Image.Resampling.LANCZOS).save(path, "PNG")


ios = root / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
for name, size in {
    "Icon-App-20x20@1x.png": 20,
    "Icon-App-20x20@2x.png": 40,
    "Icon-App-20x20@3x.png": 60,
    "Icon-App-29x29@1x.png": 29,
    "Icon-App-29x29@2x.png": 58,
    "Icon-App-29x29@3x.png": 87,
    "Icon-App-40x40@1x.png": 40,
    "Icon-App-40x40@2x.png": 80,
    "Icon-App-40x40@3x.png": 120,
    "Icon-App-60x60@2x.png": 120,
    "Icon-App-60x60@3x.png": 180,
    "Icon-App-76x76@1x.png": 76,
    "Icon-App-76x76@2x.png": 152,
    "Icon-App-83.5x83.5@2x.png": 167,
    "Icon-App-1024x1024@1x.png": 1024,
}.items():
    save(ios / name, size)

for folder, size in {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}.items():
    save(root / "android/app/src/main/res" / folder / "ic_launcher.png", size)

web = root / "web"
save(web / "favicon.png", 32)
save(web / "icons/Icon-192.png", 192)
save(web / "icons/Icon-512.png", 512)
for size, name in [(192, "Icon-maskable-192.png"), (512, "Icon-maskable-512.png")]:
    canvas = Image.new("RGB", (size, size), (15, 92, 92))
    inner = int(size * 0.72)
    placed = icon.resize((inner, inner), Image.Resampling.LANCZOS)
    offset = (size - inner) // 2
    canvas.paste(placed, (offset, offset))
    canvas.save(web / "icons" / name, "PNG")

launch = root / "ios/Runner/Assets.xcassets/LaunchImage.imageset"
save(launch / "LaunchImage.png", 168)
save(launch / "LaunchImage@2x.png", 336)
save(launch / "LaunchImage@3x.png", 504)
print("icons-updated")
