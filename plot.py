import os
import json

import numpy as np
import matplotlib.pyplot as plt

# 读取数据文件
file_path = "logs/ar.txt"
data = []

with open(file_path, "r") as file:
    for line in file:
        data.append(json.loads(line))

size_dict = {}
size_dict_raw = {}
algBw_dict = {}
for kernel in range(8):
    size_arr = np.array([d["size"] // 1024 // 1024 for d in data if d["kernel"] == kernel])
    size_dict_raw[kernel] = size_arr
    size_dict[kernel] = np.log2(size_arr / size_arr.min())
    algBw_dict[kernel] = [d["algBw"] for d in data if d["kernel"] == kernel]

# 绘图
plt.figure(figsize=(10, 6))
for kernel in range(8):
    plt.plot(size_dict[kernel], algBw_dict[kernel], label=f"Kernel {kernel}", marker="o")

plt.xticks(size_dict[0], size_dict_raw[0])

# 添加标题和标签
plt.title("Bus Bandwidth vs Size for Different Kernels")
plt.xlabel("Size(MB)")
plt.ylabel("Bus Bandwidth (algBw)")
plt.legend()

# 显示图形
plt.grid(True)
os.makedirs("figs", exist_ok=True)
plt.savefig("figs/ar.png")
