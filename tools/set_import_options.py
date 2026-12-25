"""VRAM-compressed, mipmapped import settings for assets/env (run after a first import)."""
import glob, re
for f in glob.glob("assets/env/*.import"):
    s = open(f).read()
    def put(k, v):
        global s
        s = re.sub(rf"^{re.escape(k)}=.*$", f"{k}={v}", s, flags=re.M)
    card = "_card" in f
    put("compress/mode", 2); put("mipmaps/generate", "true"); put("detect_3d/compress_to", 0)
    put("compress/high_quality", "true" if card or "_nor" in f else "false")
    put("compress/normal_map", 1 if "_nor" in f else 0)
    if card:
        put("mipmaps/preserve_alpha_test_coverage", "true"); put("mipmaps/alpha_test_threshold", 0.45)
    s = s.replace('"vram_texture": false', '"vram_texture": true')
    open(f, "w").write(s)
