// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

#ifndef MSCCLPP_CONCURRENCY_DEVICE_HPP_
#define MSCCLPP_CONCURRENCY_DEVICE_HPP_

#include "atomic_device.hpp"
#include "poll_device.hpp"

namespace mscclpp {

/// A device-wide barrier.
struct DeviceSyncer {
 public:
  /// Construct a new DeviceSyncer object.
  DeviceSyncer() = default;

  /// Destroy the DeviceSyncer object.
  ~DeviceSyncer() = default;

#if defined(MSCCLPP_DEVICE_COMPILE)
  /// Synchronize all threads inside a kernel. Guarantee that all previous work of all threads in cooperating blocks is
  /// finished.
  /// @param blockNum The number of blocks that will synchronize.
  /// @param maxSpinCount The maximum number of spin counts before asserting. Never assert if negative.
  MSCCLPP_DEVICE_INLINE void sync(int blockNum, int64_t maxSpinCount = 100000000) {
    unsigned int maxOldCnt = blockNum - 1;
    __syncthreads();
    if (blockNum == 1) return;
    if (threadIdx.x == 0) {
      // Need a `__threadfence()` before to flip `flag`.
      __threadfence();
      unsigned int tmp = preFlag_ ^ 1;
      if (atomicInc(&count_, maxOldCnt) == maxOldCnt) {
        atomicStore(&flag_, tmp, memoryOrderRelaxed);
      } else {
        POLL_MAYBE_JAILBREAK((atomicLoad(&flag_, memoryOrderRelaxed) != tmp), maxSpinCount);
      }
      preFlag_ = tmp;
    }
    // We need sync here because only a single thread is checking whether
    // the flag is flipped.
    __syncthreads();
  }
#endif  // !defined(MSCCLPP_DEVICE_COMPILE)

 private:
  /// The flag to indicate whether the barrier is reached by the latest thread.
  unsigned int flag_;
  /// The counter of synchronized blocks.
  unsigned int count_;
  /// The flag to indicate whether to increase or decrease @ref flag_.
  unsigned int preFlag_;
};

struct KernelSyncer {
 public:
  /// Construct a new KernelSyncer object.
  KernelSyncer() = delete;

  /// Destroy the KernelSyncer object.
  ~KernelSyncer() = delete;

#if defined(MSCCLPP_DEVICE_COMPILE)
  MSCCLPP_DEVICE_INLINE static void signal_atomic(int* flag_ptr) {
    __syncthreads();
    if (blockIdx.x == 0 && threadIdx.x == 0) {
      // Need a `__threadfence()` before to flip `flag`.
      __threadfence();
      atomicStore(flag_ptr, 1, memoryOrderRelaxed);
    }
  }
#endif  // !defined(MSCCLPP_DEVICE_COMPILE)

#if defined(MSCCLPP_DEVICE_COMPILE)
  MSCCLPP_DEVICE_INLINE static void wait_atomic(int* flag_ptr, int64_t maxSpinCount = 100000000) {
    if (threadIdx.x == 0) {
      POLL_MAYBE_JAILBREAK((atomicLoad(flag_ptr, memoryOrderRelaxed) != 1), maxSpinCount);
    }
    // We need sync here because only a single thread is checking whether
    // the flag is flipped.
    __syncthreads();
  }
#endif  // !defined(MSCCLPP_DEVICE_COMPILE)

  MSCCLPP_DEVICE_INLINE static void signal(int* flag_ptr) {
    __syncthreads();
    if (blockIdx.x == 0 && threadIdx.x == 0) {
      red_release(flag_ptr, 1);
    }
  }

  MSCCLPP_DEVICE_INLINE static void wait(int* flag_ptr) {
    if (threadIdx.x == 0) {
      #pragma unroll 1
      while (ld_acquire(flag_ptr) != 1) {}
    }

    __syncthreads();
  }

  /// Load flag, as a strong acquire operation (int specialization)
  MSCCLPP_DEVICE_INLINE static int ld_acquire(int *ptr) {
    int state = 0;
    // Acquire pattern using acquire modifier
    asm volatile("ld.global.acquire.sys.b32 %0, [%1];\n" : "=r"(state) : "l"(ptr));
    return state;
  }

  /// Reduce into flag, with release pattern (int specialization)
  MSCCLPP_DEVICE_INLINE static void red_release(int *ptr, int val) {
    // Release pattern using acq_rel fence + relaxed modifier.  (The fence also releases data
    // that was weakly-written by other threads prior to the last syncthreads)
    asm volatile("fence.acq_rel.sys;\n");
    asm volatile("red.relaxed.sys.global.add.s32 [%0], %1;\n" : : "l"(ptr), "r"(val));
  }
};

}  // namespace mscclpp

#endif  // MSCCLPP_CONCURRENCY_DEVICE_HPP_
