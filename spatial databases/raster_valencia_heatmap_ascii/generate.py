# Valencia urban heat: synthetic afternoon land surface temperature, 1 Aug 2026
import os
import numpy as np

rng = np.random.default_rng(20260801)
out = "./data/valencia_heat"
os.makedirs(out, exist_ok=True)

ncols, nrows, cs = 240, 220, 50.0
xll, yll = 720000.0, 4368000.0  # EPSG:25830 lower-left corner
x = xll + cs * (np.arange(ncols) + 0.5)
y = yll + cs * (np.arange(nrows)[::-1] + 0.5)  # row 0 is the northern edge
X, Y = np.meshgrid(x, y)

# coastline and port
coast = 729300 + 250 * np.sin((Y - yll) / 1800.0)
port = (X > 729300) & (X < 731500) & (Y > 4370800) & (Y < 4373200)
sea = (X > coast) & ~port

# background: warmer inland, sea breeze cools the coast
dist_coast = np.clip(coast - X, 0, None)
lst = 30.5 + 2.0 * (1 - np.exp(-dist_coast / 2000.0))

# urban heat island centred on Ciutat Vella
lst += 8.0 * np.exp(-((X - 725600) ** 2 + (Y - 4372800) ** 2) / (2 * 1500.0 ** 2))

# Turia gardens: cool green corridor
x1, y1, x2, y2 = 722000, 4374500, 728500, 4370300
a, b = y2 - y1, x1 - x2
c = -(a * x1 + b * y1)
d = np.abs(a * X + b * Y + c) / np.hypot(a, b)
inside = (X >= x1) & (X <= x2)
lst -= 4.0 * np.exp(-(d / 150.0) ** 2) * inside

# port: hot concrete and containers
lst += 3.0 * port

lst += rng.normal(0, 0.6, lst.shape)
lst = np.round(lst, 2)
lst[sea] = -9999

path = os.path.join(out, "valencia_lst_20260801.asc")
header = (f"ncols {ncols}\nnrows {nrows}\nxllcorner {xll}\n"
          f"yllcorner {yll}\ncellsize {cs}\n")
with open(path, "w", encoding="ascii") as f:
    f.write(header)
    np.savetxt(f, lst, fmt="%.2f")
print("wrote", path, lst.shape)