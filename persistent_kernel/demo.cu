#include <unistd.h>
#include <string>
#include <cuda.h>

#define CUDA_CHECK(msg) \
    do { \
        cudaError_t __err = cudaGetLastError(); \
        if (__err != cudaSuccess) { \
            fprintf(stderr, "Fatal error: %s (%s at %s:%d)\n", \
                    msg, cudaGetErrorString(__err), \
                    __FILE__, __LINE__); \
            fprintf(stderr, "*** FAILED - ABORTING\n"); \
            exit(1); \
        } \
    } while (0)


__global__ void OneTimeKernel(int iter) {
    __nanosleep(10 * 1000 * 1000);
    printf("One Time Kernel Finished, %d\n", iter);
}


__global__ void PersistentKernel(volatile int *signal) {
    int iter = 0;
    while (*signal) {
        __nanosleep(10 * 1000 * 1000);
        iter++;
        if (iter % 10 == 0) {
            printf("Persistent kernel is running, %d\n", iter);
        }
    }
}

int main(int argc, char **argv) {
    cudaStream_t stream, stream_background;
    cudaStreamCreateWithFlags(&stream, cudaStreamNonBlocking);
    cudaStreamCreateWithFlags(&stream_background, cudaStreamNonBlocking);
    CUDA_CHECK("Create streams");

    volatile int *signal;
    cudaMallocManaged(&signal, sizeof(int));
    CUDA_CHECK("Malloc");

    *signal = 1;

    PersistentKernel<<<1, 1, 0, stream_background>>>(signal);

    int n = 100;
    for (int i = 0; i < n; i++) {
        OneTimeKernel<<<1, 1, 0, stream>>>(i);
    }
    cudaStreamSynchronize(stream);
    CUDA_CHECK("One Time Kernel");

    *signal = 0;
    cudaStreamSynchronize(stream_background);
    CUDA_CHECK("Persistent Kernel");
    return 0;
}
