# Generator: writes ./data/urban_heat_valencia/lst_valencia_20250715.tif
import os
import numpy as np
import rasterio
from rasterio.transform import from_origin

rng = np.random.default_rng(42)
out = './data/urban_heat_valencia'
os.makedirs(out, exist_ok=True)

W, H, res = 200, 160, 30.0
x0, y0 = 722000.0, 4376000.0  # upper-left corner, EPSG:25830
yy, xx = np.mgrid[0:H, 0:W]

# urban heat core
dist = np.hypot(xx - 110, yy - 75)
lst = 30.0 + 12.0 * np.exp(-(dist / 45.0) ** 2)

# cooler sea breeze towards the east
lst -= np.clip((xx - 170) / 30.0, 0, 1) * 8.0

# parks as cool islands
for px, py, r in [(80, 60, 8), (130, 100, 10), (60, 120, 6)]:
    lst -= 6.0 * np.exp(-((xx - px) ** 2 + (yy - py) ** 2) / (2.0 * r ** 2))

# sensor noise
lst += rng.normal(0, 0.8, (H, W))

# cloud-covered pixels flagged by the provider
cloud = ((xx - 40) ** 2) / 400.0 + ((yy - 30) ** 2) / 150.0 < 1.0
lst[cloud] = -9999.0
lst = lst.astype('float32')

profile = dict(
    driver='GTiff', height=H, width=W, count=1, dtype='float32',
    crs='EPSG:25830', transform=from_origin(x0, y0, res, res),
    compress='deflate', tiled=True, blockxsize=64, blockysize=64,
)
path = os.path.join(out, 'lst_valencia_20250715.tif')
with rasterio.open(path, 'w', **profile) as dst:
    dst.write(lst, 1)
    dst.set_band_description(1, 'LST_degC')

print('written', path, lst.shape)
