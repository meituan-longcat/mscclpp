#include <cuda.h>
#include <iostream>

/// Load flag, as a strong acquire operation (int specialization)
__device__ static int ld_acquire(int *ptr) {
    int state = 0;
    // Acquire pattern using acquire modifier
    asm volatile("ld.global.acquire.sys.b32 %0, [%1];\n" : "=r"(state) : "l"(ptr));
    return state;
}

__device__ static void wait(int* flag_ptr, int64_t maxSpinCount = 100000000) {
    if (threadIdx.x == 0) {
        #pragma unroll 1
        while (ld_acquire(flag_ptr) != 1) {}
    }

    __syncthreads();
}

/// Reduce into flag, with release pattern (int specialization)
__device__ static void red_release(int *ptr, int val) {
    // Release pattern using acq_rel fence + relaxed modifier.  (The fence also releases data
    // that was weakly-written by other threads prior to the last syncthreads)
    asm volatile("fence.acq_rel.sys;\n");
    asm volatile("red.relaxed.sys.global.add.s32 [%0], %1;\n" : : "l"(ptr), "r"(val));
}

__device__ static void signal(int* flag_ptr) {
    __syncthreads();
    if (blockIdx.x == 0 && threadIdx.x == 0) {
        red_release(flag_ptr, 1);
    }
}

__global__ void signalKernel(int* flag_ptr) {
    if (blockIdx.x == 0 && threadIdx.x == 0) {
        printf("signalKernel enter\n");
    }
    signal(flag_ptr);
    if (blockIdx.x == 0 && threadIdx.x == 0) {
        printf("signalKernel exit\n");
    }
}

__global__ void waitKernel(int* flag_ptr) {
    if (blockIdx.x == 0 && threadIdx.x == 0) {
        printf("waitKernel enter\n");
    }
    wait(flag_ptr);
    if (blockIdx.x == 0 && threadIdx.x == 0) {
        printf("waitKernel exit\n");
    }
}

__global__ void dummyKernel1() {
    if (blockIdx.x == 0 && threadIdx.x == 0) {
        printf("dummyKernel1 enter\n");
    }
    if (blockIdx.x == 0 && threadIdx.x == 0) {
        printf("dummyKernel1 exit\n");
    }
}

__global__ void dummyKernel2() {
    if (blockIdx.x == 0 && threadIdx.x == 0) {
        printf("dummyKernel2 enter\n");
    }
    if (blockIdx.x == 0 && threadIdx.x == 0) {
        printf("dummyKernel2 exit\n");
    }
}

int main() {
    int* flag_ptr;
    cudaMalloc(&flag_ptr, sizeof(int));
    cudaMemset(flag_ptr, 0, sizeof(int));

    cudaStream_t stream;
    cudaStreamCreate(&stream);

    cudaStream_t stream_2;
    cudaStreamCreate(&stream_2);

    dummyKernel1<<<1, 32, 0, stream_2>>>();
    cuStreamWaitValue32(stream_2, (CUdeviceptr)(flag_ptr), 1, CU_STREAM_WAIT_VALUE_EQ);
    dummyKernel2<<<1, 32, 0, stream_2>>>();

    signalKernel<<<7, 512, 0, stream>>>(flag_ptr);

    cudaDeviceSynchronize();
}

