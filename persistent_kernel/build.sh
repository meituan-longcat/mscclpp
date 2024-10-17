nvcc demo.cu -lcuda --gpu-architecture=compute_90 --gpu-code=sm_90,compute_90 -o demo
nvcc demo_2.cu -lcuda --gpu-architecture=compute_90 --gpu-code=sm_90,compute_90 -o demo_2
