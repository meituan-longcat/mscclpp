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


def plot_nccl(filepath, label):
    lines = []
    with open(filepath, 'r') as file:
        for line in file:
            if line.startswith("#"):
                continue
            lines.append(line.strip())

    # 初始化列表
    size_list = []
    out_of_place_algbw_list = []
    in_place_algbw_list = []

    # 解析每一行数据
    for line in lines:
        parts = line.split()
        size_list.append(int(parts[0]))
        out_of_place_algbw_list.append(float(parts[6]))
        in_place_algbw_list.append(float(parts[10]))

    size_arr = np.array(size_list)
    size_arr = np.log2(size_arr / size_arr.min())
    plt.plot(size_arr, in_place_algbw_list, label=label, marker="x")


nccl_ar = 'logs/nccl_ar.txt'
label = "nccl w/o nvls"
plot_nccl(nccl_ar, label)

nccl_ar_nvls = 'logs/nccl_ar_nvls.txt'
label = "nccl with nvls"
plot_nccl(nccl_ar_nvls, label)

plt.xticks(size_dict[0], size_dict_raw[0])

# 添加标题和标签
plt.title("algBw vs Size for Different Kernels")
plt.xlabel("Size(MB)")
plt.ylabel("algBw(GB/s)")
plt.legend()

# 显示图形
plt.grid(True)
os.makedirs("figs", exist_ok=True)
plt.savefig("figs/ar.png")
