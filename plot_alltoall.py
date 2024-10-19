import os
import json

import numpy as np
import matplotlib.pyplot as plt

# 读取数据文件
filters = [lambda size: size <= 128 * 1024, lambda size: size >= 128 * 1024]
names = ["small", "large"]
num_kernels = 3

for filter, name in zip(filters, names):
    plt.clf()
    file_path = "logs/alltoall.txt"
    data = []
    with open(file_path, "r") as file:
        for line in file:
            data.append(json.loads(line))

    size_dict = {}
    size_dict_raw = {}
    algBw_dict = {}
    for kernel in range(num_kernels):
        size_arr = np.array([d["size"] // 1024 for d in data if d["kernel"] == kernel and filter(d["size"])])
        size_dict_raw[kernel] = size_arr
        size_dict[kernel] = np.log2(size_arr / size_arr.min())
        algBw_dict[kernel] = [d["algBw"] for d in data if d["kernel"] == kernel and filter(d["size"])]

    # 绘图
    plt.figure(figsize=(10, 6))
    for kernel in range(num_kernels):
        plt.plot(size_dict[kernel], algBw_dict[kernel], label=f"Kernel {kernel}", marker="o")

    def plot_nccl(filepath, label):
        lines = []
        with open(filepath, "r") as file:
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
            if filter(int(parts[0])):
                size_list.append(int(parts[0]))
                out_of_place_algbw_list.append(float(parts[6]))
                in_place_algbw_list.append(float(parts[10]))

        size_arr = np.array(size_list)
        size_arr = np.log2(size_arr / size_arr.min())
        plt.plot(size_arr, in_place_algbw_list, label=label, marker="x")

    nccl_ar = "logs/nccl_alltoall.txt"
    label = "nccl"
    plot_nccl(nccl_ar, label)

    plt.xticks(size_dict[0], size_dict_raw[0])

    # 添加标题和标签
    plt.title("algBw vs Size for Different Kernels")
    plt.xlabel("Size(KB)")
    plt.ylabel("algBw(GB/s)")
    plt.legend()

    # 显示图形
    plt.grid(True)
    os.makedirs("figs", exist_ok=True)
    plt.savefig(f"figs/alltoall_{name}.png")
